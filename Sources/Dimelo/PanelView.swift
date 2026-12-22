import SwiftUI

/// Ventana minimalista: casi todo es texto, con una barra chica abajo.
struct PanelView: View {
    @Bindable var m: Modelo
    @State private var confirmarVaciado = false
    @State private var notaSenalada: Nota.ID?

    var body: some View {
        VStack(spacing: 0) {
            lista
            Divider().opacity(0.5)
            barra
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var lista: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if m.notas.isEmpty && m.parcial.isEmpty {
                        Text("Tocá el micrófono y empezá a hablar.")
                            .font(.system(size: 14))
                            .foregroundStyle(.tertiary)
                    }
                    ForEach($m.notas) { $nota in
                        HStack(alignment: .top, spacing: 8) {
                            TextField("", text: $nota.texto, axis: .vertical)
                                .textFieldStyle(.plain)
                                .font(.system(size: 15))
                                .lineSpacing(3)
                            // Los botones de cada nota aparecen al pasar el mouse.
                            HStack(spacing: 8) {
                                icono("doc.on.doc", "Copiar esta nota") { m.copiar(nota.texto) }
                                icono("xmark", "Borrar esta nota") { m.borrar(nota) }
                            }
                            .opacity(notaSenalada == nota.id ? 1 : 0)
                        }
                        .contentShape(Rectangle())
                        .onHover { dentro in
                            if dentro { notaSenalada = nota.id } else if notaSenalada == nota.id { notaSenalada = nil }
                        }
                        .help(nota.fecha?.formatted(date: .abbreviated, time: .shortened) ?? "")
                        .id(nota.id)
                    }
                    if !m.parcial.isEmpty {
                        Text(m.parcial)
                            .font(.system(size: 15))
                            .lineSpacing(3)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id("parcial")
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .onChange(of: m.notas.last?.texto) { _, _ in
                if let ultima = m.notas.last, m.grabando { proxy.scrollTo(ultima.id, anchor: .bottom) }
            }
            .onChange(of: m.parcial) { _, nuevo in
                if !nuevo.isEmpty { proxy.scrollTo("parcial", anchor: .bottom) }
            }
        }
    }

    private var barra: some View {
        HStack(spacing: 10) {
            Button { m.alternar() } label: {
                Image(systemName: m.grabando ? "stop.fill" : "mic.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(m.grabando ? Color.red : Color(white: 0.3)))
            }
            .buttonStyle(.plain)
            .help("Grabar o parar (⌘⇧D)")

            Text(m.aviso.isEmpty ? (m.grabando ? "Escuchando…" : m.afinando > 0 ? "Afinando el texto…" : "⌘⇧D") : m.aviso)
                .font(.system(size: 11))
                .foregroundStyle(m.aviso.isEmpty ? Color.secondary : Color.red)
                .lineLimit(2)
            Spacer()
            icono(m.copiado ? "checkmark" : "doc.on.doc", "Copiar todo", tamano: 14) { m.copiarTodo() }
            icono("trash", "Borrar el historial", tamano: 14) { confirmarVaciado = true }
                .disabled(m.notas.isEmpty)
                .confirmationDialog("¿Borrar todo el historial?", isPresented: $confirmarVaciado) {
                    Button("Borrar", role: .destructive) { m.vaciar() }
                    Button("Cancelar", role: .cancel) {}
                }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func icono(_ nombre: String, _ ayuda: String, tamano: CGFloat = 11, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            Image(systemName: nombre)
                .font(.system(size: tamano))
                .frame(width: tamano + 10, height: tamano + 10)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .help(ayuda)
    }
}
