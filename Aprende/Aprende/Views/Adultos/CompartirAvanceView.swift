import SwiftUI

// MARK: - Compartir el avance
//
// Dice exactamente qué se manda ANTES del interruptor: es el nombre de un niño, y
// encenderlo tiene que ser una decisión informada.

struct CompartirAvanceView: View {
    @ObservedObject private var avance = AvanceRemoto.shared

    var body: some View {
        ScreenScaffold {
            ScreenHeader(emoji: "📡", title: "Compartir el avance",
                         subtitle: "Para saber cómo aprenden los niños y mejorar la app",
                         color: Palette.purple)

            Card {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Si lo enciendes, se envía a quien hizo la app:")
                        .font(.kid(18))
                        .foregroundStyle(Palette.ink)
                    punto("El nombre que escribiste: \(PerfilStore.shared.nombre)")
                    punto("Cómo va con cada letra, número y suma")
                    punto("Sus estrellas y en qué parte del karaoke va")
                    punto("Qué días usa la app y cuánto tiempo")
                    Text("No se envían fotos, voz, ubicación ni lo que dibuja. Nadie más puede verlo desde la app.")
                        .font(.kid(15, .semibold))
                        .foregroundStyle(Palette.gray)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Toggle(isOn: Binding(get: { avance.activado },
                                     set: { avance.cambia(a: $0) })) {
                    Text("Compartir")
                        .font(.kid(20))
                        .foregroundStyle(Palette.ink)
                }
                .tint(Palette.green)
                .disabled(!avance.disponible)

                HintText(text: estado)
            }
        }
        .navigationTitle("Compartir el avance")
    }

    private func punto(_ texto: String) -> some View {
        Label {
            Text(texto).fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.green)
        }
        .font(.kid(16, .semibold))
        .foregroundStyle(Palette.ink)
    }

    private var estado: String {
        if !avance.disponible { return "Esta copia de la app no puede compartir." }
        if !avance.activado { return "Apagado. Todo se queda en este dispositivo." }
        if avance.enviando { return "Enviando…" }
        if avance.fallo { return "No se pudo enviar. Se intenta otra vez al salir de la app." }
        guard let ultimo = avance.ultimoEnvio else { return "Se envía al salir de la app." }
        return "Último envío: " + ultimo.formatted(
            .dateTime.day().month().hour().minute().locale(Locale(identifier: "es_MX")))
    }
}

#Preview {
    NavigationStack { CompartirAvanceView() }
}
