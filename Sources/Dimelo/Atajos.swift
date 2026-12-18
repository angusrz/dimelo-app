import Carbon.HIToolbox

/// Atajos globales (funcionan con cualquier app al frente). No piden permiso de accesibilidad.
@MainActor
enum Atajos {
    nonisolated(unsafe) private static var acciones: [UInt32: () -> Void] = [:]
    private static var instalado = false
    private static var refs: [EventHotKeyRef?] = []

    static func registrar(tecla: Int, modificadores: Int, accion: @escaping () -> Void) {
        instalar()
        let id = UInt32(acciones.count + 1)
        acciones[id] = accion
        var ref: EventHotKeyRef?
        let hkID = EventHotKeyID(signature: 0x444D4C4F, id: id)
        RegisterEventHotKey(UInt32(tecla), UInt32(modificadores), hkID, GetApplicationEventTarget(), 0, &ref)
        refs.append(ref)
    }

    private static func instalar() {
        guard !instalado else { return }
        instalado = true
        var tipo = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, evento, _ -> OSStatus in
            var hk = EventHotKeyID()
            GetEventParameter(evento, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &hk)
            let id = hk.id
            DispatchQueue.main.async { Atajos.acciones[id]?() }
            return noErr
        }, 1, &tipo, nil, nil)
    }
}
