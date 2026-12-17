// Ferme le menu d'un élément SketchyBar au premier clic en dehors.
// Lancé par popup.sh à l'ouverture d'un menu, s'arrête dès qu'il est fermé.
// Usage : popup_watch <sketchybar> <élément> [x y largeur hauteur]...
// Compiler : swiftc -O popup_watch.swift -o popup_watch
import AppKit

let args = CommandLine.arguments
guard args.count >= 3 else { exit(64) }
let (sketchybar, item) = (args[1], args[2])
let n = args.dropFirst(3).compactMap(Double.init)
let icons = stride(from: 0, to: n.count - n.count % 4, by: 4).map {
    CGRect(x: n[$0], y: n[$0 + 1], width: n[$0 + 2], height: n[$0 + 3])
}

/// Fenêtres des menus ouverts : au-dessus des apps, alors que la barre est dessous.
func popupFrames() -> [CGRect] {
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    return list.compactMap { w in
        guard w[kCGWindowOwnerName as String] as? String == "sketchybar",
              (w[kCGWindowLayer as String] as? Int ?? 0) > 0,
              let b = w[kCGWindowBounds as String] as? NSDictionary else { return nil }
        // Un menu fermé reste listé, rangé hors de l'écran (-9999).
        guard let r = CGRect(dictionaryRepresentation: b), r.minX > -9000 else { return nil }
        return r
    }
}

func clicked() {
    guard let p = CGEvent(source: nil)?.location else { return }
    // Sur l'icône : son propre clic ferme déjà le menu.
    if icons.contains(where: { $0.contains(p) }) { exit(0) }
    if popupFrames().contains(where: { $0.contains(p) }) { return }
    let close = Process()
    close.executableURL = URL(fileURLWithPath: sketchybar)
    close.arguments = ["--set", item, "popup.drawing=off"]
    try? close.run()
    close.waitUntilExit()
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let monitor = NSEvent.addGlobalMonitorForEvents(
    matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { _ in clicked() }
// Menu fermé autrement (choix d'une ligne, rechargement de la barre) : on s'arrête.
let timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
    if popupFrames().isEmpty { exit(0) }
}
app.run()
