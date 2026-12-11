#!/usr/bin/env python3
"""Report and back up the live macOS notification preferences."""

import argparse
import datetime
import hashlib
import json
import os
import plistlib
import shutil
import sys

LIVE = os.path.expanduser(
	"~/Library/Group Containers/group.com.apple.usernoted/Library/Preferences/group.com.apple.usernoted.plist"
)
LEGACY = os.path.expanduser("~/Library/Preferences/com.apple.ncprefs.plist")
BACKUP_ROOT = os.path.expanduser(
	"~/Library/Application Support/Notification Settings Helper/backups"
)

BITS = {
	"hide_from_notification_centre": 0,
	"badge": 1,
	"sound": 2,
	"desktop": 4,
	"hide_from_lock_screen": 12,
	"critical": 26,
	"time_sensitive": 29,
	"summarise_off": 34,
}


def load(path):
	with open(path, "rb") as handle:
		return plistlib.load(handle)


def app_map(data):
	result = {}
	for app in data.get("apps", []):
		bundle = app.get("bundle-id")
		if bundle:
			result[bundle] = app
	return result


def decode(flags):
	return {
		"notification_centre": not bool(flags & (1 << BITS["hide_from_notification_centre"])),
		"desktop": bool(flags & (1 << BITS["desktop"])),
		"lock_screen": not bool(flags & (1 << BITS["hide_from_lock_screen"])),
		"badge": bool(flags & (1 << BITS["badge"])),
		"sound": bool(flags & (1 << BITS["sound"])),
		"critical": bool(flags & (1 << BITS["critical"])),
		"time_sensitive": bool(flags & (1 << BITS["time_sensitive"])),
		"summarise": not bool(flags & (1 << BITS["summarise_off"])),
	}


def yes_no(value):
	return "yes" if value else "no"


def report(path, as_json):
	if not os.path.exists(path):
		print(f"missing live store: {path}", file=sys.stderr)
		return 1
	data = load(path)
	apps = app_map(data)
	rows = []
	for bundle in sorted(apps):
		app = apps[bundle]
		flags = app.get("flags", 0)
		state = decode(flags)
		rows.append(
			{
				"bundle": bundle,
				"flags": flags,
				"auth": app.get("auth"),
				"content_visibility": app.get("content_visibility"),
				"grouping": app.get("grouping"),
				"notification_centre": state["notification_centre"],
				"desktop": state["desktop"],
				"lock_screen": state["lock_screen"],
				"badge": state["badge"],
				"sound": state["sound"],
				"critical": state["critical"],
				"time_sensitive": state["time_sensitive"],
				"summarise": state["summarise"],
			}
		)
	if as_json:
		print(json.dumps({"path": path, "apps": rows}, indent=2))
		return 0
	header = ("bundle", "flags", "auth", "previews", "group", "nc", "desk", "lock", "badge", "sound", "ts", "crit", "summ")
	print("\t".join(header))
	for row in rows:
		print(
			"\t".join(
				[
					row["bundle"],
					hex(row["flags"]),
					str(row["auth"]),
					str(row["content_visibility"]),
					str(row["grouping"]),
					yes_no(row["notification_centre"]),
					yes_no(row["desktop"]),
					yes_no(row["lock_screen"]),
					yes_no(row["badge"]),
					yes_no(row["sound"]),
					yes_no(row["time_sensitive"]),
					yes_no(row["critical"]),
					yes_no(row["summarise"]),
				]
			)
		)
	return 0


def digest(path):
	if not os.path.exists(path):
		return None
	sha = hashlib.sha256()
	with open(path, "rb") as handle:
		for chunk in iter(lambda: handle.read(1024 * 1024), b""):
			sha.update(chunk)
	return sha.hexdigest()


def backup():
	stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
	target = os.path.join(BACKUP_ROOT, stamp)
	os.makedirs(target, exist_ok=True)
	manifest = {"created": stamp, "files": []}
	for label, path in (("live", LIVE), ("legacy", LEGACY)):
		if os.path.exists(path):
			name = f"{label}-{os.path.basename(path)}"
			dest = os.path.join(target, name)
			shutil.copy2(path, dest)
			manifest["files"].append(
				{"label": label, "source": path, "backup": dest, "sha256": digest(path)}
			)
	with open(os.path.join(target, "manifest.json"), "w", encoding="utf-8") as handle:
		json.dump(manifest, handle, indent=2)
		handle.write("\n")
	print(target)
	return 0


def apply_changes():
	print(
		"apply is not implemented: the allow-notifications and alert-style bits are not mapped yet.",
		file=sys.stderr,
	)
	return 2


def main():
	parser = argparse.ArgumentParser(description=__doc__)
	parser.add_argument("--report", action="store_true", help="print the live state")
	parser.add_argument("--json", action="store_true", help="print JSON with --report")
	parser.add_argument("--backup", action="store_true", help="copy both preference stores")
	parser.add_argument("--apply", action="store_true", help="apply the target state")
	args = parser.parse_args()
	if args.apply:
		return apply_changes()
	if args.backup:
		return backup()
	return report(LIVE, args.json)


if __name__ == "__main__":
	sys.exit(main())
