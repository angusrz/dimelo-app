import Foundation

/// Junta lo que va entregando el reconocimiento de voz. Después de una pausa, Apple
/// vuelve a empezar la frase de cero: acá se guarda lo anterior para que no se pierda.
struct Tramos {
    private var cerrados: [String] = []
    private var actual = ""

    var texto: String {
        (cerrados + [actual]).filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// `cierraFrase` es true cuando Apple da por terminada la frase (suele pasar al hacer una pausa).
    mutating func recibir(_ nuevo: String, cierraFrase: Bool) {
        var t = nuevo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }

        // Algunas veces el texto llega acumulado: sacamos lo que ya teníamos.
        let previo = cerrados.joined(separator: " ")
        if previo.count > 20, t.lowercased().hasPrefix(previo.lowercased()) {
            t = String(t.dropFirst(previo.count)).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        // El resultado final repite la última frase: no la duplicamos.
        if actual.isEmpty, let ultima = cerrados.last, Self.igual(ultima, t) { return }
        // Arrancó de cero sin avisar: guardamos lo que había.
        if actual.count >= 12, t.count < actual.count / 2, Self.primeraPalabra(t) != Self.primeraPalabra(actual) {
            cerrados.append(actual)
        }
        actual = t
        if cierraFrase, !actual.isEmpty {
            cerrados.append(actual)
            actual = ""
        }
    }

    private static func igual(_ a: String, _ b: String) -> Bool {
        func limpio(_ s: String) -> String { s.lowercased().filter { $0.isLetter || $0.isNumber } }
        return limpio(a) == limpio(b)
    }

    private static func primeraPalabra(_ s: String) -> String {
        s.lowercased().split(separator: " ").first.map { String($0.filter(\.isLetter)) } ?? ""
    }
}
