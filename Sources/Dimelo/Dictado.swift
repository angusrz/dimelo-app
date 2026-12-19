import AVFoundation
import Speech

/// Pasa los buffers de audio (que llegan en otro hilo) al pedido de reconocimiento actual.
final class Puente: @unchecked Sendable {
    private let lock = NSLock()
    private var pedido: SFSpeechAudioBufferRecognitionRequest?

    func poner(_ p: SFSpeechAudioBufferRecognitionRequest?) {
        lock.lock(); pedido = p; lock.unlock()
    }
    func agregar(_ b: AVAudioPCMBuffer) {
        lock.lock(); let p = pedido; lock.unlock()
        p?.append(b)
    }
    func cerrarAudio() {
        lock.lock(); let p = pedido; lock.unlock()
        p?.endAudio()
    }
}

/// Funciones fuera del hilo principal: los callbacks de audio y de voz llegan en otros hilos
/// y si se crean dentro de código @MainActor, Swift los corta.
enum Auxiliar {
    static func instalarMicrofono(_ engine: AVAudioEngine, puente: Puente) throws {
        let entrada = engine.inputNode
        let formato = entrada.outputFormat(forBus: 0)
        entrada.installTap(onBus: 0, bufferSize: 2048, format: formato) { buffer, _ in
            puente.agregar(buffer)
        }
        engine.prepare()
        try engine.start()
    }

    static func lanzar(
        _ reconocedor: SFSpeechRecognizer,
        pedido: SFSpeechAudioBufferRecognitionRequest,
        alResultado: @escaping @Sendable (String?, Bool, Bool, Error?) -> Void
    ) -> SFSpeechRecognitionTask {
        reconocedor.recognitionTask(with: pedido) { resultado, error in
            alResultado(resultado?.bestTranscription.formattedString,
                        resultado?.speechRecognitionMetadata != nil,
                        resultado?.isFinal ?? false, error)
        }
    }
}

/// Escucha el micrófono y entrega el texto por tramos. Si el reconocimiento se corta
/// (límite de tiempo, silencio), arranca otro solo mientras sigas dictando.
@MainActor
final class Dictado {
    var alParcial: ((String) -> Void)?
    var alTramo: ((String) -> Void)?       // texto final de un tramo
    var alTerminar: (() -> Void)?          // ya procesó todo después de parar
    var alError: ((String) -> Void)?

    /// Más preciso, pero manda el audio a Apple. Apagado = todo en tu Mac, si el idioma lo permite.
    var usarServidoresDeApple = false

    private let engine = AVAudioEngine()
    private let puente = Puente()
    private var reconocedor: SFSpeechRecognizer?
    private var tarea: SFSpeechRecognitionTask?
    private var activo = false
    private var esperandoFinal = false
    private var tramos = Tramos()
    private var inicioTarea = Date()
    private var cancelado = false
    private var generacion = 0
    private var fallosSeguidos = 0

    /// Vocabulario de revisión de diseño, para que lo reconozca mejor.
    private let vocabulario = [
        "hero", "footer", "header", "navbar", "padding", "margin", "responsive", "mobile",
        "desktop", "tablet", "scroll", "hover", "CTA", "Claude", "Figma", "Chrome", "Netlify",
        "banner", "grid", "layout", "tipografía", "kerning", "interlineado", "gradiente",
        "wireframe", "sticky", "carrusel", "mockup", "viewport", "breakpoint",
    ]

    var grabando: Bool { activo }

    func iniciar() async {
        cancelado = false
        guard await permisos(), !cancelado, !activo else { return }
        guard let r = elegirReconocedor() else {
            alError?("No encontré un reconocimiento de voz en español disponible en esta Mac.")
            return
        }
        reconocedor = r
        activo = true
        fallosSeguidos = 0
        do {
            try Auxiliar.instalarMicrofono(engine, puente: puente)
        } catch {
            activo = false
            alError?("No pude abrir el micrófono: \(error.localizedDescription)")
            return
        }
        nuevaTarea()
    }

