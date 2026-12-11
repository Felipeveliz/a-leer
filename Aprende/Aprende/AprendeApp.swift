import SwiftUI

@main
struct AprendeApp: App {
    @ObservedObject private var candado = UpdateGate.shared
    @ObservedObject private var terminos = TerminosStore.shared
    @Environment(\.scenePhase) private var fase

    var body: some Scene {
        WindowGroup {
            raiz
                // Candado de versión: tapa la app entera mientras haya una
                // versión más nueva publicada. Va aquí arriba y no dentro de
                // una pantalla para que no se pueda esquivar navegando.
                .overlay {
                    if case .bloqueada(let version, let enlace) = candado.estado {
                        ActualizaView(version: version, enlace: enlace)
                    }
                }
                .task {
                    TiempoDeUso.shared.empieza()
                    await candado.comprueba()
                }
                // Se vuelve a mirar al volver del fondo: así el candado se
                // cierra en cuanto sale una versión, sin reabrir la app.
                .onChange(of: fase) { _, nueva in
                    guard nueva == .active else {
                        TiempoDeUso.shared.pausa()
                        if nueva == .background { AvanceRemoto.shared.enviaAlSalir() }
                        return
                    }
                    TiempoDeUso.shared.empieza()
                    Task { await candado.comprueba() }
                }
                .tint(Palette.blue)
                // La paleta es fija y clara (tarjetas blancas, tinta oscura).
                // Sin esto, en modo oscuro la barra de navegación y los
                // controles del sistema se van a negro y rompen el conjunto.
                .preferredColorScheme(.light)
        }
    }

    /// Normalmente el inicio. En DEBUG, un argumento de lanzamiento puede abrir
    /// una pantalla de dentro para poder mirarla en el simulador (ver
    /// `QAShortcut`). La rama se decide una vez y no cambia en toda la vida del
    /// proceso, así que ninguna vista con estado pierde su identidad.
    @ViewBuilder
    private var raiz: some View {
        #if DEBUG
        if let atajo = QAShortcut.pedida {
            atajo.vista
        } else {
            inicio
        }
        #else
        inicio
        #endif
    }

    /// Sin aceptar los términos no hay nada más: ni el inicio ni la captura del nombre.
    @ViewBuilder
    private var inicio: some View {
        if terminos.aceptados { HomeView() } else { TerminosView() }
    }
}
