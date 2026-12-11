import Foundation

// MARK: - El karaoke: qué se canta y cuándo
//
// Una sola canción, la que la maestra de Eliab pone en clase: "I'm the Happiest
// Christmas Tree" en la versión de DENIS (3:35). Importa que sea ESA grabación:
// casi todas las demás duran unos 2 minutos y las entradas no coinciden.
//
// Aquí NO va la letra. Tiene derechos de autor y este repo es público, así que se
// descarga al dispositivo (`KaraokeStore`); lo que vive en código son los tiempos.
//
// Los tiempos son un BORRADOR: los sacó una IA oyendo el video y salieron
// sospechosamente parejos. Por eso existe la pantalla de ajuste.

/// Un tramo de la canción, en segundos del video.
struct Tramo: Equatable {
    let inicio: Double
    let fin: Double
}

/// Un verso cantado: qué renglón de la letra es y cuándo suena (sin ajustar).
struct VersoKaraoke {
    /// Índice en `Karaoke.emojis` y en la letra descargada. Los versos repetidos
    /// comparten renglón.
    let renglon: Int
    let tramo: Tramo
    let bloque: Int
}

/// Un pedacito: los versos que se practican y se ajustan juntos.
struct BloqueKaraoke: Identifiable {
    let id: Int
    let versos: Range<Int>
    let seccion: String
}

/// Lo que se repite en cada paso de la práctica.
struct PasoKaraoke {
    let bloques: ClosedRange<Int>
    var esJuntos: Bool { bloques.count > 1 }
}

enum Karaoke {

    static let titulo = "The Happiest Christmas Tree"
    static let videoId = "HG9ASxY5734"

    /// Un emoji por renglón: los cuatro de la entrada y los 16 de la vuelta.
    /// Eliab no lee inglés; el dibujo es lo que le recuerda qué verso sigue.
    static let emojis = [
        "👋", "😄", "🎅", "😮",
        "🎄", "😂", "🚶", "🏠",
        "🎄", "😂", "🤩", "🍀",
        "🔔", "💡", "👨‍👩‍👦", "😉",
        "🎄", "🎁", "🤣", "🎅"
    ]

    /// Renglón que no es letra sino un grito sostenido; no viene en la descarga.
    static let renglonDelOh = 3

    // MARK: Contenido

    private struct Seccion {
        let nombre: String
        let renglones: [Int]
        let inicios: [Double]
        let fin: Double
        /// Cuántos versos lleva cada pedacito, en orden.
        let grupos: [Int]
    }

    /// Cuánto antes de lo que dice la tabla entra la voz, de la primera vuelta en
    /// adelante. La tabla marca el golpe fuerte, pero los versos arrancan con una
    /// palabra ANTES del golpe ("I'm", "Someone", "I got"): sin esto, el "I'm" del
    /// pedacito 2 se oía al final del 1 y faltaba en el suyo, y lo mismo el "someone"
    /// del 3 (Felipe, en el iPhone).
    private static let anticipo = 0.65

    /// Margen al arrancar un pedacito. Oír una pizca del anterior no estorba; que falte
    /// la primera palabra, sí.
    private static let margenDeEntrada = 0.15

    private static let entrada = Array(0...3)
    private static let vuelta = Array(4...19)
    private static let dePares = Array(repeating: 2, count: 8)

    private static let secciones: [Seccion] = [
        Seccion(nombre: "Entrada", renglones: entrada,
                inicios: [28.5, 30.9, 33.5, 36.4], fin: 39.2, grupos: [4]),
        Seccion(nombre: "Primera vuelta", renglones: vuelta,
                inicios: [39.3, 41.6, 43.9, 46.2, 48.6, 51.1, 53.5, 55.8,
                          58.2, 60.7, 63.2, 65.6, 68.1, 70.5, 73.0, 75.4],
                fin: 77.7, grupos: dePares),
        Seccion(nombre: "Entrada otra vez", renglones: entrada,
                inicios: [77.8, 80.2, 82.7, 85.2], fin: 88.0, grupos: [4]),
        Seccion(nombre: "Segunda vuelta", renglones: vuelta,
                inicios: [88.1, 90.5, 92.9, 95.3, 97.7, 100.1, 102.5, 104.9,
                          107.3, 109.8, 112.2, 114.7, 117.1, 119.6, 122.0, 124.5],
                fin: 126.8, grupos: dePares),
        Seccion(nombre: "Entrada otra vez", renglones: entrada,
                inicios: [126.9, 129.3, 131.7, 134.1], fin: 136.5, grupos: [4]),
        // Entre medias hay 20 segundos de pura música.
        Seccion(nombre: "Después de la música", renglones: [renglonDelOh],
                inicios: [156.5], fin: 158.8, grupos: [1]),
        Seccion(nombre: "Tercera vuelta", renglones: vuelta,
                inicios: [158.9, 161.3, 163.7, 166.1, 168.5, 170.9, 173.3, 175.7,
                          178.1, 180.6, 183.0, 185.5, 187.9, 190.4, 192.8, 195.3],
                fin: 197.8, grupos: dePares),
        Seccion(nombre: "Final", renglones: [16, 17, 18, 19, 1],
                inicios: [197.9, 200.3, 202.8, 205.3, 207.8], fin: 210.6, grupos: [2, 2, 1])
    ]

