import SwiftUI

// MARK: - Ajustar el karaoke
//
// Los tiempos de fábrica son aproximados. Aquí el adulto oye cada pedacito en
// bucle y lo adelanta o atrasa; lo que sigue se recorre con él.

struct AjusteKaraokeView: View {
    @StateObject private var player = KaraokePlayer()
    @ObservedObject private var store = KaraokeStore.shared
    @State private var elegido: Int?

    private static let salto = 0.25

    var body: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 12) {
                VideoDeKaraoke(player: player)
                HintText(text: "Toca un pedacito para oírlo. Si empieza cortado, muévelo: los que siguen se recorren con él.")
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(Karaoke.bloques) { bloque in
                            fila(bloque)
                        }
                        if store.hayAjustes {
                            Button("Volver a los tiempos originales", role: .destructive) {
                                player.pausa()
                                store.quitaAjustes()
                            }
                            .font(.kid(16, .semibold))
                            .padding(.top, 12)
                        }
                    }
                    .padding(.bottom, 30)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .frame(maxWidth: 700)
        }
        .navigationTitle("Ajustar el karaoke")
        .navigationBarTitleDisplayMode(.inline)
        .task { await store.descargaLetra() }
        .onDisappear { player.pausa() }
    }

    private func fila(_ bloque: BloqueKaraoke) -> some View {
        let esElegido = elegido == bloque.id
        let primero = Karaoke.versos[bloque.versos.lowerBound].renglon
        return VStack(alignment: .leading, spacing: 10) {
            if bloque.id == 0 || Karaoke.bloques[bloque.id - 1].seccion != bloque.seccion {
                Text(bloque.seccion)
                    .font(.kid(17))
                    .foregroundStyle(Palette.purple)
            }
            Button { toca(bloque.id) } label: {
                HStack(spacing: 10) {
                    Image(systemName: esElegido && player.sonando ? "speaker.wave.2.fill" : "play.fill")
                        .foregroundStyle(Palette.blue)
                        .frame(width: 26)
                    Text("\(Karaoke.emojis[primero]) \(store.texto(primero))")
                        .font(.kid(16, .semibold))
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(reloj(store.tramos[bloque.versos.lowerBound].inicio))
                        .font(.kid(14, .semibold).monospacedDigit())
                        .foregroundStyle(Palette.gray)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(player.estado != .listo)

            if esElegido {
                HStack(spacing: 10) {
                    BigButton(title: "⏪ Antes", color: Palette.teal) { mueve(bloque.id, -Self.salto) }
                    BigButton(title: "Después ⏩", color: Palette.orange) { mueve(bloque.id, Self.salto) }
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(esElegido ? Palette.yellow.opacity(0.35) : Palette.card)
        )
    }

    private func toca(_ bloque: Int) {
        if elegido == bloque, player.sonando {
            player.pausa()
            return
        }
        elegido = bloque
        player.toca(Karaoke.tramo(de: bloque...bloque, en: store.tramos), repite: true)
    }

    /// Lo vuelve a tocar enseguida: solo se sabe si quedó bien oyéndolo.
    private func mueve(_ bloque: Int, _ segundos: Double) {
        store.mueve(bloque, segundos: segundos)
        player.toca(Karaoke.tramo(de: bloque...bloque, en: store.tramos), repite: true)
    }

    private func reloj(_ segundos: Double) -> String {
        let minutos = Int(segundos) / 60
        return String(format: "%d:%05.2f", minutos, segundos - Double(minutos * 60))
    }
}

#Preview {
    NavigationStack { AjusteKaraokeView() }
}
