import Foundation

// MARK: - Términos aceptados
//
// Sin aceptar no se entra a la app ni se manda nada (decisión de Felipe, 10 de
// diciembre). Les sale a todos al llegar a la 1.3, también a quien ya la tenía: a
// ellos se les había prometido que nada salía del dispositivo.

final class TerminosStore: ObservableObject {

    static let shared = TerminosStore()

    /// Subirla vuelve a pedir la aceptación a todos. Se sube cuando cambia QUÉ se
    /// guarda o para qué, no por corregir una redacción.
    static let versionVigente = 1

    private static let claveVersion = "aprende.terminos.version"
    private static let claveFecha = "aprende.terminos.fecha"

    @Published private(set) var versionAceptada: Int
    private(set) var fecha: Date?

    private init() {
        versionAceptada = UserDefaults.standard.integer(forKey: Self.claveVersion)
        fecha = UserDefaults.standard.object(forKey: Self.claveFecha) as? Date
    }

    var aceptados: Bool { versionAceptada >= Self.versionVigente && fecha != nil }

    func acepta() {
        let ahora = Date()
        fecha = ahora
        UserDefaults.standard.set(ahora, forKey: Self.claveFecha)
        UserDefaults.standard.set(Self.versionVigente, forKey: Self.claveVersion)
        versionAceptada = Self.versionVigente
    }
}
