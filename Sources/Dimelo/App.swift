import AppKit
import Carbon.HIToolbox
import SwiftUI

/// Panel que flota sobre las demás apps y no les roba el foco al aparecer.
final class PanelFlotante: NSPanel {
    override var canBecomeKey: Bool { true }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let modelo = Modelo()
    var panel: PanelFlotante!
    var burbuja: PanelFlotante!
    var item: NSStatusItem!
    var itemServidores: NSMenuItem!
    var itemVentana: NSMenuItem!
    var itemDictar: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        armarPanel()
        armarMenu()
        modelo.alCambiarEstado = { [weak self] in self?.actualizarIcono() }
        actualizarIcono()

        Atajos.registrar(tecla: kVK_ANSI_D, modificadores: cmdKey | shiftKey) { [weak self] in self?.modelo.alternar() }
        modelo.alGuardarNota = { [weak self] in self?.mostrarPanel() }
        // Si está activado "Mostrar la ventana al grabar", se ve el texto mientras hablás.
        modelo.alEmpezar = { [weak self] in
            if UserDefaults.standard.object(forKey: "ventanaAlGrabar") as? Bool ?? true { self?.mostrarPanel() }
        }
        armarBurbuja()
    }

    func applicationWillTerminate(_ notification: Notification) {
        modelo.parar()
    }

    // MARK: - Panel

    private func armarPanel() {
        let p = PanelFlotante(
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 460),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView, .nonactivatingPanel, .utilityWindow],
            backing: .buffered, defer: false)
        p.title = "Dímelo"
        p.titleVisibility = .hidden
        p.titlebarAppearsTransparent = true
        p.isFloatingPanel = true
        p.level = .floating
        p.hidesOnDeactivate = false
        p.isMovableByWindowBackground = true
        p.isReleasedWhenClosed = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let anfitrion = NSHostingView(rootView: PanelView(m: modelo, minimizar: { [weak self] in self?.panel.orderOut(nil) }))
        // Para que el tamaño de la ventana lo decida quien la arrastra, no el contenido.
        anfitrion.sizingOptions = []
        p.contentView = anfitrion
        p.contentMinSize = NSSize(width: 300, height: 260)
        p.contentMaxSize = NSSize(width: 1400, height: 1600)
        p.setFrameAutosaveName("PanelDimelo")
        if !p.setFrameUsingName("PanelDimelo"), let pantalla = NSScreen.main {
            let f = pantalla.visibleFrame
            p.setFrameOrigin(NSPoint(x: f.maxX - 360, y: f.maxY - 480))
        }
        panel = p
    }

    func mostrarPanel() { panel.orderFrontRegardless() }

    func alternarPanel() {
        panel.isVisible ? panel.orderOut(nil) : mostrarPanel()
    }

    // MARK: - Botón flotante

    private func armarBurbuja() {
        let lado: CGFloat = 80
        let p = PanelFlotante(contentRect: NSRect(x: 0, y: 0, width: lado, height: lado),
                              styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isFloatingPanel = true
        p.level = .floating
        p.hidesOnDeactivate = false
        p.isReleasedWhenClosed = false
        p.backgroundColor = .clear
        p.isOpaque = false
        p.hasShadow = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let vista = BurbujaNSView(frame: NSRect(x: 0, y: 0, width: lado, height: lado))
        let dibujo = NSHostingView(rootView: BurbujaView(m: modelo))
        dibujo.frame = vista.bounds
        vista.addSubview(dibujo)
        vista.alTocar = { [weak self] in self?.modelo.alternar() }
        vista.menu = item.menu
        vista.toolTip = "Clic: grabar o parar (⌘⇧D). Arrastrar: mover. Clic derecho: menú."
        p.contentView = vista

        if !p.setFrameUsingName("BurbujaDimelo"), let pantalla = NSScreen.main {
            let f = pantalla.visibleFrame
            p.setFrameOrigin(NSPoint(x: f.maxX - lado - 24, y: f.minY + 24))
        }
        burbuja = p
        p.orderFrontRegardless()
    }

    // MARK: - Barra de menú

    private func armarMenu() {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        itemDictar = menu.addItem(withTitle: "Grabar  (⌘⇧D)", action: #selector(dictar), keyEquivalent: "")
        menu.addItem(withTitle: "Copiar todo", action: #selector(copiar), keyEquivalent: "")
        menu.addItem(withTitle: "Mostrar u ocultar la lista", action: #selector(panelMenu), keyEquivalent: "")
        itemVentana = menu.addItem(withTitle: "Mostrar la ventana al grabar", action: #selector(ventanaAlGrabar), keyEquivalent: "")
        itemVentana.state = (UserDefaults.standard.object(forKey: "ventanaAlGrabar") as? Bool ?? true) ? .on : .off
        menu.addItem(withTitle: "Vaciar historial…", action: #selector(vaciar), keyEquivalent: "")
        menu.addItem(.separator())
        itemServidores = menu.addItem(withTitle: "Usar servidores de Apple (más preciso)", action: #selector(servidores), keyEquivalent: "")
        itemServidores.state = modelo.usarServidoresDeApple ? .on : .off
        menu.addItem(.separator())
        menu.addItem(withTitle: "Salir de Dímelo", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        for i in menu.items where i.action != #selector(NSApplication.terminate(_:)) { i.target = self }
        item.menu = menu
    }

    private func actualizarIcono() {
        let nombre = modelo.grabando ? "mic.fill" : "mic"
        let img = NSImage(systemSymbolName: nombre, accessibilityDescription: "Dímelo")
        img?.isTemplate = !modelo.grabando
        item.button?.image = img
        item.button?.contentTintColor = modelo.grabando ? .systemRed : nil
        itemDictar?.title = modelo.grabando ? "Parar  (⌘⇧D)" : "Grabar  (⌘⇧D)"
    }

    @objc private func dictar() { modelo.alternar() }
    @objc private func copiar() { modelo.copiarTodo() }
    @objc private func panelMenu() { alternarPanel() }
    @objc private func vaciar() {
        let alerta = NSAlert()
        alerta.messageText = "¿Borrar todo el historial?"
        alerta.informativeText = "No se puede deshacer."
        alerta.addButton(withTitle: "Cancelar")
        alerta.addButton(withTitle: "Borrar")
        NSApp.activate(ignoringOtherApps: true)
        if alerta.runModal() == .alertSecondButtonReturn { modelo.vaciar() }
    }
    @objc private func ventanaAlGrabar() {
        let ahora = UserDefaults.standard.object(forKey: "ventanaAlGrabar") as? Bool ?? true
        UserDefaults.standard.set(!ahora, forKey: "ventanaAlGrabar")
        itemVentana.state = ahora ? .off : .on
    }
    @objc private func servidores() {
        modelo.usarServidoresDeApple.toggle()
        itemServidores.state = modelo.usarServidoresDeApple ? .on : .off
    }
}

@main
struct DimeloApp {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegado = AppDelegate()
        app.delegate = delegado
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
