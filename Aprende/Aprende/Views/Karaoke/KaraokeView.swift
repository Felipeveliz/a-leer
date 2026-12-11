import SwiftUI

// MARK: - Karaoke
//
// Dos modos sobre el mismo video: por pedacitos (uno se repite solo hasta que el
// niño se lo sabe) y la canción completa. No hay estrellas ni calificación: la app
// no puede saber si cantó bien, igual que en Español.

struct KaraokeView: View {
    @StateObject private var player = KaraokePlayer()
    @ObservedObject private var store = KaraokeStore.shared
    @State private var completa = false

    var body: some View {
        ZStack {
            ScreenBackground()
            // El video va fuera del scroll para que nunca se pierda de vista.
            VStack(spacing: 14) {
                VideoDeKaraoke(player: player)
                ScrollView {
                    VStack(spacing: 18) {
                        selector
                        if completa {
                            CancionCompleta(player: player)
                        } else {
                            PorPedacitos(player: player) { completa = true }
                        }
                        avisoDeLetra
                    }
                    .padding(.bottom, 30)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .frame(maxWidth: 700)
        }
        .navigationTitle("🎤 Karaoke")
        .navigationBarTitleDisplayMode(.inline)
        .task { await store.descargaLetra() }
        .onChange(of: completa) { _, _ in player.pausa() }
        .onDisappear { player.pausa() }
    }

    private var selector: some View {
        Picker("Modo", selection: $completa) {
            Text("🧩 Por pedacitos").tag(false)
            Text("🎤 Completa").tag(true)
        }
        .pickerStyle(.segmented)
    }

    @ViewBuilder
    private var avisoDeLetra: some View {
        if store.estadoDeLetra == .fallo {
            Button("No se pudo bajar la letra. Intentar otra vez") {
                Task { await store.descargaLetra() }
            }
            .font(.kid(15, .semibold))
        }
    }
}

// MARK: - Por pedacitos

private struct PorPedacitos: View {
    @ObservedObject var player: KaraokePlayer
    @ObservedObject private var store = KaraokeStore.shared
    let alTerminar: () -> Void

    private var paso: PasoKaraoke? {
        Karaoke.pasos.indices.contains(store.paso) ? Karaoke.pasos[store.paso] : nil
    }

    var body: some View {
        if let paso {
            TagPill(text: titulo(paso))
            LetraEnCurso(versos: versos(paso), player: player)
            BotonesDeMusica(player: player) { toca(paso) }
            BigButton(title: "⭐️ ¡Ya me la sé!", color: Palette.purple,
                      isEnabled: player.estado == .listo) { avanza() }
            tira
        } else {
            Card {
                Text("🎉").font(.system(size: 80))
                Text("¡Ya te la sabes toda!")
                    .font(.kid(28))
                    .foregroundStyle(Palette.coral)
                    .multilineTextAlignment(.center)
                BigButton(title: "🎤 Cantarla completa", color: Palette.green, action: alTerminar)
                BigButton(title: "Empezar otra vez", color: Palette.blue) { store.paso = 0 }
            }
        }
    }

    private func titulo(_ paso: PasoKaraoke) -> String {
        paso.esJuntos
            ? "¡Ahora juntos! Del 1 al \(paso.bloques.upperBound + 1)"
            : "Pedacito \(paso.bloques.lowerBound + 1) de \(Karaoke.bloquesDePractica)"
    }

    private func versos(_ paso: PasoKaraoke) -> Range<Int> {
        Karaoke.bloques[paso.bloques.lowerBound].versos.lowerBound
            ..< Karaoke.bloques[paso.bloques.upperBound].versos.upperBound
    }

    private func toca(_ paso: PasoKaraoke) {
        player.toca(Karaoke.tramo(de: paso.bloques, en: store.tramos), repite: true)
    }

    /// El siguiente empieza a sonar solo, para no cortar el ritmo.
    private func avanza() {
        store.paso = min(store.paso + 1, Karaoke.pasos.count)
        if let paso { toca(paso) } else { player.pausa() }
    }

    /// Un botón por paso, en el orden en que se aprende: 1 · 2 · 1 2 · 3 · 1 2 3…
    /// Los grupos también se tocan directo, sin tener que pasar por "¡Ya me la sé!".
    private var tira: some View {
        FlujoDePalabras(separacionH: 10, separacionV: 10) {
            ForEach(Karaoke.pasos.indices, id: \.self) { i in
                Button {
                    store.paso = i
                    toca(Karaoke.pasos[i])
                } label: {
                    BotonDePaso(paso: Karaoke.pasos[i], elegido: i == store.paso)
                }
                .buttonStyle(PressDownButtonStyle())
            }
        }
    }
}

/// El dibujo del verso si es un pedacito suelto; todos sus números si es un grupo.
private struct BotonDePaso: View {
    let paso: PasoKaraoke
    let elegido: Bool

    private var numeros: String {
        paso.bloques.map { "\($0 + 1)" }.joined(separator: " ")
    }

    private var emoji: String {
        if paso.esJuntos { return "🎶" }
        let primero = Karaoke.bloques[paso.bloques.lowerBound].versos.lowerBound
        return Karaoke.emojis[Karaoke.versos[primero].renglon]
    }

    var body: some View {
        VStack(spacing: 2) {
            Text(emoji).font(.system(size: 24))
            Text(numeros).font(.kid(15)).foregroundStyle(Palette.ink)
        }
        .padding(.horizontal, 12)
        .frame(minWidth: 54)
        .frame(height: 58)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(elegido ? Palette.yellow : Palette.card)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(paso.esJuntos
            ? "Juntos, del 1 al \(paso.bloques.upperBound + 1)"
            : "Pedacito \(numeros)")
        .accessibilityAddTraits(elegido ? .isSelected : [])
    }
}

// MARK: - La canción completa

private struct CancionCompleta: View {
    @ObservedObject var player: KaraokePlayer
    @ObservedObject private var store = KaraokeStore.shared
    @State private var empezada = false

    var body: some View {
        LetraEnCurso(versos: Karaoke.versos.indices, player: player)
        // Aquí pausar y seguir no regresa al principio: son tres minutos y medio.
        BotonesDeMusica(player: player) {
            if empezada { player.continua() } else { desdeElPrincipio() }
        }
        BigButton(title: "⏮️ Desde el principio", color: Palette.blue,
                  isEnabled: player.estado == .listo) { desdeElPrincipio() }
    }

    private func desdeElPrincipio() {
        empezada = true
        // Desde el segundo cero: la música de antes también avisa cuándo entrar.
        player.toca(Tramo(inicio: 0, fin: (store.tramos.last?.fin ?? 214) + 2), repite: false)
    }
}

// MARK: - Piezas compartidas

/// Emoji y letra del verso que suena, con el anterior y los que siguen en gris.
struct LetraEnCurso: View {
    let versos: Range<Int>
    @ObservedObject var player: KaraokePlayer
    @ObservedObject private var store = KaraokeStore.shared

    /// El último verso que ya empezó. Antes de que entre la voz, el primero.
    private var actual: Int {
        versos.last { store.tramos[$0].inicio <= player.segundo } ?? versos.lowerBound
    }

    private var visibles: Range<Int> {
        let desde = max(versos.lowerBound, min(actual - 1, versos.upperBound - 4))
        return desde..<min(versos.upperBound, desde + 4)
    }

    var body: some View {
        VStack(spacing: 12) {
            Text(Karaoke.emojis[Karaoke.versos[actual].renglon])
                .font(.system(size: 72))
            ForEach(visibles, id: \.self) { i in
                renglon(i)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Palette.card)
                .shadow(color: .black.opacity(0.12), radius: 12, y: 6)
        )
        .animation(.easeOut(duration: 0.2), value: actual)
    }

    private func renglon(_ i: Int) -> some View {
        let verso = Karaoke.versos[i].renglon
        let esActual = i == actual
        return Text("\(Karaoke.emojis[verso]) \(store.texto(verso))")
            .font(.kid(esActual ? 24 : 17, esActual ? .bold : .semibold))
            .foregroundStyle(esActual ? Palette.coral : Palette.gray)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Tocar o pausar, y la tortuga para oírla más despacio.
struct BotonesDeMusica: View {
    @ObservedObject var player: KaraokePlayer
    let alTocar: () -> Void

    private var titulo: String {
        if player.estado == .cargando { return "Cargando…" }
        return player.sonando ? "⏸️ Pausa" : "▶️ Cantar"
    }

    var body: some View {
        HStack(spacing: 12) {
            BigButton(title: titulo, color: Palette.green,
                      isEnabled: player.estado == .listo) {
                if player.sonando { player.pausa() } else { alTocar() }
            }
            Button { player.lento.toggle() } label: {
                Text("🐢")
                    .font(.system(size: 30))
                    .frame(width: 74, height: 62)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(player.lento ? Palette.yellow : Palette.card)
                            .shadow(color: .black.opacity(0.18), radius: 0, y: 5)
                    )
            }
            .buttonStyle(PressDownButtonStyle())
            .accessibilityLabel(player.lento ? "Más lento, activado" : "Más lento")
        }
    }
}

#Preview {
    NavigationStack { KaraokeView() }
}
