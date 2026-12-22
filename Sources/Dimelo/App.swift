import AppKit
import Carbon.HIToolbox
import SwiftUI

/// Panel que flota sobre las demás apps y no les roba el foco al aparecer.
final class PanelFlotante: NSPanel {
    override var canBecomeKey: Bool { true }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    let modelo = Modelo()
    var panel: PanelFlotante!
    var burbuja: PanelFlotante!
    var item: NSStatusItem!
    var itemServidores: NSMenuItem!
    var itemDictar: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        armarMenuPrincipal()
        armarPanel()
        armarMenu()
        modelo.alCambiarEstado = { [weak self] in
            guard let self else { return }
            self.actualizarIcono()
            // Al grabar se abre la ventana: lo dictado va primero. Si la escondés, queda el micrófono.
            if self.modelo.grabando { self.mostrarPanel() }
        }
        actualizarIcono()

        Atajos.registrar(tecla: kVK_ANSI_D, modificadores: cmdKey | shiftKey) { [weak self] in self?.modelo.alternar() }
        modelo.alGuardarNota = { [weak self] in self?.mostrarPanel() }
        armarBurbuja()
        mostrarPanel()
    }

    /// Clic en el ícono del Dock: vuelve la ventana.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        mostrarPanel()
        return false
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        itemServidores.state = modelo.servidoresApple ? .on : .off
    }

    // Cuando el texto no se ve, se ve el micrófono flotante. Minimizar o cerrar no corta la grabación.
    func windowDidMiniaturize(_ notification: Notification) { burbuja.orderFrontRegardless() }
    func windowDidDeminiaturize(_ notification: Notification) { burbuja.orderOut(nil) }
    func windowWillClose(_ notification: Notification) { burbuja.orderFrontRegardless() }

    func applicationWillTerminate(_ notification: Notification) {
        modelo.parar()
    }

    private func armarMenuPrincipal() {
        let barra = NSMenu()
        func agregar(_ titulo: String, _ entradas: [(String, Selector, String)]) {
            let m = NSMenu(title: titulo)
            for (t, a, k) in entradas { m.addItem(withTitle: t, action: a, keyEquivalent: k) }
            let i = NSMenuItem()
            i.submenu = m
            barra.addItem(i)
        }
        agregar("Dímelo", [("Salir de Dímelo", #selector(NSApplication.terminate(_:)), "q")])
        agregar("Edición", [("Cortar", #selector(NSText.cut(_:)), "x"), ("Copiar", #selector(NSText.copy(_:)), "c"),
                            ("Pegar", #selector(NSText.paste(_:)), "v"), ("Seleccionar todo", #selector(NSText.selectAll(_:)), "a")])
        agregar("Ventana", [("Minimizar", #selector(NSWindow.performMiniaturize(_:)), "m"),
                            ("Cerrar", #selector(NSWindow.performClose(_:)), "w")])
        NSApp.mainMenu = barra
    }

    // MARK: - Panel

    private func armarPanel() {
        let p = PanelFlotante(
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 460),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .nonactivatingPanel],
            backing: .buffered, defer: false)
        p.title = "Dímelo"
        p.isFloatingPanel = true
        p.level = .floating
        p.hidesOnDeactivate = false
        p.isReleasedWhenClosed = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let contenido = NSHostingView(rootView: PanelView(m: modelo))
        contenido.sizingOptions = []   // que el contenido no fije el tamaño de la ventana
        p.contentView = contenido
        p.contentMinSize = NSSize(width: 260, height: 200)
        p.delegate = self
        p.setFrameAutosaveName("PanelDimelo")
        if !p.setFrameUsingName("PanelDimelo"), let pantalla = NSScreen.main {
            let f = pantalla.visibleFrame
            p.setFrameOrigin(NSPoint(x: f.maxX - 360, y: f.maxY - 480))
        }
        panel = p
    }

    func mostrarPanel() {
        if panel.isMiniaturized { panel.deminiaturize(nil) }
        panel.orderFrontRegardless()
        burbuja?.orderOut(nil)
    }

    func alternarPanel() {
        panel.isVisible ? panel.performClose(nil) : mostrarPanel()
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
    }

    // MARK: - Barra de menú

    private func armarMenu() {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        itemDictar = menu.addItem(withTitle: "Grabar  (⌘⇧D)", action: #selector(dictar), keyEquivalent: "")
        menu.addItem(withTitle: "Copiar todo", action: #selector(copiar), keyEquivalent: "")
        menu.addItem(withTitle: "Mostrar u ocultar el texto", action: #selector(panelMenu), keyEquivalent: "")
        menu.addItem(withTitle: "Vaciar historial…", action: #selector(vaciar), keyEquivalent: "")
        menu.addItem(.separator())
        itemServidores = menu.addItem(withTitle: "Usar servidores de Apple (más preciso)", action: #selector(servidores), keyEquivalent: "")
        itemServidores.state = modelo.servidoresApple ? .on : .off
        menu.addItem(withTitle: "Clave de Groq (Whisper)…", action: #selector(claveGroq), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Salir de Dímelo", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.delegate = self
        for i in menu.items where i.action != #selector(NSApplication.terminate(_:)) { i.target = self }
        item.menu = menu
    }

    private func actualizarIcono() {
        let nombre = modelo.grabando ? "mic.fill" : "mic"
        var img = NSImage(systemSymbolName: nombre, accessibilityDescription: "Dímelo")
        if modelo.grabando {
            // El color va en el símbolo: el tinte del botón no se aplica a una imagen que no es plantilla.
            img = img?.withSymbolConfiguration(.init(paletteColors: [.systemRed]))
        }
        img?.isTemplate = !modelo.grabando
        item.button?.image = img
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
    @objc private func claveGroq() {
        let alerta = NSAlert()
        alerta.messageText = "Clave de Groq (Whisper)"
        alerta.informativeText = "Con una clave, al parar cada grabación el audio se envía a Groq y Whisper reescribe el texto. "
            + "La clave queda en el Llavero de tu Mac."
        let campo = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        campo.placeholderString = Whisper.clave == nil ? "gsk_…" : "Ya hay una clave guardada"
        alerta.accessoryView = campo
        alerta.addButton(withTitle: "Guardar")
        alerta.addButton(withTitle: "Cancelar")
        if Whisper.clave != nil { alerta.addButton(withTitle: "Quitar clave") }
        alerta.window.initialFirstResponder = campo
        NSApp.activate(ignoringOtherApps: true)
        let respuesta = alerta.runModal()
        if respuesta == .alertThirdButtonReturn { _ = Whisper.guardarClave(""); return }
        // Guardar con el campo vacío no toca la clave que ya estaba.
        guard respuesta == .alertFirstButtonReturn, !campo.stringValue.isEmpty else { return }
        if !Whisper.guardarClave(campo.stringValue) {
            let falla = NSAlert()
            falla.messageText = "No pude guardar la clave en el Llavero."
            falla.runModal()
        }
    }
    @objc private func servidores() {
        modelo.servidoresApple.toggle()
        itemServidores.state = modelo.servidoresApple ? .on : .off
    }
}

@main
struct DimeloApp {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegado = AppDelegate()
        app.delegate = delegado
        app.setActivationPolicy(.regular)   // ícono en el Dock, para volver después de minimizar
        app.run()
    }
}
