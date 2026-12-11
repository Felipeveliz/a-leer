import Foundation

// MARK: - Cuánto tiempo se usa la app
//
// Segundos con la app en pantalla, por día. La 1.1 decidió a propósito no medir
// tiempo; Felipe lo pidió el 10 de diciembre. Es un dato para el adulto: al niño no
// se le enseña ni se le premia por estar más rato.

@MainActor
final class TiempoDeUso: ObservableObject {

    static let shared = TiempoDeUso()

    private static let clave = "aprende.tiempo.dias"

    /// Día "yyyy-MM-dd" → segundos.
    @Published private(set) var dias: [String: Int]

    private var desde: Date?

    private init() {
        dias = UserDefaults.standard.dictionary(forKey: Self.clave) as? [String: Int] ?? [:]
    }

    /// La app está en pantalla. Se puede llamar de más: solo cuenta la primera.
    func empieza() {
        if desde == nil { desde = Date() }
    }

    /// La app dejó de estar en pantalla.
    func pausa() {
        guard let inicio = desde else { return }
        desde = nil
        // Con tope porque es reloj de pared: si cambian la hora a mitad de la
        // sesión, saldrían días enteros (o tiempo negativo).
        let segundos = min(max(Int(Date().timeIntervalSince(inicio)), 0), 6 * 3600)
        guard segundos > 0 else { return }
        let dia = PracticeLog.clave(de: inicio)
        dias[dia] = min((dias[dia] ?? 0) + segundos, 86_400)
        UserDefaults.standard.set(dias, forKey: Self.clave)
    }

    /// Guarda lo que va de la sesión sin cortarla, para enseñar el dato al momento.
    func actualiza() {
        guard desde != nil else { return }
        pausa()
        empieza()
    }

    var total: Int { dias.values.reduce(0, +) }

    var hoy: Int { dias[PracticeLog.claveDeHoy()] ?? 0 }

    /// Los últimos siete días, contando hoy.
    var semana: Int {
        (0..<7).reduce(0) { suma, atras in
            guard let fecha = Calendar.current.date(byAdding: .day, value: -atras, to: Date())
            else { return suma }
            return suma + (dias[PracticeLog.clave(de: fecha)] ?? 0)
        }
    }

    /// "45 s", "12 min" o "1 h 5 min".
    static func texto(_ segundos: Int) -> String {
        if segundos < 60 { return "\(segundos) s" }
        let minutos = segundos / 60
        return minutos < 60 ? "\(minutos) min" : "\(minutos / 60) h \(minutos % 60) min"
    }
}
