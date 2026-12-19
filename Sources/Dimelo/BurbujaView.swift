import SwiftUI

/// Botón redondo flotante: un toque empieza a grabar, otro toque frena y abre las notas.
struct BurbujaView: View {
    @Bindable var m: Modelo
    var alToque: () -> Void
    @State private var pulso = false

    var body: some View {
        ZStack {
            if m.grabando {
                Circle()
                    .stroke(Color.red.opacity(0.5), lineWidth: 3)
                    .frame(width: 60, height: 60)
                    .scaleEffect(pulso ? 1.25 : 1.0)
                    .opacity(pulso ? 0 : 1)
                    .animation(.easeOut(duration: 1.1).repeatForever(autoreverses: false), value: pulso)
            }
            Circle()
                .fill(m.grabando ? Color.red : Color(white: 0.12))
                .frame(width: 56, height: 56)
                .shadow(color: .black.opacity(0.3), radius: 6, y: 2)
            Image(systemName: m.grabando ? "stop.fill" : "mic.fill")
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(.white)
            if !m.notas.isEmpty {
                Text("\(m.notas.count)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 5)
                    .frame(minWidth: 18, minHeight: 18)
                    .background(Capsule().fill(Color.blue))
                    .offset(x: 21, y: -21)
            }
        }
        .frame(width: 80, height: 80)
        .contentShape(Circle())
        .onTapGesture { alToque() }
        .onChange(of: m.grabando) { _, g in pulso = g }
        .help("Tocá para dictar o parar")
    }
}
