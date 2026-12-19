import AppKit
import SwiftUI

/// Botón redondo que queda siempre a la vista. Un clic graba o para; arrastrando se mueve.
struct BurbujaView: View {
    let m: Modelo

    var body: some View {
        ZStack {
            Circle().fill(m.grabando ? Color.red : Color(white: 0.12))
            Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 1)
            Image(systemName: m.grabando ? "stop.fill" : "mic.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
        }
        .padding(4)
        .frame(width: 60, height: 60)
    }
}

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
