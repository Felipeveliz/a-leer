import SwiftUI

// MARK: - Términos y condiciones
//
// Lo primero que se ve. Qué se guarda va escrito AQUÍ y no solo en el enlace: una
// autorización que nadie leyó no autoriza nada. El número escrito con letra es el
// mismo candado de "Métricas de aprendizaje", para que no acepte el niño.

struct TerminosView: View {
    @State private var reto = RetoDeAdulto.aleatorio()
    @State private var texto = ""
    @State private var fallo = false
    @FocusState private var tecleando: Bool

    private static let terminos = URL(string: "https://felipeveliz.github.io/a-leer/terminos.html")
    private static let privacidad = URL(string: "https://felipeveliz.github.io/a-leer/privacidad.html")

    var body: some View {
        ScreenScaffold {
            ScreenHeader(emoji: "👋", title: "Antes de empezar",
                         subtitle: "Esta parte es para mamá, papá o tutor",
                         color: Palette.purple)

            Card {
                Text("Para saber cómo aprenden los niños y mejorar la app, guardamos el nombre del niño, su avance en letras, números y sumas, y cuánto tiempo usa la app. Estos datos que recopilamos tienen un uso exclusivo en métricas que nos ayudan a mejorar la aplicación Aprende.")
                    .font(.kid(18, .semibold))
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 10) {
                    if let url = Self.terminos { Link("Términos y condiciones", destination: url) }
                    if let url = Self.privacidad { Link("Aviso de privacidad", destination: url) }
                }
                .font(.kid(16))
                .foregroundStyle(Palette.blue)
            }

            Card {
                VStack(spacing: 6) {
                    HintText(text: "Para aceptar, escribe con números:")
                    Text(reto.palabras)
                        .font(.kid(28))
                        .foregroundStyle(Palette.purple)
                        .multilineTextAlignment(.center)
                }

                TextField("", text: $texto)
                    .font(.kid(34))
                    .multilineTextAlignment(.center)
                    .keyboardType(.numberPad)
                    .focused($tecleando)
                    .frame(maxWidth: 160)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Palette.bg)
                    )
                    .accessibilityLabel("Número con dígitos")
                    .onChange(of: texto) { _, nuevo in
                        if !nuevo.isEmpty { fallo = false }
                    }

                if fallo {
                    Text("Ese no es. Inténtalo otra vez.")
                        .font(.kid(15, .semibold))
                        .foregroundStyle(Palette.coral)
                }

                BigButton(title: "Soy su mamá, papá o tutor y acepto", color: Palette.green,
                          isEnabled: !texto.isEmpty) { acepta() }
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func acepta() {
        if reto.acierta(texto) {
            tecleando = false
            withAnimation(.easeOut(duration: 0.25)) { TerminosStore.shared.acepta() }
        } else {
            texto = ""
            fallo = true
            reto = RetoDeAdulto.aleatorio(distintoDe: reto)
        }
    }
}

#Preview {
    TerminosView()
}
