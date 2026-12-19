import AppKit

/// Contiene el dibujo del botón. Un clic graba o para; arrastrando se mueve.
final class BurbujaNSView: NSView {
    var alTocar: (() -> Void)?
    private var inicioMouse = NSPoint.zero
    private var inicioVentana = NSPoint.zero
    private var arrastrando = false

    override func hitTest(_ point: NSPoint) -> NSView? { frame.contains(point) ? self : nil }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        inicioMouse = NSEvent.mouseLocation
        inicioVentana = window?.frame.origin ?? .zero
        arrastrando = false
    }

    override func mouseDragged(with event: NSEvent) {
        let p = NSEvent.mouseLocation
        let dx = p.x - inicioMouse.x, dy = p.y - inicioMouse.y
        if !arrastrando && hypot(dx, dy) < 4 { return }
        arrastrando = true
        window?.setFrameOrigin(NSPoint(x: inicioVentana.x + dx, y: inicioVentana.y + dy))
    }

    override func mouseUp(with event: NSEvent) {
        if arrastrando {
            window?.saveFrame(usingName: "BurbujaDimelo")
        } else {
            alTocar?()
        }
    }
}
