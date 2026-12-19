import SwiftUI

struct PanelView: View {
    @Bindable var m: Modelo
    var alMinimizar: () -> Void = {}

    var body: some View {
        VStack(spacing: 0) {
            encabezado
            Divider()
            lista
            Divider()
            pie
        }
        .frame(minWidth: 320, minHeight: 380)
    }

    private var encabezado: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(m.grabando ? Color.red : Color.secondary.opacity(0.4))
                .frame(width: 10, height: 10)
            Text(m.grabando ? "Escuchando…" : "Dímelo")
                .font(.system(size: 13, weight: .semibold))
            Spacer()
            Button(m.grabando ? "Parar" : "Dictar") { m.alternar() }
            Button { alMinimizar() } label: {
                Image(systemName: "minus").font(.system(size: 11, weight: .bold))
            }
            .help("Minimizar (queda el botón del micrófono)")
        }
        .padding(12)
    }

    private var lista: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if m.notas.isEmpty && m.parcial.isEmpty {
                        Text("Tocá el botón del micrófono (o ⌘⇧D) desde cualquier ventana y empezá a hablar. Cuando lo tocás de nuevo, se frena y queda tu nota acá. Después copiás todo y lo pegás en Claude Code.")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .padding(.top, 4)
                    }
                    ForEach($m.notas) { $nota in
                        HStack(alignment: .top, spacing: 8) {
                            Text("\((m.notas.firstIndex(where: { $0.id == nota.id }) ?? 0) + 1).")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .frame(width: 22, alignment: .trailing)
                            TextField("", text: $nota.texto, axis: .vertical)
                                .textFieldStyle(.plain)
                                .font(.system(size: 13))
                            Button { m.borrar(nota) } label: {
                                Image(systemName: "xmark").font(.system(size: 9, weight: .bold))
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.secondary)
                            .help("Borrar esta nota")
                        }
                        .id(nota.id)
                    }
                    if !m.parcial.isEmpty {
                        Text(m.parcial)
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.12)))
                            .id("parcial")
                    }
                }
                .padding(12)
            }
            .onChange(of: m.notas.count) { _, _ in
                if let ultima = m.notas.last { withAnimation { proxy.scrollTo(ultima.id, anchor: .bottom) } }
            }
            .onChange(of: m.parcial) { _, nuevo in
                if !nuevo.isEmpty { proxy.scrollTo("parcial", anchor: .bottom) }
            }
        }
    }

    private var pie: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !m.aviso.isEmpty {
                Text(m.aviso).font(.system(size: 11)).foregroundStyle(.red)
            }
            HStack {
                Button(m.copiado ? "¡Copiado!" : "Copiar todo") { m.copiarTodo() }
                    .buttonStyle(.borderedProminent)
                Spacer()
                Button("Vaciar") { m.vaciar() }
                    .disabled(m.notas.isEmpty)
            }
        }
        .padding(12)
    }
}
