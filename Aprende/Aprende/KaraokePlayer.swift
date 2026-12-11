import AVFoundation
import SwiftUI
import WebKit

// MARK: - El video de YouTube
//
// La música sale del reproductor incrustado oficial, visible en pantalla: es lo
// que piden las reglas de YouTube y evita copiar el audio. Se eligió sobre Spotify
// porque deja saltar a un segundo exacto y bajar la velocidad sin cuenta de pago.
//
// El bucle de los pedacitos corre en JavaScript y no en Swift: desde aquí, cada
// vuelta llegaría tarde y se oiría el principio del verso siguiente.

@MainActor
final class KaraokePlayer: ObservableObject {

    enum Estado { case cargando, listo, fallo }

    @Published private(set) var estado: Estado = .cargando
    @Published private(set) var sonando = false
    @Published private(set) var segundo: Double = 0
    @Published var lento = false {
        didSet { ejecuta("velocidad(\(lento ? 0.75 : 1))") }
    }

    /// La vista web es del reproductor y no de la vista de SwiftUI: así sobrevive a
    /// cualquier redibujo sin volver a cargar el video.
    let webView: WKWebView

    /// YouTube exige que la app se identifique con su bundle id como origen; sin
    /// esto el reproductor contesta con un error de configuración.
    private static let origen = "https://com.eduardovelross.aprende"

    init() {
        let configuracion = WKWebViewConfiguration()
        configuracion.allowsInlineMediaPlayback = true
        // El "play" llega desde un botón nuestro, que para la web no es un toque.
        configuracion.mediaTypesRequiringUserActionForPlayback = []
        // Sin cookies guardadas: la usa un niño.
        configuracion.websiteDataStore = .nonPersistent()
        webView = WKWebView(frame: .zero, configuration: configuracion)
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.isScrollEnabled = false
        configuracion.userContentController.add(Buzon(dueno: self), name: "karaoke")
        carga()
    }

    func carga() {
        estado = .cargando
        sonando = false
        webView.loadHTMLString(Self.pagina, baseURL: URL(string: Self.origen))
    }

    // MARK: Órdenes

    /// Suena un tramo desde su principio; con `repite`, una y otra vez.
    func toca(_ tramo: Tramo, repite: Bool) {
        activaSonido()
        ejecuta("toca(\(tramo.inicio), \(tramo.fin), \(repite))")
    }

    /// Sigue donde se quedó, sin cambiar de tramo.
    func continua() {
        activaSonido()
        ejecuta("continua()")
    }

    func pausa() { ejecuta("pausa()") }

    private func ejecuta(_ orden: String) {
        guard estado == .listo else { return }
        webView.evaluateJavaScript("\(orden); null")
    }

    /// Para que se oiga aunque el iPhone esté en silencio.
    private func activaSonido() {
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    // MARK: Avisos de la página

    fileprivate func recibe(_ aviso: [String: Any]) {
        switch aviso["tipo"] as? String {
        case "listo":
            estado = .listo
            if lento { ejecuta("velocidad(0.75)") }
        case "estado":
            sonando = aviso["sonando"] as? Bool ?? false
        case "tiempo":
            segundo = aviso["segundo"] as? Double ?? segundo
        case "error":
            estado = .fallo
            sonando = false
        default:
            break
        }
    }

    /// `WKUserContentController` retiene a quien escucha; con el reproductor puesto
    /// directamente, ni él ni el video se liberarían al salir de la pantalla.
    private final class Buzon: NSObject, WKScriptMessageHandler {
        private weak var dueno: KaraokePlayer?
        init(dueno: KaraokePlayer) { self.dueno = dueno }

        func userContentController(_ controller: WKUserContentController,
                                   didReceive message: WKScriptMessage) {
            guard let aviso = message.body as? [String: Any] else { return }
            dueno?.recibe(aviso)
        }
    }

    // MARK: La página

    private static let pagina = """
    <!DOCTYPE html><html><head>
    <meta name="viewport" content="width=device-width, initial-scale=1, user-scalable=no">
    <meta name="referrer" content="strict-origin-when-cross-origin">
    <style>html,body,#video{margin:0;width:100%;height:100%;background:#000;overflow:hidden}</style>
    </head><body><div id="video"></div>
    <script>
    var video = null, tramo = null, saltoHasta = 0;
    function avisa(m) { window.webkit.messageHandlers.karaoke.postMessage(m); }
    function salta(s) { saltoHasta = Date.now() + 600; video.seekTo(s, true); }
    function toca(a, b, repite) {
      tramo = { a: a, b: b, repite: repite };
      salta(a); video.playVideo();
    }
    function continua() { video.playVideo(); }
    function pausa() { video.pauseVideo(); }
    function velocidad(v) { video.setPlaybackRate(v); }
    function onYouTubeIframeAPIReady() {
      video = new YT.Player('video', {
        width: '100%', height: '100%', videoId: '\(Karaoke.videoId)',
        playerVars: { playsinline: 1, rel: 0, fs: 0, origin: '\(origen)' },
        events: {
          onReady: function () { avisa({ tipo: 'listo' }); },
          onStateChange: function (e) {
            if (e.data === YT.PlayerState.BUFFERING) { return; }
            avisa({ tipo: 'estado', sonando: e.data === YT.PlayerState.PLAYING });
          },
          onError: function () { avisa({ tipo: 'error' }); }
        }
      });
    }
    setInterval(function () {
      if (!video || !video.getPlayerState || video.getPlayerState() !== 1) { return; }
      var t = video.getCurrentTime();
      // Justo después de saltar, YouTube todavía contesta con el segundo viejo.
      if (Date.now() < saltoHasta) { return; }
      avisa({ tipo: 'tiempo', segundo: t });
      // Al repetir se corta un poco antes: entre que se pide el salto y deja de
      // sonar pasa un instante, y ahí se colaba la primera palabra del siguiente.
      if (tramo && t >= tramo.b - (tramo.repite ? 0.15 : 0)) {
        if (tramo.repite) { salta(tramo.a); } else { tramo = null; video.pauseVideo(); }
      }
    }, 80);
    </script>
    <script src="https://www.youtube.com/iframe_api" onerror="avisa({tipo:'error'})"></script>
    </body></html>
    """
}

// MARK: - El video en pantalla

struct VideoDeKaraoke: View {
    @ObservedObject var player: KaraokePlayer

    var body: some View {
        VistaWeb(webView: player.webView)
            // YouTube pide al menos 200 puntos de alto.
            .frame(maxWidth: 480)
            .frame(height: 210)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                // El video se queda siempre debajo: quitarlo lo recargaría.
                if player.estado == .fallo {
                    VStack(spacing: 12) {
                        Text("No se pudo abrir el video.\nRevisa el internet.")
                            .font(.kid(17, .semibold))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                        Button("Intentar otra vez") { player.carga() }
                            .font(.kid(18))
                            .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Palette.ink)
                    )
                }
            }
    }

    private struct VistaWeb: UIViewRepresentable {
        let webView: WKWebView
        func makeUIView(context: Context) -> WKWebView { webView }
        func updateUIView(_ uiView: WKWebView, context: Context) {}
    }
}