    static let (versos, bloques): ([VersoKaraoke], [BloqueKaraoke]) = construye()

    private static func construye() -> ([VersoKaraoke], [BloqueKaraoke]) {
        var versos: [VersoKaraoke] = []
        var bloques: [BloqueKaraoke] = []
        for (numero, seccion) in secciones.enumerated() {
            // Un dedazo en estas tablas descuadra la canción en silencio.
            guard seccion.renglones.count == seccion.inicios.count,
                  seccion.grupos.reduce(0, +) == seccion.renglones.count else {
                assertionFailure("Sección mal armada: \(seccion.nombre)")
                continue
            }
            let antes = numero == 0 ? 0 : anticipo
            var siguiente = 0
            for cuantos in seccion.grupos {
                let primero = versos.count
                for i in siguiente..<(siguiente + cuantos) {
                    let fin = i + 1 < seccion.inicios.count ? seccion.inicios[i + 1] : seccion.fin
                    versos.append(VersoKaraoke(renglon: seccion.renglones[i],
                                               tramo: Tramo(inicio: seccion.inicios[i] - antes,
                                                            fin: fin - antes),
                                               bloque: bloques.count))
                }
                bloques.append(BloqueKaraoke(id: bloques.count,
                                             versos: primero..<versos.count,
                                             seccion: seccion.nombre))
                siguiente += cuantos
            }
        }
        return (versos, bloques)
    }

    // MARK: La práctica

    /// Se practica con la entrada y la primera vuelta: lo demás es repetición.
    static let bloquesDePractica = 9

    /// Solo el pedacito nuevo y luego todo junto desde el principio: 1 · 2 · 1-2 ·
    /// 3 · 1-3… Aprendérselos sueltos no enseña a pasar de uno al siguiente.
    static let pasos: [PasoKaraoke] = (0..<bloquesDePractica).flatMap { k -> [PasoKaraoke] in
        let solo = PasoKaraoke(bloques: k...k)
        return k == 0 ? [solo] : [solo, PasoKaraoke(bloques: 0...k)]
    }

    // MARK: Tiempos ajustados

    /// Los tramos de cada verso con los ajustes del adulto. El ajuste de un bloque
    /// recorre también todos los que le siguen, para no tener que corregirlos uno a uno.
    static func tramos(ajustes: [Double]) -> [Tramo] {
        var acumulado = 0.0
        let desfases = bloques.map { bloque -> Double in
            acumulado += bloque.id < ajustes.count ? ajustes[bloque.id] : 0
            return acumulado
        }
        return versos.indices.map { i in
            let verso = versos[i]
            let inicio = verso.tramo.inicio + desfases[verso.bloque]
            var fin = verso.tramo.fin + desfases[verso.bloque]
            // Si el siguiente va pegado, este llega justo hasta él: así, al mover
            // uno, el anterior no se queda cortado ni se le encima.
            if i + 1 < versos.count {
                let siguiente = versos[i + 1]
                if siguiente.tramo.inicio - verso.tramo.fin < 0.5 {
                    fin = siguiente.tramo.inicio + desfases[siguiente.bloque]
                }
            }
            return Tramo(inicio: inicio, fin: max(fin, inicio + 0.5))
        }
    }

    /// De dónde a dónde suena un grupo de pedacitos seguidos.
    static func tramo(de rango: ClosedRange<Int>, en tramos: [Tramo]) -> Tramo {
        let primero = bloques[rango.lowerBound].versos.lowerBound
        let ultimo = bloques[rango.upperBound].versos.upperBound - 1
        return Tramo(inicio: max(0, tramos[primero].inicio - margenDeEntrada),
                     fin: tramos[ultimo].fin)
    }
}
