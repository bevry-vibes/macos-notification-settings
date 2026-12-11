#!/usr/bin/env python3
"""Run notification settings in complete, new, or divergent mode."""

import argparse
import json
import os
import subprocess
import sys
import tempfile
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONFIG = os.path.join(ROOT, "scripts", "configure-notifications.py")
UI = os.path.join(ROOT, "scripts", "ui-apply.py")
PY = sys.executable


def call(cmd, dry):
	print("+", " ".join(cmd), flush=True)
	if not dry:
		subprocess.run(cmd, check=True)


def scan(flag):
	out = subprocess.check_output([PY, CONFIG, flag, "--json"], text=True)
	return json.loads(out).get("apps", [])


def app_args(apps):
	args = []
	for bundle in sorted({app["bundle"] for app in apps if app.get("bundle")}):
		args += ["--app", bundle]
	return args


def open_settings(dry):
	if dry:
		print("+ open -a System Settings", flush=True)
		return
	subprocess.run(["open", "-a", "System Settings"], check=False)
	time.sleep(3)


def names_file(names):
	path = os.path.join(tempfile.gettempdir(), "notification-settings-names.txt")
	with open(path, "w", encoding="utf-8") as handle:
		for name in sorted(set(names)):
			handle.write(name + "\n")
	return path


def ui_args(mode, quiet, extra=None):
	args = [PY, UI, "--mode", mode]
	if quiet:
		args.append("--quiet")
	if extra:
		args += extra
	return args


def main():
	parser = argparse.ArgumentParser(description=__doc__)
	parser.add_argument("--mode", choices=["complete", "new", "divergent"], default="complete")
	parser.add_argument("--dry-run", action="store_true")
	parser.add_argument("--quiet", action="store_true")
	args = parser.parse_args()
	if args.mode == "complete":
		call([PY, CONFIG, "--apply", "--yes"], args.dry_run)
		call([PY, CONFIG, "--record-baseline"], args.dry_run)
		open_settings(args.dry_run)
		call(ui_args("complete", args.quiet), args.dry_run)
		return 0
	if args.mode == "new":
		apps = scan("--new")
		if not apps:
			print("no new apps", flush=True)
			return 0
		print(f"new apps: {len(apps)}", flush=True)
		call([PY, CONFIG, "--apply", "--yes"] + app_args(apps), args.dry_run)
		open_settings(args.dry_run)
		call(ui_args("new", args.quiet), args.dry_run)
		call([PY, CONFIG, "--record-baseline"], args.dry_run)
		return 0
	apps = scan("--divergent")
	if not apps:
		print("no divergent apps", flush=True)
		return 0
	bundles = sorted({app["bundle"] for app in apps if app.get("bundle")})
	names = sorted({app["name"] for app in apps if app.get("name")})
	print(f"divergent apps: {len(bundles)}", flush=True)
	apply_cmd = [PY, CONFIG, "--apply", "--yes"]
	for bundle in bundles:
		apply_cmd += ["--app", bundle]
	call(apply_cmd, args.dry_run)
	open_settings(args.dry_run)
	extra = []
	if names:
		extra = ["--names-file", names_file(names)]
	call(ui_args("divergent", args.quiet, extra), args.dry_run)
	return 0


if __name__ == "__main__":
	sys.exit(main())
