import Foundation
import AppKit
import ApplicationServices
import CoreGraphics

let CMD = "/tmp/nc_helper_cmd.json"
let RES = "/tmp/nc_helper_result.json"
let STATUS = "/tmp/nc_helper_status.json"

func writeJSON(_ path: String, _ obj: [String: Any]) {
	do {
		let data = try JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys])
		let tmp = path + ".tmp"
		try data.write(to: URL(fileURLWithPath: tmp))
		_ = try? FileManager.default.removeItem(atPath: path)
		try FileManager.default.moveItem(atPath: tmp, toPath: path)
	} catch {
		NSLog("writeJSON failed: \(error)")
	}
}

func attr(_ el: AXUIElement, _ name: String) -> CFTypeRef? {
	var value: CFTypeRef?
	let err = AXUIElementCopyAttributeValue(el, name as CFString, &value)
	return err == .success ? value : nil
}

func str(_ el: AXUIElement, _ name: String) -> String? {
	guard let v = attr(el, name) else { return nil }
	if let s = v as? String { return s }
	if let n = v as? NSNumber { return n.stringValue }
	return nil
}

func bool(_ el: AXUIElement, _ name: String) -> Bool? {
	guard let v = attr(el, name) else { return nil }
	if let n = v as? NSNumber { return n.boolValue }
	return nil
}

func children(_ el: AXUIElement) -> [AXUIElement] {
	guard let v = attr(el, "AXChildren") else { return [] }
	return (v as? [AXUIElement]) ?? []
}

func actions(_ el: AXUIElement) -> [String] {
	var names: CFArray?
	let err = AXUIElementCopyActionNames(el, &names)
	guard err == .success, let arr = names as? [String] else { return [] }
	return arr
}

func geom(_ el: AXUIElement, _ name: String) -> [String: Double]? {
	guard let v = attr(el, name), CFGetTypeID(v) == AXValueGetTypeID() else { return nil }
	var p = CGPoint.zero
	if AXValueGetValue(v as! AXValue, .cgPoint, &p) { return ["x": Double(p.x), "y": Double(p.y)] }
	var s = CGSize.zero
	if AXValueGetValue(v as! AXValue, .cgSize, &s) { return ["w": Double(s.width), "h": Double(s.height)] }
	return nil
}

func valueDescription(_ v: CFTypeRef?) -> Any? {
	guard let v = v else { return nil }
	if CFGetTypeID(v) == AXValueGetTypeID() {
		var p = CGPoint.zero
		if AXValueGetValue(v as! AXValue, .cgPoint, &p) { return ["x": Double(p.x), "y": Double(p.y)] }
		var s = CGSize.zero
		if AXValueGetValue(v as! AXValue, .cgSize, &s) { return ["w": Double(s.width), "h": Double(s.height)] }
		return "<AXValue>"
	}
	if let s = v as? String { return s }
	if let n = v as? NSNumber { return n }
	return String(describing: v)
}

func describe(_ el: AXUIElement, _ depth: Int, _ maxDepth: Int, _ path: [Int], _ counter: inout Int, _ maxNodes: Int) -> [String: Any]? {
	if depth > maxDepth || counter >= maxNodes { return nil }
	counter += 1
	var n: [String: Any] = ["path": path]
	if let v = str(el, "AXRole") { n["role"] = v }
	if let v = str(el, "AXSubrole") { n["subrole"] = v }
	if let v = str(el, "AXTitle") { n["title"] = v }
	if let v = str(el, "AXDescription") { n["desc"] = v }
	if let v = str(el, "AXIdentifier") { n["identifier"] = v }
	if let v = valueDescription(attr(el, "AXValue")) { n["value"] = v }
	if let v = geom(el, "AXPosition") { n["pos"] = v }
	if let v = geom(el, "AXSize") { n["size"] = v }
	if let v = bool(el, "AXFocused") { n["focused"] = v }
	if let v = bool(el, "AXEnabled") { n["enabled"] = v }
	let acts = actions(el)
	if !acts.isEmpty { n["actions"] = acts }
	if depth < maxDepth {
		let kids = children(el)
		if !kids.isEmpty {
			var out: [[String: Any]] = []
			for (i, k) in kids.enumerated() {
				if let c = describe(k, depth + 1, maxDepth, path + [i], &counter, maxNodes) { out.append(c) }
			}
			if !out.isEmpty { n["children"] = out }
		}
	}
	return n
}

func systemSettingsPID() -> pid_t? {
	NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.systempreferences").first?.processIdentifier
}

func elementAt(_ path: [Int], _ app: AXUIElement) -> AXUIElement? {
	var el = app
	for i in path {
		let kids = children(el)
		guard i >= 0 && i < kids.count else { return nil }
		el = kids[i]
	}
	return el
}

