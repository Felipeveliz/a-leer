import Foundation

// MARK: - Lo que el karaoke recuerda
//
// En qué paso va el niño, los ajustes de tiempo del adulto y la letra ya
// descargada. Todo en UserDefaults; nada sale del dispositivo.

@MainActor
final class KaraokeStore: ObservableObject {

    static let shared = KaraokeStore()

    private enum Clave {
        static let paso = "aprende.karaoke.paso"
        static let ajustes = "aprende.karaoke.ajustes"
        static let letra = "aprende.karaoke.letra"
    }

    enum EstadoDeLetra { case pendiente, descargando, lista, fallo }

    /// Índice en `Karaoke.pasos`. Igual a `pasos.count` cuando ya los acabó todos.
    @Published var paso: Int {
        didSet { UserDefaults.standard.set(paso, forKey: Clave.paso) }
    }

    /// Segundos que el adulto movió cada bloque respecto al anterior.
    @Published private(set) var ajustes: [Double] {
        didSet {
            UserDefaults.standard.set(ajustes, forKey: Clave.ajustes)
            tramos = Karaoke.tramos(ajustes: ajustes)
        }
    }

    /// Cuándo suena cada verso, con los ajustes puestos.
    @Published private(set) var tramos: [Tramo]

    @Published private(set) var estadoDeLetra: EstadoDeLetra
    @Published private var letra: [String]

    private init() {
        let defaults = UserDefaults.standard
        paso = min(max(defaults.integer(forKey: Clave.paso), 0), Karaoke.pasos.count)

        // Fuera de DEBUG la pantalla de ajuste no existe: un ajuste viejo se quedaría
        // descuadrando la canción sin que nadie pudiera quitarlo.
        #if DEBUG
        let guardados = defaults.array(forKey: Clave.ajustes) as? [Double] ?? []
        #else
        let guardados: [Double] = []
        #endif
        let validos = guardados.count == Karaoke.bloques.count
            ? guardados : Array(repeating: 0, count: Karaoke.bloques.count)
        ajustes = validos
        tramos = Karaoke.tramos(ajustes: validos)

        let letraGuardada = defaults.stringArray(forKey: Clave.letra) ?? []
        let completa = letraGuardada.count == Karaoke.emojis.count
        letra = completa ? letraGuardada : []
        estadoDeLetra = completa ? .lista : .pendiente
    }

    // MARK: Ajustes

    /// Mueve un bloque y, con él, todos los que le siguen. No lo deja pasar por
    /// encima del bloque anterior.
    func mueve(_ bloque: Int, segundos: Double) {
        guard ajustes.indices.contains(bloque) else { return }
        let inicio = tramos[Karaoke.bloques[bloque].versos.lowerBound].inicio + segundos
        let tope = bloque == 0
            ? 0 : tramos[Karaoke.bloques[bloque].versos.lowerBound - 1].inicio + 0.5
        guard inicio >= tope else { return }
        ajustes[bloque] += segundos
    }

    func quitaAjustes() {
        ajustes = Array(repeating: 0, count: Karaoke.bloques.count)
    }

    var hayAjustes: Bool { ajustes.contains { abs($0) > 0.01 } }

    // MARK: Letra

    /// Cadena vacía si todavía no hay letra: la pantalla se sostiene con los emojis.
    func texto(_ renglon: Int) -> String {
        letra.indices.contains(renglon) ? letra[renglon] : ""
    }

    /// Solo la pide una vez; después vive en el dispositivo.
    func descargaLetra() async {
        guard estadoDeLetra == .pendiente || estadoDeLetra == .fallo else { return }
        estadoDeLetra = .descargando
        do {
            letra = try await KaraokeLetra.descarga()
            UserDefaults.standard.set(letra, forKey: Clave.letra)
            estadoDeLetra = .lista
        } catch {
            estadoDeLetra = .fallo
        }
    }
}

// MARK: - Descarga de la letra

/// Pide la letra a LRCLIB, un catálogo público. No manda nada del niño ni del
/// dispositivo. No va en el código porque tiene derechos y el repo es público.
enum KaraokeLetra {

    enum Fallo: Error { case respuestaRara }

    private static let id = 9293627

    static func descarga() async throws -> [String] {
        guard let url = URL(string: "https://lrclib.net/api/get/\(id)") else {
            throw Fallo.respuestaRara
        }
        let (data, _) = try await URLSession.shared.data(from: url)
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let texto = json["plainLyrics"] as? String,
              let renglones = renglones(de: texto)
        else { throw Fallo.respuestaRara }
        return renglones
    }

    /// Acomoda la letra en los renglones de `Karaoke`: tres de la entrada, el "Oh"
    /// —que la descarga no trae aparte— y los 16 de la primera vuelta.
    static func renglones(de texto: String) -> [String]? {
        let llenos = texto.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        let sinElOh = Karaoke.emojis.count - 1
        guard llenos.count >= sinElOh else { return nil }
        var renglones = Array(llenos.prefix(sinElOh))
        renglones.insert("Oh…", at: Karaoke.renglonDelOh)
        return renglones
    }
}
