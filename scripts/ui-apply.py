import argparse, atexit, json, os, shutil, subprocess, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ui_client import send, nodes, press

LABELS = {
	'allow': 'Allow notifications',
	'ts': 'Time Sensitive Notifications',
	'critical': 'Critical alerts',
	'badge': 'Badge application icon',
	'sound': 'Play sound for notification',
	'summarise': 'Summarise notifications',
	'previews': 'Show previews',
	'grouping': 'Notification grouping',
}


def value(node):
	try:
		return int(node.get('value'))
	except Exception:
		return None


def find_desc(desc, role):
	for n in nodes():
		if n.get('role') == role and n.get('desc') == desc:
			return n
	return None


def near_checkbox(label):
	ns = nodes()
	labs = [n for n in ns if n.get('role') == 'AXStaticText' and n.get('value') == label]
	if not labs:
		return None
	lab = labs[0]
	lp = lab.get('pos')
	ls = lab.get('size')
	if not lp:
		return None
	ly = lp['y'] + (ls['h'] / 2 if ls else 8)
	best = None
	for n in ns:
		if n.get('role') != 'AXCheckBox':
			continue
		p = n.get('pos')
		s = n.get('size')
		if not p or not s:
			continue
		cy = p['y'] + s['h'] / 2
		if p['x'] <= lp['x']:
			continue
		dy = abs(cy - ly)
		if dy < 35 and (best is None or dy < best[0]):
			best = (dy, n)
	return best[1] if best else None


def click_node(n):
	p = n.get('pos')
	s = n.get('size')
	if not p or not s:
		return {'ok': False, 'error': 'no geometry'}
	return send({'cmd': 'click', 'x': p['x'] + s['w'] / 2, 'y': p['y'] + s['h'] / 2})


def set_check(label=None, desc=None, desired=1, dry=False):
	node = find_desc(desc, 'AXCheckBox') if desc else near_checkbox(label)
	if not node:
		return None
	if not node.get('enabled'):
		return None
	if value(node) == desired:
		return False
	if dry:
		return 'would-change'
	press(node)
	time.sleep(0.7)
	node2 = find_desc(desc, 'AXCheckBox') if desc else near_checkbox(label)
	if node2 and value(node2) != desired:
		click_node(node2)
		time.sleep(0.7)
	return True


def set_style(dry=False):
	temp = find_desc('Temporary', 'AXRadioButton')
	pers = find_desc('Persistent', 'AXRadioButton')
	if not temp or not pers:
		return None
	if not temp.get('enabled') or not pers.get('enabled'):
		return None
	if value(pers) == 1:
		return False
	if dry:
		return 'would-change'
	click_node(pers)
	time.sleep(0.8)
	return True


def rows():
	out = []
	for n in nodes():
		desc = n.get('desc')
		if n.get('role') != 'AXButton' or not isinstance(desc, str):
			continue
		if ', ' not in desc:
			continue
		if desc.startswith('Allow notifications') or desc.startswith('Summarise notifications'):
			continue
		p = n.get('pos')
		s = n.get('size')
		if not p or not s or p.get('x', 0) <= 400 or s.get('h', 0) < 50 or p.get('y', 0) < 1100:
			continue
		out.append(n)
	out.sort(key=lambda n: (n.get('pos') or {}).get('y', 0))
	return out


def page_name():
	for n in nodes():
		if n.get('role') == 'AXStaticText' and n.get('value') == 'Allow notifications':
			return True
	return False


def go_back():
	b = [n for n in nodes() if n.get('role') == 'AXButton' and n.get('desc') == 'Go Back']
	if b:
		press(b[0])
		time.sleep(1.0)


def process(dry=False):
	changes = []
	if set_check(label=LABELS['allow'], desired=1, dry=dry):
		changes.append('allow')
	if not dry:
		time.sleep(0.3)
	for key, desc, desired in (
		('desktop', 'Desktop', 0),
		('nc', 'Notification Centre', 1),
		('lock', 'Lock Screen', 0),
	):
		r = set_check(desc=desc, desired=desired, dry=dry)
		if r:
			changes.append(key)
	r = set_style(dry=dry)
	if r:
		changes.append('style')
	for key, desired in (('ts', 1), ('critical', 1), ('badge', 0), ('sound', 0), ('summarise', 1)):
		r = set_check(label=LABELS[key], desired=desired, dry=dry)
		if r:
			changes.append(key)
	return changes


