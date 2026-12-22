import Foundation
import Security

/// Transcripción final con Whisper (servicio de Groq). Solo se usa si hay una clave cargada.
enum Whisper {
    private static let url = URL(string: "https://api.groq.com/openai/v1/audio/transcriptions")!
    private static let consulta: [CFString: Any] = [
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: "local.dimelo",
        kSecAttrAccount: "groq",
    ]

    // MARK: - Clave (en el Llavero de macOS, nunca en el código ni en un archivo)

    static var clave: String? {
        var q = consulta
        q[kSecReturnData] = true
        var salida: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &salida) == errSecSuccess,
              let datos = salida as? Data else { return nil }
        return String(data: datos, encoding: .utf8)
    }

    /// Con texto vacío borra la clave. Devuelve false si el Llavero no la aceptó.
    static func guardarClave(_ nueva: String) -> Bool {
        SecItemDelete(consulta as CFDictionary)
        let limpia = nueva.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpia.isEmpty else { return true }
        var q = consulta
        q[kSecValueData] = Data(limpia.utf8)
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }

    // MARK: - Transcripción

    struct Falla: LocalizedError {
        let errorDescription: String?
    }

    static func transcribir(_ audio: URL, clave: String) async throws -> String {
        let limite = "dimelo-\(UUID().uuidString)"
        var cuerpo = Data()
        func campo(_ nombre: String, _ valor: String) {
            cuerpo.append(Data("--\(limite)\r\nContent-Disposition: form-data; name=\"\(nombre)\"\r\n\r\n\(valor)\r\n".utf8))
        }
        campo("model", "whisper-large-v3")
        campo("language", "es")
        campo("temperature", "0")
        campo("response_format", "json")
        // Ejemplo de estilo y vocabulario: ayuda a que escriba bien los términos de diseño.
        campo("prompt", "Revisión de diseño web en español argentino. Fijate el hero, el header, el footer, el padding, el hover, el CTA y la versión mobile en Figma, Chrome y Claude Code.")
        cuerpo.append(Data("--\(limite)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"dictado.m4a\"\r\nContent-Type: audio/mp4\r\n\r\n".utf8))
        cuerpo.append(try Data(contentsOf: audio))
        cuerpo.append(Data("\r\n--\(limite)--\r\n".utf8))

        var pedido = URLRequest(url: url)
        pedido.httpMethod = "POST"
        pedido.timeoutInterval = 90
        pedido.setValue("Bearer \(clave)", forHTTPHeaderField: "Authorization")
        pedido.setValue("multipart/form-data; boundary=\(limite)", forHTTPHeaderField: "Content-Type")
        let (datos, respuesta) = try await URLSession.shared.upload(for: pedido, from: cuerpo)

        let codigo = (respuesta as? HTTPURLResponse)?.statusCode ?? 0
        guard codigo == 200 else {
            let motivo = codigo == 401 ? "La clave de Groq no es válida."
                : codigo == 429 ? "Se alcanzó el límite gratuito de Groq."
                : "Groq respondió con error \(codigo)."
            throw Falla(errorDescription: motivo)
        }
        struct Respuesta: Decodable { let text: String }
        return try JSONDecoder().decode(Respuesta.self, from: datos).text
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