func click(_ x: Double, _ y: Double, _ double: Bool) -> [String: Any] {
	let pt = CGPoint(x: x, y: y)
	let clicks = double ? 2 : 1
	func post(_ type: CGEventType) {
		if let ev = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: pt, mouseButton: .left) {
			ev.setIntegerValueField(.mouseEventClickState, value: Int64(clicks))
			ev.post(tap: .cghidEventTap)
		}
	}
	post(.mouseMoved); usleep(120_000)
	for _ in 0..<clicks { post(.leftMouseDown); usleep(80_000); post(.leftMouseUp); usleep(120_000) }
	return ["ok": true, "x": x, "y": y, "clicks": clicks]
}

func key(_ code: Int, _ down: Bool, _ flags: UInt64?) -> [String: Any] {
	if let ev = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(code), keyDown: down) {
		if let f = flags { ev.flags = CGEventFlags(rawValue: f) }
		ev.post(tap: .cghidEventTap)
		return ["ok": true]
	}
	return ["ok": false, "error": "could not create key event"]
}

func typeText(_ text: String) -> [String: Any] {
	for ch in text {
		let utf16 = Array(String(ch).utf16)
		if let down = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: true) {
			utf16.withUnsafeBufferPointer { down.keyboardSetUnicodeString(stringLength: utf16.count, unicodeString: $0.baseAddress) }
			down.post(tap: .cghidEventTap)
		}
		if let up = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: false) {
			utf16.withUnsafeBufferPointer { up.keyboardSetUnicodeString(stringLength: utf16.count, unicodeString: $0.baseAddress) }
			up.post(tap: .cghidEventTap)
		}
		usleep(30_000)
	}
	return ["ok": true, "typed": text]
}

func find(_ app: AXUIElement, text: String?, role: String?, maxDepth: Int, maxNodes: Int) -> [String: Any] {
	var matches: [[String: Any]] = []
	var counter = 0
	func walk(_ el: AXUIElement, _ depth: Int, _ path: [Int]) {
		if depth > maxDepth || counter >= maxNodes { return }
		counter += 1
		let r = str(el, "AXRole")
		let t = str(el, "AXTitle")
		let d = str(el, "AXDescription")
		let v = str(el, "AXValue")
		let hay = [r, t, d, v].compactMap { $0 }.joined(separator: " ").lowercased()
		var ok = true
		if let need = text?.lowercased(), !need.isEmpty { ok = hay.contains(need) }
		if let need = role, !need.isEmpty { ok = ok && (r == need) }
		if ok && (text != nil || role != nil) {
			var m: [String: Any] = ["path": path]
			if let x = r { m["role"] = x }
			if let x = t { m["title"] = x }
			if let x = d { m["desc"] = x }
			if let x = v { m["value"] = x }
			if let x = geom(el, "AXPosition") { m["pos"] = x }
			if let x = geom(el, "AXSize") { m["size"] = x }
			m["actions"] = actions(el)
			matches.append(m)
		}
		for (i, k) in children(el).enumerated() { walk(k, depth + 1, path + [i]) }
	}
	walk(app, 0, [])
	return ["ok": true, "count": matches.count, "matches": matches]
}

