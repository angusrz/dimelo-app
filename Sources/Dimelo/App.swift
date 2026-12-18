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
    var item: NSStatusItem!
    var itemServidores: NSMenuItem!
    var itemDictar: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        armarPanel()
        armarMenu()
        modelo.alCambiarEstado = { [weak self] in self?.actualizarIcono() }
        actualizarIcono()

        let mods = controlKey | optionKey
        Atajos.registrar(tecla: kVK_ANSI_D, modificadores: mods) { [weak self] in
            guard let self else { return }
            if !self.panel.isVisible { self.mostrarPanel() }
            self.modelo.alternar()
        }
        Atajos.registrar(tecla: kVK_ANSI_C, modificadores: mods) { [weak self] in self?.modelo.copiarTodo() }
        Atajos.registrar(tecla: kVK_ANSI_M, modificadores: mods) { [weak self] in self?.alternarPanel() }

        mostrarPanel()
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
        p.contentView = NSHostingView(rootView: PanelView(m: modelo))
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

    // MARK: - Barra de menú

    private func armarMenu() {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        itemDictar = menu.addItem(withTitle: "Dictar  (⌃⌥D)", action: #selector(dictar), keyEquivalent: "")
        menu.addItem(withTitle: "Copiar todo  (⌃⌥C)", action: #selector(copiar), keyEquivalent: "")
        menu.addItem(withTitle: "Mostrar u ocultar panel  (⌃⌥M)", action: #selector(panelMenu), keyEquivalent: "")
        menu.addItem(withTitle: "Vaciar lista", action: #selector(vaciar), keyEquivalent: "")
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
        itemDictar?.title = modelo.grabando ? "Parar  (⌃⌥D)" : "Dictar  (⌃⌥D)"
    }

    @objc private func dictar() { mostrarPanel(); modelo.alternar() }
    @objc private func copiar() { modelo.copiarTodo() }
    @objc private func panelMenu() { alternarPanel() }
    @objc private func vaciar() { modelo.vaciar() }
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