def find_row(name, y):
	cands = []
	for n in rows():
		desc = n.get('desc')
		if not desc.startswith(name + ','):
			continue
		p = n.get('pos') or {}
		cands.append((abs(p.get('y', 0) - y), n))
	if not cands:
		return None
	cands.sort(key=lambda x: x[0])
	return cands[0][1]


def screen_locked():
	try:
		from Quartz import CGSessionCopyCurrentDictionary
		session = CGSessionCopyCurrentDictionary() or {}
		return bool(session.get('CGSSessionScreenIsLocked'))
	except Exception:
		return False


def main():
	parser = argparse.ArgumentParser()
	parser.add_argument('--only', default=None)
	parser.add_argument('--skip', default='')
	parser.add_argument('--from', dest='from_name', default=None)
	parser.add_argument('--dry-run', action='store_true')
	args = parser.parse_args()
	if screen_locked():
		print('the screen is locked; unlock the Mac and run this again', file=sys.stderr)
		return 1
	skip = [x.strip().lower() for x in args.skip.split(',') if x.strip()]
	if not args.dry_run and shutil.which('caffeinate'):
		caffeinate = subprocess.Popen(['caffeinate', '-dimsu'])
		atexit.register(caffeinate.terminate)
	if not args.dry_run:
		for _ in range(3):
			subprocess.run(['afplay', '/System/Library/Sounds/Glass.aiff'], check=False)
			time.sleep(1)
		if shutil.which('say-voice'):
			subprocess.run(['say-voice', 'Continuing the notification settings. Do not use the machine.'], check=False)
	send({'cmd': 'activate'})
	side = find_desc('Notifications', 'AXButton')
	if side:
		press(side)
		time.sleep(1.5)
	processed = {}
	changes_count = 0
	failures = []
	initial = []
	for r in rows():
		name = str(r.get('desc', '')).rsplit(', ', 1)[0]
		if args.only and args.only.lower() not in name.lower():
			continue
		if any(x in name.lower() for x in skip):
			continue
		initial.append((r, name))
	allowed = None
	if args.from_name:
		key = args.from_name.lower()
		index = next((i for i, (_, name) in enumerate(initial) if name.lower() == key), None)
		if index is None:
			print(f'from row not found: {args.from_name}', file=sys.stderr)
			return 1
		allowed = set(name for _, name in initial[index:])
	total = len([1 for _, name in initial if allowed is None or name in allowed])
	i = 0
	while True:
		if screen_locked():
			print('the screen is locked; stopping', file=sys.stderr)
			break
		current = []
		for r in rows():
			name = str(r.get('desc', '')).rsplit(', ', 1)[0]
			if allowed is not None and name not in allowed:
				continue
			if args.only and args.only.lower() not in name.lower():
				continue
			if any(x in name.lower() for x in skip):
				continue
			current.append((r, name))
		if not current:
			break
		counts = {}
		target = None
		for r, name in current:
			idx = counts.get(name, 0)
			counts[name] = idx + 1
			if idx >= processed.get(name, 0):
				target = (r, name, idx)
				break
		if not target:
			break
		r, name, idx = target
		i += 1
		desc = r.get('desc')
		print(f'{i}/{total} {desc}', flush=True)
		press(r)
		time.sleep(1.3)
		if not page_name():
			time.sleep(0.8)
		if not page_name():
			print(f'{i}/{total} no-page {desc}', flush=True)
			failures.append(desc)
			processed[name] = max(processed.get(name, 0), idx + 1)
			go_back()
			continue
		changes = process(dry=args.dry_run)
		if changes:
			changes_count += 1
		print(f'{i}/{total} {desc} -> {changes}', flush=True)
		processed[name] = max(processed.get(name, 0), idx + 1)
		go_back()
		time.sleep(0.3)
	print(f'done changes={changes_count} failures={len(failures)}', flush=True)
	if failures:
		print('failures: ' + '; '.join(failures), flush=True)
	if not args.dry_run:
		subprocess.run(['afplay', '/System/Library/Sounds/Glass.aiff'], check=False)
		subprocess.run(['afplay', '/System/Library/Sounds/Ping.aiff'], check=False)
		if shutil.which('say-voice'):
			subprocess.run(['say-voice', 'Finished applying notification settings.'], check=False)


if __name__ == '__main__':
	main()
