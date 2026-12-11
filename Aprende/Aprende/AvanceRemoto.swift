import UIKit

// MARK: - Compartir el avance (Firebase)
//
// Manda a Firestore el avance del niño para analizar cómo aprenden. Va SIEMPRE, desde
// la instalación y sin interruptor (decisión de Felipe, 10 de diciembre), pero NUNCA
// antes de que un adulto acepte los términos (`TerminosStore`).
//
// Va por la API REST y no por el SDK de Firebase: son dos escrituras, y así la app
// sigue sin dependencias externas. La seguridad está en `firebase/firestore.rules`:
// desde la app se puede escribir, pero nunca leer.
//
//   ninos/{id}             cómo va hoy: nombre, letras, sumas, estrellas, tiempo
//   ninos/{id}/dias/{día}  qué hizo ese día y cómo iban sus letras al terminarlo

@MainActor
final class AvanceRemoto {

    static let shared = AvanceRemoto()

    private enum Clave {
        static let id = "aprende.avance.id"
        static let ultimoDia = "aprende.avance.ultimoDia"
    }

    private var enviando = false
    private let defaults = UserDefaults.standard
    /// Nil en un clon sin `GoogleService-Info.plist`: la app funciona y no manda nada.
    private let configuracion = Configuracion()
    private var tareaDeFondo = UIBackgroundTaskIdentifier.invalid

    private init() {}

    /// Dos niños pueden llamarse igual: lo que distingue a cada uno es este código al
    /// azar. Se crea en el primer envío y no dice nada del dispositivo.
    /// Se enseña en "Acerca de": es lo que un papá tiene que dar para pedir que se
    /// borre lo de su hijo, porque el nombre puede repetirse.
    var id: String {
        if let guardado = defaults.string(forKey: Clave.id) { return guardado }
        let letras = Array("abcdefghijklmnopqrstuvwxyz0123456789")
        let nuevo = String((0..<24).compactMap { _ in letras.randomElement() })
        defaults.set(nuevo, forKey: Clave.id)
        return nuevo
    }

    // MARK: Envío

    /// Al salir de la app. Se piden unos segundos extra a iOS para alcanzar a terminar.
    func enviaAlSalir() {
        guard configuracion != nil, tareaDeFondo == .invalid else { return }
        tareaDeFondo = UIApplication.shared.beginBackgroundTask { [weak self] in
            self?.terminaTareaDeFondo()
        }
        Task {
            await envia()
            terminaTareaDeFondo()
        }
    }

    private func terminaTareaDeFondo() {
        guard tareaDeFondo != .invalid else { return }
        UIApplication.shared.endBackgroundTask(tareaDeFondo)
        tareaDeFondo = .invalid
    }

    /// Manda el estado completo, no diferencias: si un envío se pierde, el siguiente
    /// lo repone solo y no hace falta cola.
    func envia() async {
        let nombre = PerfilStore.shared.nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let aceptadoEn = TerminosStore.shared.fecha, TerminosStore.shared.aceptados,
              !enviando, !nombre.isEmpty, let configuracion else { return }
        enviando = true
        defer { enviando = false }

        TiempoDeUso.shared.actualiza()
        let hoy = PracticeLog.claveDeHoy()
        do {
            var pedido = URLRequest(url: configuracion.url, timeoutInterval: 20)
            pedido.httpMethod = "POST"
            pedido.setValue("application/json", forHTTPHeaderField: "Content-Type")
            pedido.httpBody = try JSONSerialization.data(
                withJSONObject: ["writes": escrituras(nombre: nombre, hoy: hoy,
                                                       aceptadoEn: aceptadoEn, en: configuracion)])
            let (_, respuesta) = try await URLSession.shared.data(for: pedido)
            guard (respuesta as? HTTPURLResponse)?.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            defaults.set(hoy, forKey: Clave.ultimoDia)
        } catch {
            // Nada que hacer: el siguiente envío lleva todo, incluido esto.
        }
    }

    // MARK: Qué se manda

