import SwiftUI

// MARK: - Términos y condiciones
//
// Lo primero que se ve, y corto a propósito: un texto, un número y un botón. Qué se
// guarda va escrito AQUÍ; los textos largos están enlazados en "Acerca de". El número escrito con letra es el
// mismo candado de "Métricas de aprendizaje", para que no acepte el niño.

struct TerminosView: View {
    @State private var reto = RetoDeAdulto.aleatorio()
    @State private var texto = ""
    @State private var fallo = false
    @FocusState private var tecleando: Bool

    var body: some View {
        ScreenScaffold {
            ScreenHeader(emoji: "👋", title: "Antes de empezar",
                         subtitle: "Esta parte es para mamá, papá o tutor",
                         color: Palette.purple)

            Card {
                TextoJustificado(texto: "Para saber cómo aprenden los niños y mejorar la app, guardamos el nombre del niño, su avance en letras, números y sumas, y cuánto tiempo usa la app. Estos datos que recopilamos tienen un uso exclusivo en métricas que nos ayudan a mejorar la aplicación Aprende.")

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

                BigButton(title: "Acepto", color: Palette.green,
                          isEnabled: !texto.isEmpty) { acepta() }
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

/// Un párrafo justificado. Va con `UILabel` porque `Text` de SwiftUI solo alinea a la
/// izquierda, al centro o a la derecha.
private struct TextoJustificado: UIViewRepresentable {
    let texto: String

    func makeUIView(context: Context) -> UILabel {
        let etiqueta = UILabel()
        etiqueta.numberOfLines = 0
        etiqueta.textAlignment = .justified
        etiqueta.textColor = UIColor(Palette.ink)
        // La misma letra que `.kid(18, .semibold)`.
        let base = UIFont.systemFont(ofSize: 18, weight: .semibold)
        etiqueta.font = base.fontDescriptor.withDesign(.rounded)
            .map { UIFont(descriptor: $0, size: 18) } ?? base
        return etiqueta
    }

    func updateUIView(_ etiqueta: UILabel, context: Context) {
        etiqueta.text = texto
    }

    /// Todo el ancho disponible y el alto que pida el texto: sin esto, `UILabel`
    /// reclama un solo renglón larguísimo.
    func sizeThatFits(_ propuesta: ProposedViewSize, uiView: UILabel,
                      context: Context) -> CGSize? {
        guard let ancho = propuesta.width, ancho > 0, ancho.isFinite else { return nil }
        let alto = uiView.sizeThatFits(CGSize(width: ancho, height: .greatestFiniteMagnitude)).height
        return CGSize(width: ancho, height: ceil(alto))
    }
}

#Preview {
    TerminosView()
}
