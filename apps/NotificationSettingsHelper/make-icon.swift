import AppKit

func tinted(_ img: NSImage, _ color: NSColor) -> NSImage {
	let out = NSImage(size: img.size)
	out.lockFocus()
	color.set()
	NSRect(origin: .zero, size: img.size).fill()
	img.draw(in: NSRect(origin: .zero, size: img.size), from: .zero, operation: .destinationIn, fraction: 1.0)
	out.unlockFocus()
	return out
}

let S: CGFloat = 1024
let image = NSImage(size: NSSize(width: S, height: S))
image.lockFocus()
NSGraphicsContext.current?.imageInterpolation = .high

// Background squircle
let inset: CGFloat = 70
let rect = NSRect(x: inset, y: inset, width: S - inset*2, height: S - inset*2)
let radius: CGFloat = 220
let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)

// Soft shadow behind
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
shadow.shadowBlurRadius = 46
shadow.shadowOffset = NSSize(width: 0, height: -18)
shadow.set()
NSColor(calibratedRed: 0.33, green: 0.42, blue: 0.86, alpha: 1).setFill()
path.fill()
NSGraphicsContext.restoreGraphicsState()

// Gradient fill
let top = NSColor(calibratedRed: 0.36, green: 0.58, blue: 0.98, alpha: 1)
let bottom = NSColor(calibratedRed: 0.53, green: 0.31, blue: 0.88, alpha: 1)
let grad = NSGradient(starting: top, ending: bottom)!
grad.draw(in: path, angle: -90)

// Inner highlight
NSGraphicsContext.saveGraphicsState()
path.addClip()
let hl = NSBezierPath(ovalIn: NSRect(x: 120, y: 520, width: 820, height: 560))
NSColor.white.withAlphaComponent(0.14).setFill()
hl.fill()
NSGraphicsContext.restoreGraphicsState()

// Bell
let bellConfig = NSImage.SymbolConfiguration(pointSize: 500, weight: .semibold)
if let bell0 = NSImage(systemSymbolName: "bell.fill", accessibilityDescription: "Notifications")?.withSymbolConfiguration(bellConfig) {
	let bell = tinted(bell0, .white)
	let bw = bell.size.width
	let bh = bell.size.height
	let scale = min(560 / bw, 540 / bh)
	let w = bw * scale, h = bh * scale
	let bellRect = NSRect(x: (S - w)/2 - 30, y: (S - h)/2 + 40, width: w, height: h)
	NSGraphicsContext.saveGraphicsState()
	let bs = NSShadow()
	bs.shadowColor = NSColor.black.withAlphaComponent(0.22)
	bs.shadowBlurRadius = 26
	bs.shadowOffset = NSSize(width: 0, height: -10)
	bs.set()
	bell.draw(in: bellRect, from: .zero, operation: .sourceOver, fraction: 1.0)
	NSGraphicsContext.restoreGraphicsState()
}

// Gear badge
let badgeSize: CGFloat = 300
let badgeRect = NSRect(x: S - inset - badgeSize - 34, y: inset + 30, width: badgeSize, height: badgeSize)
NSGraphicsContext.saveGraphicsState()
let badgeShadow = NSShadow()
badgeShadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
badgeShadow.shadowBlurRadius = 24
badgeShadow.shadowOffset = NSSize(width: 0, height: -8)
badgeShadow.set()
NSColor.white.setFill()
NSBezierPath(ovalIn: badgeRect).fill()
NSGraphicsContext.restoreGraphicsState()
let gearConfig = NSImage.SymbolConfiguration(pointSize: 190, weight: .semibold)
if let gear0 = NSImage(systemSymbolName: "gearshape.fill", accessibilityDescription: "Settings")?.withSymbolConfiguration(gearConfig) {
	let gear = tinted(gear0, bottom)
	let gw = gear.size.width, gh = gear.size.height
	let target: CGFloat = 176
	let scale = min(target / gw, target / gh)
	let w = gw * scale, h = gh * scale
	let gr = NSRect(x: badgeRect.midX - w/2, y: badgeRect.midY - h/2, width: w, height: h)
	bottom.set()
	gear.draw(in: gr, from: .zero, operation: .sourceOver, fraction: 1.0)
}

image.unlockFocus()

guard let tiff = image.tiffRepresentation,
	  let rep = NSBitmapImageRep(data: tiff),
	  let png = rep.representation(using: .png, properties: [:]) else {
	fatalError("render failed")
}
try! png.write(to: URL(fileURLWithPath: "/tmp/icon_1024.png"))
print("wrote /tmp/icon_1024.png")