    /// Si quedó un dictado anterior esperando el resultado final, lo guarda ya.
    func cerrarPendiente() {
        if esperandoFinal { cerrarTramo(texto: tramos.texto) }
    }

    func parar() {
        cancelado = true
        guard activo else { alTerminar?(); return }
        activo = false
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        puente.cerrarAudio()
        esperandoFinal = true
        let gen = generacion
        // Si Apple no manda el resultado final, usamos lo último que escuchamos.
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            guard let self, self.generacion == gen, self.esperandoFinal else { return }
            self.cerrarTramo(texto: self.tramos.texto)
        }
    }

    // MARK: - Interno

    private func permisos() async -> Bool {
        let voz = await withCheckedContinuation { (c: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus, Never>) in
            SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0) }
        }
        guard voz == .authorized else {
            alError?("Falta el permiso de Reconocimiento de voz. Activalo en Ajustes del Sistema → Privacidad y seguridad.")
            return false
        }
        let mic = await AVCaptureDevice.requestAccess(for: .audio)
        guard mic else {
            alError?("Falta el permiso del micrófono. Activalo en Ajustes del Sistema → Privacidad y seguridad.")
            return false
        }
        return true
    }

    private func elegirReconocedor() -> SFSpeechRecognizer? {
        for id in ["es-AR", "es-419", "es-MX", "es-US", "es-ES"] {
            if let r = SFSpeechRecognizer(locale: Locale(identifier: id)), r.isAvailable { return r }
        }
        return nil
    }

    private func nuevaTarea() {
        guard let r = reconocedor else { return }
        generacion += 1
        let gen = generacion
        let pedido = SFSpeechAudioBufferRecognitionRequest()
        pedido.shouldReportPartialResults = true
        pedido.taskHint = .dictation
        pedido.addsPunctuation = true
        pedido.contextualStrings = vocabulario
        if !usarServidoresDeApple && r.supportsOnDeviceRecognition {
            pedido.requiresOnDeviceRecognition = true
        }
        tramos = Tramos()
        inicioTarea = Date()
        puente.poner(pedido)
        tarea = Auxiliar.lanzar(r, pedido: pedido) { [weak self] texto, cierra, fin, error in
            Task { @MainActor in
                self?.recibir(gen: gen, texto: texto, cierra: cierra, fin: fin, error: error)
            }
        }
    }

    private func recibir(gen: Int, texto: String?, cierra: Bool, fin: Bool, error: Error?) {
        guard gen == generacion else { return }
        if let t = texto, !t.isEmpty {
            tramos.recibir(t, cierraFrase: cierra)
            fallosSeguidos = 0
            alParcial?(tramos.texto)
        }
        guard fin || error != nil else { return }
        cerrarTramo(texto: tramos.texto)
    }

    private func cerrarTramo(texto: String) {
        generacion += 1   // ignora lo que llegue tarde de la tarea anterior
        tarea?.cancel()
        tarea = nil
        tramos = Tramos()
        let limpio = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        if !limpio.isEmpty { alTramo?(limpio) }
        alParcial?("")
        guard activo else {
            esperandoFinal = false
            puente.poner(nil)
            alTerminar?()
            return
        }
        // El silencio no corta el dictado. Solo nos rendimos si falla al instante muchas veces seguidas.
        if limpio.isEmpty && Date().timeIntervalSince(inicioTarea) < 1 {
            fallosSeguidos += 1
            if fallosSeguidos > 10 {
                parar()
                alError?("El reconocimiento de voz no responde. Probá de nuevo.")
                return
            }
            let gen = generacion
            Task { [weak self] in
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard let self, self.activo, self.generacion == gen else { return }
                self.nuevaTarea()
            }
        } else {
            nuevaTarea()
        }
    }
}
