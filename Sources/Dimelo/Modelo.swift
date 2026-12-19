import AppKit
import Observation

struct Nota: Identifiable, Codable, Equatable {
    var id = UUID()
    var texto: String
    var fecha: Date? = Date()
}

@MainActor
@Observable
final class Modelo {
    var notas: [Nota] = [] { didSet { guardar() } }
    var parcial = ""   // lo dictado en la grabación en curso
    var grabando = false
    var aviso = ""
    var copiado = false
    var botonFlotante = UserDefaults.standard.bool(forKey: "botonFlotante") {
        didSet { UserDefaults.standard.set(botonFlotante, forKey: "botonFlotante"); alCambiarBoton?() }
    }
    // Activado por defecto: es bastante más preciso que el reconocimiento dentro de la Mac.
    var servidoresApple = UserDefaults.standard.object(forKey: "servidoresApple") as? Bool ?? true {
        didSet { UserDefaults.standard.set(servidoresApple, forKey: "servidoresApple"); dictado.usarServidoresDeApple = servidoresApple }
    }
    @ObservationIgnored var alCambiarBoton: (() -> Void)?

    /// Lo llama la app para actualizar el ícono de la barra de menú.
    @ObservationIgnored var alCambiarEstado: (() -> Void)?

    /// Se llama cuando una grabación termina y queda guardada.
    @ObservationIgnored var alGuardarNota: (() -> Void)?

    @ObservationIgnored private let dictado = Dictado()
    @ObservationIgnored private var notaActual: UUID?
    @ObservationIgnored private var abrirAlGuardar = true

    init() {
        cargar()
        recuperarBorrador()
        dictado.usarServidoresDeApple = servidoresApple
        dictado.alParcial = { [weak self] t in self?.actualizarParcial(t) }
        dictado.alTramo = { [weak self] t in self?.agregarTramo(t) }
        dictado.alTerminar = { [weak self] in self?.terminarNota() }
        dictado.alError = { [weak self] m in
            self?.aviso = m
            self?.grabando = false
            self?.terminarNota()
            self?.alCambiarEstado?()
        }
    }

    // MARK: - Dictado

    func alternar() {
        grabando ? parar() : empezar()
    }

    func empezar() {
        guard !grabando else { return }
        aviso = ""
        copiado = false
        dictado.cerrarPendiente()
        notaActual = nil
        grabando = true
        alCambiarEstado?()
        NSSound(named: "Tink")?.play()
        Task { await dictado.iniciar() }
    }

    func parar(abrir: Bool = true) {
        guard grabando else { return }
        grabando = false
        alCambiarEstado?()
        NSSound(named: "Pop")?.play()
        abrirAlGuardar = abrir
        dictado.parar()
    }

    private func actualizarParcial(_ t: String) {
        parcial = t
        // Borrador en disco, por si la app se cierra en medio de un dictado.
        UserDefaults.standard.set(t, forKey: "borrador")
    }

    /// Cada tramo se guarda apenas llega; mientras dictás se suman a la misma nota.
    private func agregarTramo(_ texto: String) {
        if let id = notaActual, let i = notas.firstIndex(where: { $0.id == id }) {
            notas[i].texto += " " + texto
        } else {
            let n = Nota(texto: texto)
            notas.append(n)
            notaActual = n.id
        }
        actualizarParcial("")
    }

    private func terminarNota() {
        let habiaNota = notaActual != nil
        notaActual = nil
        actualizarParcial("")
        if habiaNota && abrirAlGuardar { alGuardarNota?() }
        abrirAlGuardar = true
    }

    // MARK: - Lista

    /// El texto que se pega en Claude Code.
    var textoParaCopiar: String {
        let lineas = notas
            .map { $0.texto.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !lineas.isEmpty else { return "" }
        let numeradas = lineas.enumerated().map { "\($0.offset + 1). \($0.element)" }
        return "Cambios que quiero hacer:\n\n" + numeradas.joined(separator: "\n")
    }

    func copiarTodo() {
        let texto = textoParaCopiar
        guard !texto.isEmpty else { aviso = "No hay nada para copiar todavía."; return }
        copiar(texto)
    }

    func copiar(_ texto: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(texto, forType: .string)
        aviso = ""
        copiado = true
        NSSound(named: "Glass")?.play()
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            copiado = false
        }
    }

    func vaciar() {
        notas = []
        aviso = ""
    }

    func borrar(_ nota: Nota) {
        notas.removeAll { $0.id == nota.id }
    }

    // MARK: - Guardado (para no perder la lista si se cierra la app)

    private var archivo: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Dimelo", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent("notas.json")
    }

    private func guardar() {
        guard let datos = try? JSONEncoder().encode(notas) else { return }
        try? datos.write(to: archivo, options: .atomic)
    }

    private func cargar() {
        guard let datos = try? Data(contentsOf: archivo),
              let n = try? JSONDecoder().decode([Nota].self, from: datos) else { return }
        notas = n
    }

    private func recuperarBorrador() {
        guard let t = UserDefaults.standard.string(forKey: "borrador"), !t.isEmpty else { return }
        notas.append(Nota(texto: t))
        UserDefaults.standard.removeObject(forKey: "borrador")
    }
}
