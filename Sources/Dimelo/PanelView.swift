import SwiftUI

struct PanelView: View {
    @Bindable var m: Modelo
    var minimizar: () -> Void = {}
    @State private var confirmarVaciado = false

    var body: some View {
        VStack(spacing: 0) {
            encabezado
            Divider()
            lista
            Divider()
            pie
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var encabezado: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(m.grabando ? Color.red : Color.secondary.opacity(0.4))
                .frame(width: 10, height: 10)
            Text(m.grabando ? "Escuchando…" : "Dímelo")
                .font(.system(size: 13, weight: .semibold))
            Spacer()
            Button(m.grabando ? "Parar" : "Grabar") { m.alternar() }
            Text("⌘⇧D").font(.system(size: 11)).foregroundStyle(.secondary)
            Button { minimizar() } label: { Label("Minimizar", systemImage: "minus") }
                .help("Esconde la ventana. Si estás grabando, sigue grabando.")
        }
        .padding(12)
    }

    private var lista: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if m.notas.isEmpty && m.parcial.isEmpty {
                        Text("Tocá Grabar (o ⌘⇧D) y empezá a hablar. Volvé a tocarlo para parar. Cada grabación queda guardada acá.")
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
                            VStack(alignment: .leading, spacing: 2) {
                                if let fecha = nota.fecha {
                                    Text(fecha.formatted(date: .abbreviated, time: .shortened))
                                        .font(.system(size: 10))
                                        .foregroundStyle(.secondary)
                                }
                                TextField("", text: $nota.texto, axis: .vertical)
                                    .textFieldStyle(.plain)
                                    .font(.system(size: 13))
                            }
                            Button { m.copiar(nota.texto) } label: {
                                Image(systemName: "doc.on.doc").font(.system(size: 10))
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.secondary)
                            .help("Copiar esta nota")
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
            Toggle("Mayor precisión (usa los servidores de Apple)", isOn: $m.servidoresApple)
                .help("Se aplica desde la próxima grabación. Tu audio viaja a Apple.")
            Toggle("Botón flotante", isOn: $m.botonFlotante)
            if !m.aviso.isEmpty {
                Text(m.aviso).font(.system(size: 11)).foregroundStyle(.red)
            }
            HStack {
                Button(m.copiado ? "¡Copiado!" : "Copiar todo") { m.copiarTodo() }
                    .buttonStyle(.borderedProminent)
                Spacer()
                Button("Vaciar") { confirmarVaciado = true }
                    .disabled(m.notas.isEmpty)
                    .confirmationDialog("¿Borrar todo el historial?", isPresented: $confirmarVaciado) {
                        Button("Borrar", role: .destructive) { m.vaciar() }
                        Button("Cancelar", role: .cancel) {}
                    }
            }
        }
        .padding(12)
    }
}