func process(_ c: [String: Any]) -> [String: Any] {
	let cmd = c["cmd"] as? String ?? ""
	switch cmd {
	case "trust":
		var trusted = AXIsProcessTrusted()
		if !trusted, (c["prompt"] as? Bool) == true {
			let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
			trusted = AXIsProcessTrustedWithOptions(opts)
		}
		return ["ok": true, "trusted": trusted]
	case "windows", "dump", "find":
		guard let pid = (c["pid"] as? NSNumber)?.int32Value ?? systemSettingsPID() else {
			return ["ok": false, "error": "System Settings not running"]
		}
		let app = AXUIElementCreateApplication(pid)
		if cmd == "windows" {
			let wins = (attr(app, "AXWindows") as? [AXUIElement]) ?? []
			var out: [[String: Any]] = []
			for w in wins {
				var o: [String: Any] = [:]
				if let x = str(w, "AXTitle") { o["title"] = x }
				if let x = geom(w, "AXPosition") { o["pos"] = x }
				if let x = geom(w, "AXSize") { o["size"] = x }
				out.append(o)
			}
			return ["ok": true, "pid": pid, "windows": out]
		}
		if cmd == "find" {
			return find(app, text: c["text"] as? String, role: c["role"] as? String,
						maxDepth: (c["max_depth"] as? NSNumber)?.intValue ?? 30,
						maxNodes: (c["max_nodes"] as? NSNumber)?.intValue ?? 8000)
		}
		let maxDepth = (c["max_depth"] as? NSNumber)?.intValue ?? 12
		let maxNodes = (c["max_nodes"] as? NSNumber)?.intValue ?? 4000
		let wins = (attr(app, "AXWindows") as? [AXUIElement]) ?? []
		var counter = 0
		var winNodes: [[String: Any]] = []
		for (i, w) in wins.enumerated() {
			if let n = describe(w, 0, maxDepth, [i], &counter, maxNodes) { winNodes.append(n) }
		}
		return ["ok": true, "pid": pid, "windows": winNodes]
	case "press":
		guard let pid = systemSettingsPID() else { return ["ok": false, "error": "System Settings not running"] }
		let app = AXUIElementCreateApplication(pid)
		guard let path = c["path"] as? [Int], let el = elementAt(path, app) else { return ["ok": false, "error": "bad path"] }
		let err = AXUIElementPerformAction(el, kAXPressAction as CFString)
		return ["ok": err == .success, "error": err == .success ? "" : "AXPress error \(err.rawValue)"]
	case "setvalue":
		guard let pid = systemSettingsPID() else { return ["ok": false, "error": "System Settings not running"] }
		let app = AXUIElementCreateApplication(pid)
		guard let path = c["path"] as? [Int], let el = elementAt(path, app) else { return ["ok": false, "error": "bad path"] }
		let value = c["value"] as? String ?? ""
		let err = AXUIElementSetAttributeValue(el, kAXValueAttribute as CFString, value as CFString)
		return ["ok": err == .success, "error": err == .success ? "" : "setvalue error \(err.rawValue)"]
	case "focus":
		guard let pid = systemSettingsPID() else { return ["ok": false, "error": "System Settings not running"] }
		let app = AXUIElementCreateApplication(pid)
		guard let path = c["path"] as? [Int], let el = elementAt(path, app) else { return ["ok": false, "error": "bad path"] }
		let err = AXUIElementSetAttributeValue(el, kAXFocusedAttribute as CFString, kCFBooleanTrue)
		return ["ok": err == .success, "error": err == .success ? "" : "focus error \(err.rawValue)"]
	case "click":
		return click((c["x"] as! NSNumber).doubleValue, (c["y"] as! NSNumber).doubleValue, (c["double"] as? Bool) ?? false)
	case "key":
		return key((c["code"] as! NSNumber).intValue, (c["down"] as? Bool) ?? true, (c["flags"] as? NSNumber)?.uint64Value)
	case "type":
		return typeText(c["text"] as? String ?? "")
	case "activate":
		if let pid = systemSettingsPID() {
			NSRunningApplication(processIdentifier: pid)?.activate(options: [.activateAllWindows])
			return ["ok": true]
		}
		return ["ok": false, "error": "System Settings not running"]
	case "action":
		guard let pid = systemSettingsPID() else { return ["ok": false, "error": "System Settings not running"] }
		let app = AXUIElementCreateApplication(pid)
		guard let path = c["path"] as? [Int], let el = elementAt(path, app) else { return ["ok": false, "error": "bad path"] }
		guard let name = c["name"] as? String else { return ["ok": false, "error": "missing action name"] }
		let err = AXUIElementPerformAction(el, name as CFString)
		return ["ok": err == .success, "error": err == .success ? "" : "action error \(err.rawValue)"]
	case "scroll":
		guard let x = c["x"] as? NSNumber, let y = c["y"] as? NSNumber, let delta = c["delta"] as? NSNumber else {
			return ["ok": false, "error": "missing x, y, or delta"]
		}
		let pt = CGPoint(x: x.doubleValue, y: y.doubleValue)
		if let move = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: pt, mouseButton: .left) {
			move.post(tap: .cghidEventTap)
		}
		usleep(100_000)
		if let ev = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: Int32(delta.intValue), wheel2: 0, wheel3: 0) {
			ev.post(tap: .cghidEventTap)
			return ["ok": true, "delta": delta.intValue]
		}
		return ["ok": false, "error": "could not create scroll event"]
	case "quit":
		return ["ok": true, "quit": true]
	default:
		return ["ok": false, "error": "unknown command \(cmd)"]
	}
}

let initial: [String: Any] = ["pid": ProcessInfo.processInfo.processIdentifier, "trusted": AXIsProcessTrusted(),
							  "app": "Notification Settings Helper", "started": Date().timeIntervalSince1970]
writeJSON(STATUS, initial)
var running = true
while running {
	if FileManager.default.fileExists(atPath: CMD), let data = try? Data(contentsOf: URL(fileURLWithPath: CMD)),
	   let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
		try? FileManager.default.removeItem(atPath: CMD)
		let result = process(obj)
		if obj["cmd"] as? String == "quit" { running = false }
		writeJSON(RES, result)
		writeJSON(STATUS, ["pid": ProcessInfo.processInfo.processIdentifier, "trusted": AXIsProcessTrusted(),
						   "last_cmd": obj["cmd"] as? String ?? "", "last_ok": result["ok"] as? Bool ?? false,
						   "at": Date().timeIntervalSince1970, "app": "Notification Settings Helper"])
	}
	usleep(150_000)
}