    private func escrituras(nombre: String, hoy: String, aceptadoEn: Date,
                            en configuracion: Configuracion) -> [[String: Any]] {
        let log = PracticeLog.shared
        let tiempo = TiempoDeUso.shared
        let letras = Valor.mapa(log.glifos.mapValues { stat in
            .mapa(["intentos": .entero(stat.intentos),
                   "aciertos": .entero(stat.aciertos),
                   "precision": .decimal(stat.precisionPromedio),
                   "fallos": .mapa(stat.fallos.mapValues { .entero($0) })])
        })
        let sumas = Valor.mapa(log.sumas.mapValues { stat in
            .mapa(["intentos": .entero(stat.intentos),
                   "aciertos": .entero(stat.aciertos),
                   "conAbaco": .entero(stat.conApoyo)])
        })

        let ruta = "\(configuracion.documentos)/ninos/\(id)"
        var escrituras = [escritura(ruta, [
            "nombre": .texto(String(nombre.prefix(80))),
            "version": .texto("\(UpdateChecker.versionInstalada) (\(UpdateChecker.buildInstalada))"),
            "terminos": .entero(TerminosStore.shared.versionAceptada),
            "aceptadoEn": .fecha(aceptadoEn),
            "segundos": .entero(tiempo.total),
            "estrellas": .entero(ProgressStore.shared.totalStars),
            "karaoke": .entero(KaraokeStore.shared.paso),
            "letras": letras,
            "sumas": sumas
        ])]

        // Desde el último día enviado, incluido: pudo seguir practicando después.
        let desde = defaults.string(forKey: Clave.ultimoDia) ?? ""
        let pendientes = Set(log.dias.keys).union(tiempo.dias.keys).filter { $0 >= desde }
        for dia in pendientes.sorted().suffix(400) {
            let stat = log.dias[dia] ?? DayStat()
            var campos: [String: Valor] = [
                "segundos": .entero(tiempo.dias[dia] ?? 0),
                "trazos": .entero(stat.trazos),
                "trazosBien": .entero(stat.trazosOK),
                "precision": .decimal(stat.precisionPromedio),
                "sumas": .entero(stat.sumas),
                "sumasBien": .entero(stat.sumasOK)
            ]
            // La foto de las letras solo se sabe de hoy. Es lo que deja ver, día
            // contra día, cuándo empezó a salirle cada una.
            if dia == hoy { campos["letras"] = letras }
            escrituras.append(escritura("\(ruta)/dias/\(dia)", campos))
        }
        return escrituras
    }

    /// Con `updateMask` para que reenviar un día pasado no le borre su foto de letras.
    private func escritura(_ ruta: String, _ campos: [String: Valor]) -> [String: Any] {
        ["update": ["name": ruta, "fields": campos.mapValues(\.json)],
         "updateMask": ["fieldPaths": Array(campos.keys)],
         "updateTransforms": [["fieldPath": "actualizadoEn",
                               "setToServerValue": "REQUEST_TIME"]]]
    }
}

// MARK: - Piezas de Firestore

/// Un valor en el formato de la API REST: {"stringValue": "x"}.
private enum Valor {
    case texto(String)
    case entero(Int)
    case decimal(Double)
    case fecha(Date)
    case mapa([String: Valor])

    var json: [String: Any] {
        switch self {
        case .texto(let t):   return ["stringValue": t]
        // Los enteros de 64 bits van como texto: así los pide la API.
        case .entero(let n):  return ["integerValue": String(n)]
        case .decimal(let d): return ["doubleValue": d]
        case .fecha(let f):   return ["timestampValue": f.ISO8601Format()]
        case .mapa(let m):    return ["mapValue": ["fields": m.mapValues(\.json)]]
        }
    }
}

/// Lo que hace falta de `GoogleService-Info.plist`, que está fuera de git.
private struct Configuracion {
    let url: URL
    let documentos: String

    init?() {
        guard let ruta = Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist"),
              let datos = try? Data(contentsOf: ruta),
              let plist = try? PropertyListSerialization.propertyList(from: datos, format: nil),
              let valores = plist as? [String: Any],
              let proyecto = valores["PROJECT_ID"] as? String,
              let llave = valores["API_KEY"] as? String
        else { return nil }

        documentos = "projects/\(proyecto)/databases/(default)/documents"
        var partes = URLComponents(string: "https://firestore.googleapis.com/v1/\(documentos):commit")
        partes?.queryItems = [URLQueryItem(name: "key", value: llave)]
        guard let url = partes?.url else { return nil }
        self.url = url
    }
}
