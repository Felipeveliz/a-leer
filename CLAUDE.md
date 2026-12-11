# CLAUDE.md — Aprende

Este archivo es la fuente de verdad del proyecto, para Claude Code y para Codex.
**No crear ni mantener `AGENTS.md`.** Es **estado actual, no historial**: lo que queda
obsoleto se borra, no se acumula. El changelog es git.

**Aprende** es una app nativa de iPhone/iPad para que Eliab (5 años) practique lectura,
sumas y escritura a mano con el dedo o con Apple Pencil. Interfaz en español mexicano.

- **Bundle ID**: `com.eduardovelross.aprende`
- **Deployment target**: iOS 17.0 · `TARGETED_DEVICE_FAMILY = 1,2` (iPhone y iPad)
- **Equipo de firma**: `AZDP5Q3YFJ`, firma automática
- **Stack**: SwiftUI + PencilKit + UserDefaults. Sin dependencias externas.
- **Versión web**: `index.html` en la raíz (GitHub Pages). Es el origen de los contenidos
  de la app nativa, pero **ya no hay paridad obligatoria**: la nativa avanzó con el módulo
  Escribe, que la web no tiene.

## 1. Cómo trabajar en este proyecto

### Interacción
- Español en toda la comunicación.
- Si hay duda sobre una decisión técnica o de producto, **preguntar antes de asumir**.
  No inventar features.
- No preguntar lo que se puede deducir del código.
- **Un punto a la vez: una sola pregunta por mensaje**, y nunca rellenar una respuesta
  faltante con un supuesto. (Regla que Felipe usa en sus otros proyectos; aquí faltaba.)
- Cuando Felipe diga **"eso después"**, el tema entra a la sección 8 y no se vuelve a
  proponer por iniciativa propia. Cuando pregunte **"qué falta"**, se contesta con esa
  lista, completa y sin inventarle prioridades.
- No crear documentos, artefactos ni archivos adicionales sin que Felipe lo pida.
- **Si el bloqueo es que se cayó su sesión** (App Store Connect, el portal de
  desarrollador), la respuesta es una línea: *"inicia sesión y yo sigo"*. Sin hipótesis
  de lo que puede haber pasado ni listas de causas probables: el análisis va después de
  ver el dato. Esto no aplica cuando él tiene que **decidir** algo; ahí sí hace falta
  el contexto.
- Los errores de compilación se arreglan antes de seguir. No acumular warnings.
- Si lo que se observa en el código contradice este archivo o el git log, **frenar y
  reconciliar** antes de afirmar nada: uno de los dos está desactualizado.
- No generalizar el estado de un conjunto de archivos a partir de una muestra:
  verificar con `grep` o un script sobre todos.

### Deploy: se libera lo antes posible
Regla de Felipe (18 de noviembre de 2026, después del primer envío de Aprende):
**un deploy tiene que quedar reflejado para los usuarios cuanto antes.** Mandar a
revisión y esperar a aprobarla para liberarla a mano no es terminar el deploy.

- Al preparar la versión, dejar **"Automatically release this version"** en App Store
  Version Release. Nunca "Manually release" salvo que Felipe lo pida.
- Si una versión quedó en manual y Apple la aprueba (**Pending Developer Release**),
  liberarla de inmediato, sin preguntar.
- "Haz deploy" significa dejar la app **publicada**, no "enviada".
- **Mientras dura un deploy no se intercala nada**: ni copy, ni documentación, ni
  refactors, ni limpiezas, ni "ya que estoy aquí". Lo que aparezca en el camino se anota
  y se hace después. Tampoco se para entre pasos a preguntar "¿qué sigue?": se encadena
  build, archivo, subida, ficha, capturas y envío, y se verifica el estado final en la
  consola. Lo único que detiene un deploy es algo que solo puede hacer Felipe —aceptar un
  contrato, teclear una contraseña, grabar un video—, y eso se le dice en una línea.
  (Regla de Delivery Network, del día que un deploy tardó horas por desviarse.)

### Cómo se trabaja
- **Reproducir antes de corregir.** Un bug se ve fallar primero. Si no se puede
  reproducir, no se sabe si el arreglo arregló algo.
- **Evidencia real, no "debería funcionar".** Un build verde no prueba que el trazo
  funcione: `TraceEngine` y la identidad de las vistas de SwiftUI solo fallan en
  ejecución. Antes de decir que algo quedó, haberlo visto en el simulador.
- **Diff quirúrgico.** Tocar lo que el cambio pide y nada más. Los refactors de paso
  esconden el arreglo y rompen cosas que nadie estaba mirando.
- **Toda corrección deja lección.** Si la causa no era obvia, la convención va a la
  sección 6 y el estado a la sección 8, en el mismo commit. Un bug que vuelve es un bug
  que no se documentó.
- **Un flujo que se repite tres veces merece su skill** en `.claude/skills/`.
- **Nada de sesiones monolíticas.** Si una tarea se está alargando y ya hay un bloque
  funcional con build verde, se commitea ahí; no se acumulan horas de trabajo sin punto
  de retorno.

### Guardarraíles: permisos y hooks

Las reglas de este archivo que se pueden hacer cumplir **mecánicamente** no dependen de
que el agente se acuerde de ellas. Todo vive en `.claude/` y se versiona con el repo, así
que viaja a cualquier sesión y a cualquier agente (idea traída de Delivery Network).

**Ningún guardarrail interrumpe a Felipe** (regla suya del 23 de noviembre: "que siga sin
parar y que no me pida permisos"). Los permisos van en bypass, así que nada de esto
pregunta: lo que está mal se **niega** y el agente se las arregla sin molestarlo, y lo que
de verdad hay que decidir se pregunta en el chat, no en un diálogo de permiso. Por eso en
este repo **no hay lista `ask`**.

- **`.claude/settings.json`** declara permisos y engancha los hooks. En `allow` están los
  comandos de verificación que se repiten mucho y no cambian nada (`xcodebuild`, los
  `simctl` del flujo de QA, `git status/diff/log`, `df`, `du`), que sirven cuando el
  bypass está apagado. En `deny` va la **lectura** del archivo de credenciales de Drive:
  el agente no necesita su contenido nunca, y un secreto que no entra al contexto no se
  puede filtrar en un commit, un log ni un pegado. `deny` se respeta **incluso en
  bypass**; es el único sitio donde poner algo que no debe pasar jamás.
- **`.claude/hooks/guard-bash.py`** (PreToolUse sobre Bash) **niega** los dos caminos por
  los que el archivo de credenciales puede entrar al repo: un commit que lo lleve en el
  stage y un `add` forzado. **Este repo es público** y ese refresh token lo comparten
  Aprende, Toss y Karol: un commit así no se arregla borrando el archivo después, queda en
  el historial y hay que revocar el token, lo que tumba el feedback de las tres apps.
  Está en Python y no en bash por un falso positivo real del mismo día: buscando los
  textos sueltos dentro del comando completo, bloqueó un `add` inocente porque la ruta
  del scratchpad contenía "-felipeveliz" y el mensaje del commit nombraba el archivo. Un
  guardarrail que bloquea lo bueno se acaba apagando, así que ahora parte los argumentos
  de verdad y solo mira las rutas de ese comando (y, para el commit, el stage de verdad,
  no el texto).
- **`.claude/hooks/recordatorio-web.sh`** (PostToolUse sobre Write y Edit) avisa, al tocar
  cualquier archivo de red, compras o datos guardados, de revisar `privacidad.html` y
  `soporte.html`. Es la regla de la sección 8 que más fácil se olvida y la lee el revisor
  de Apple: la 1.0 llegó a revisión diciendo que la app no se conecta a internet.
- **`.claude/hooks/session-start.sh`** avisa si quedan menos de 10 GB de disco. Un archive
  de Release ocupa varios GB entre el `.xcarchive` y el `.ipa`.
- **`.claude/hooks/prueba-hooks.sh`** prueba los tres anteriores, en las dos direcciones:
  que **nieguen** lo que tienen que negar y que **no estorben** en lo normal (compilar,
  forzar un artefacto de build, un commit que solo nombra el archivo). Correrla después de
  tocar cualquier hook: `bash .claude/hooks/prueba-hooks.sh`.

**Por qué existe esa prueba** (lección del harness de TallerMaster): ahí cuatro hooks no
dispararon nunca porque leían el comando de una **variable de entorno**, cuando Claude
Code entrega la llamada como **JSON por la entrada estándar**. Un guardarrail que no
dispara es peor que no tenerlo, porque se da por hecho que está protegiendo. Todo hook
nuevo lee stdin y entra con su caso en la prueba, en las dos direcciones.

Lo que **a propósito no** se trajo de los otros proyectos ni del harness de TallerMaster:
el hook de paridad iOS/Android (aquí hay una sola app), `git commit` y `git push` en `ask`
(en este repo la regla es la contraria: commit y push automáticos al terminar cada tarea),
los hooks de producción de Firebase (aquí solo hay reglas de Firestore), el bloqueo de `--no-verify`
(este repo no tiene hooks de git), el formateador en PostToolUse (no hay linter, sección
2) y la memoria en archivos aparte —learnings con identificadores y bitácoras diarias—,
que choca de frente con la regla de que toda la memoria del proyecto vive en este archivo.

### Skills del proyecto
Antes de una tarea, revisar si hay un skill que la cubra:
- `ios-deploy` — archive, subida, ficha, cuestionarios y envío a revisión.
- `capturas-app-store` — capturas en los tamaños que Apple acepta.
- `qa-aprende` — recorrido de QA con las dos personas de prueba y las regresiones
  conocidas del módulo Escribe.

### Commits
- **Al terminar cada tarea, commit y push automáticamente, sin preguntar.** (Esta regla
  es propia de este repo; en Delivery Network y Karol es al revés.)
- Un bloque funcional por commit, con **build verde**.
- Mensajes de commit en **inglés, imperativo** ("Fix free canvas identity", no "Fixed...").
- Ningún secreto en commits.

### Idiomas
- **Código** (tipos, funciones, variables, archivos): inglés.
- **Nombres de dominio ya establecidos en español** (`Palabra`, `Silaba`, `Suma`,
  `palabrasEscribe`, `fase`, `actual`): se respetan, no se traducen. El codebase es
  mixto a propósito y es demasiado tarde para cambiarlo sin ruido.
- **Comentarios**: español, y explican el **por qué**, no el qué.
- **Copy de la UI**: español mexicano, tuteando al niño.

## 2. Build & run

No hay linter. Todo pasa por Xcode o `xcodebuild`.

```bash
open Aprende/Aprende.xcodeproj
```

```bash
cd Aprende && xcodebuild -project Aprende.xcodeproj -scheme Aprende -destination 'generic/platform=iOS Simulator' -configuration Debug build CODE_SIGNING_ALLOWED=NO
```

### Tests
El target `AprendeTests` cubre la lógica pura: `TraceEngine`, la tabla de `AppData`, los
invariantes de `GlyphLibrary`, la normalización del nombre de `PerfilStore`, los
acumulados de `PracticeLog` con sus niveles de dominio y la comparación de versiones de
`UpdateChecker`. No cubre vistas; eso va por el skill `qa-aprende`.

```bash
cd Aprende && xcodebuild test -project Aprende.xcodeproj -scheme Aprende -destination 'platform=iOS Simulator,name=iPhone 17'
```

Los tests tienen que pasar antes de cada commit que toque `TraceEngine.swift`,
`Glyphs.swift` o `Models.swift`.

Para archivar y subir a TestFlight / App Store:

```bash
cd Aprende && xcodebuild -project Aprende.xcodeproj -scheme Aprende -configuration Release -destination 'generic/platform=iOS' -archivePath build/Aprende.xcarchive -allowProvisioningUpdates archive
```

```bash
cd Aprende && xcodebuild -exportArchive -archivePath build/Aprende.xcarchive -exportOptionsPlist Config/ExportOptions.plist -exportPath build/export -allowProvisioningUpdates
```

```bash
cd Aprende && xcrun altool --upload-app -f build/export/Aprende.ipa -t ios --apiKey 8A52V34NP7 --apiIssuer b45b7034-6055-4ad6-a6a7-efe178190a1b
```

**Ningún paso de la liberación depende de una sesión iniciada a mano** (regla del
`ESTANDAR.md`, §4, adoptada aquí el 24 de noviembre). Antes la subida iba con
`destination = upload`, que usa la sesión de App Store Connect de Xcode; esa sesión
vence sola y el error que da, `exportArchive Failed to Use Accounts`, ni siquiera dice
que sea de sesión. Ahora `Config/ExportOptions.plist` dice `destination = export`: el
`.ipa` se genera **sin cuenta** y se sube con la llave de API, que no caduca.

- Llave **de equipo**, rol App Manager, la misma de las demás apps de la cuenta:
  `ASC_KEY_ID=8A52V34NP7`, `ASC_ISSUER_ID=b45b7034-6055-4ad6-a6a7-efe178190a1b`.
- El `.p8` vive en `~/.appstoreconnect/private_keys/` con permisos 600, que es donde
  `altool` lo busca solo. `.gitignore` veta `*.p8`, `*.p12` y `*.mobileprovision`.
- **No hay copia fuera de esta Mac** y Apple solo deja descargarlo una vez. Si se
  pierde, no se pierde nada del proyecto: se borra en App Store Connect y se crea otra.
- `scripts/asc.py` es el cliente de la API (`estado`, `leer`, `escribir`, `novedades`):
  firma el token con OpenSSL, porque esta Mac no tiene PyJWT ni `cryptography`, y nunca
  imprime la llave ni el token. Con él se crea la versión, se le engancha el build, se
  escribe la ficha y se envía a revisión sin abrir el navegador.

Hay que subir `CURRENT_PROJECT_VERSION` en cada subida: App Store Connect rechaza un
build repetido. **Aparece cuatro veces en el `pbxproj`, no dos**, igual que
`MARKETING_VERSION`. El proyecto declara `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption =
NO`, así que los builds nuevos ya no se quedan en "Missing Compliance".

`scripts/make_icon.swift` genera el icono de 1024 y `scripts/render_glyphs.swift` ayuda
a revisar los trazos de la biblioteca de glifos.

### Un clon nuevo no compila sin las credenciales de Drive

`DriveCredentials.swift` está en `.gitignore` (este repo es público). En una copia
nueva hay que crearlo a partir de la plantilla, o el feedback no compila:

```bash
cp Aprende/Aprende/DriveCredentials.sample.swift Aprende/Aprende/DriveCredentials.swift
# quitar el `#if false` y poner los valores reales (los mismos de Toss)
```

Lo mismo con Firebase, aunque sin ese archivo la app sí compila (solo no comparte el
avance). `GoogleService-Info.plist` está fuera de git, como en Delivery Network:

```bash
npx firebase-tools apps:sdkconfig IOS -P aprende-avance -o Aprende/Aprende/GoogleService-Info.plist
```

### Firebase: ver el avance y publicar reglas

```bash
python3 scripts/avance.py          # todos; con un nombre, ese niño día por día
cd firebase && npx firebase-tools deploy --only firestore
```

**Las reglas recién publicadas tardan un par de minutos en repartirse**: mientras tanto
unas peticiones contestan 403 y otras 200. Esperar antes de buscarles un error.

### Cómo MIRAR una pantalla sin poder dar toques

Esta Mac no tiene herramienta de toques para el simulador, así que para ver una
pantalla de dentro se arranca directamente (solo DEBUG, ver `QAShortcut`):

```bash
xcrun simctl launch booted com.eduardovelross.aprende -pantalla avance
xcrun simctl io booted screenshot /tmp/avance.png
```

Las pantallas aceptadas: `adultos` (la puerta), `menu` (ya dentro), `avance`,
`acerca`, `cafe`, `idea`, `escribe` y `actualiza` (el candado de versión, que de otra
forma no se puede provocar: lo publicado siempre va por detrás de lo que se prueba).

Dos cosas que cuestan una tarde si no se saben:

- **`xcrun simctl spawn booted defaults write` NO llega a la app.** Escribe en las
  preferencias del simulador, no en el contenedor sandbox de la app, y la pantalla
  sigue enseñando lo de antes. Para sembrar datos de prueba hay que hacerlo desde un
  test (lo hospeda la propia app) y lanzar la app después.
- **`ImageRenderer` no sirve para ver estas pantallas.** Un `NavigationStack` sale como
  el icono de "prohibido" y el contenido de un `ScrollView` sale vacío; todas las
  pantallas van dentro de `ScreenScaffold`, que es un `ScrollView`.

Para ver un bloque que queda abajo del scroll: sembrar **menos** datos (el contenido de
arriba encoge y sube el de abajo) o capturar en el iPad, que es más alto.

### Si el simulador se cuelga
Esta Mac no tiene `Simulator.app`, pero el simulador funciona sin él. Si `simctl launch`
no termina o la app se queda con el icono atenuado, el servicio de CoreSimulator está en
mal estado. Reiniciarlo (no borra datos de las apps) y volver a arrancar el dispositivo:

```bash
xcrun simctl shutdown all; killall -9 com.apple.CoreSimulator.CoreSimulatorService
```

El primer arranque después tarda; la pantalla blanca de los primeros segundos al lanzar
la app es normal.

### Añadir archivos al proyecto
El target usa un **grupo sincronizado con el sistema de archivos**
(`PBXFileSystemSynchronizedRootGroup` sobre `Aprende/Aprende`), así que las fases
`Sources` y `Resources` del `pbxproj` están vacías a propósito: **basta con dejar el
archivo dentro de `Aprende/Aprende/` y Xcode lo compila**. No hay que tocar el
`project.pbxproj` para añadir código ni recursos.

## 3. Arquitectura

No hay ViewModels ni capa de servicios: es una app de vistas con estado local
(`@State`) más un único store compartido.

- **`AppData` (`Models.swift`)** — todo el contenido es estático y está en código:
  sílabas, palabras, oración, sumas, orden de dificultad de Escribe. No hay backend,
  ni archivos de datos, ni red.
- **`Hoja`** — el contenido viene de las hojas que Eliab trae de la escuela. Cada
  sílaba, palabra y oración lleva un `Set<Hoja>`, **no una sola hoja**:
  "pelota" y "rata" vienen en la 2 y en la 3, y si fuera una sola, al marcar solo la
  hoja 3 faltarían palabras que sí están en su hoja. La hoja 1 se perdió.
- **`HojaStore`** — singleton con las hojas marcadas, guardado en `UserDefaults`
  (`aprende.hojas`). Nunca queda vacío: la última casilla marcada no se puede
  desmarcar, porque una pantalla sin nada que practicar no le dice nada a un niño.
- **`ProgressStore`** — singleton `ObservableObject` que guarda las estrellas ganadas
  en `UserDefaults` bajo la clave `aprende.progreso`, con logros `"palabra:<texto>"` y
  `"digito:<d>"`. Es lo único que persiste.
- **`PerfilStore`** — singleton `ObservableObject` con lo que la app no puede adivinar y
  un adulto captura una vez: el **nombre** del niño (`aprende.nombre`) y su **mano**
  dominante (`aprende.mano`, diestro/zurdo). Antes la app era de un solo niño y esto
  estaba fijo en código; con un salón entero cada niño trae el suyo. Se pregunta en el
  primer arranque (`CapturaNombreView` sobre `HomeView` mientras `!configurado`) y se
  corrige desde "Escribir mi nombre". La mano decide de qué lado va el modelo en Escribe.
- **`PracticeLog`** — lo que alimenta las estadísticas del adulto. Guarda
  **acumulados**, no un evento por intento (un registro crudo hay que podarlo, y lo
  primero que se poda es el historial que muestra el avance): una fila por glifo
  (intentos, aciertos, precisión y por qué falló), una por día y una por suma, en
  `UserDefaults` (`aprende.practica.*`). Se escribe desde `LetterTraceView` y
  `MatematicasView`. Solo sale del dispositivo por `AvanceRemoto`.
- **`TiempoDeUso`** — segundos con la app en pantalla por día (`aprende.tiempo.dias`). Lo
  arranca y lo para `AprendeApp` según `scenePhase`.
- **`TerminosStore` + `TerminosView`** — la puerta de entrada: `AprendeApp` no enseña nada
  más hasta que un adulto acepta. `versionVigente` se sube cuando cambia **qué** se guarda o
  para qué, y vuelve a pedirlo a todos.
- **`AvanceRemoto`** — manda el avance a Firestore, proyecto **`aprende-avance`**, propio
  de esta app. **Siempre y sin interruptor, pero nunca antes de aceptar los términos**
  (sección 5); las reglas rechazan un documento sin `terminos` y `aceptadoEn`.
  Escribe `ninos/{id}` (cómo va hoy) y `ninos/{id}/dias/{yyyy-MM-dd}` (qué hizo ese día y la
  foto de sus letras) cada vez que la app pasa al fondo. Siempre manda el
  estado completo, así que un envío perdido lo repone el siguiente y no hay cola. El `id`
  son 24 caracteres al azar: el nombre se repite entre niños. Va por la **API REST, sin el
  SDK**, para seguir sin dependencias. La seguridad vive en `firebase/firestore.rules`:
  desde la app se escribe, **nunca se lee, lista ni borra**.
- **`Estadisticas`** — las derivaciones que ve la zona de adultos: nivel de dominio por
  letra, las que más cuestan con su diagnóstico, precisión por semana, constancia y
  sumas. Toda la lógica vive aquí, no en el `body` de la vista.
- **`StoreManager`** — StoreKit 2 para las propinas. Los precios **nunca** se escriben
  en código: se piden a StoreKit (`displayPrice`), que trae la moneda de cada país.
- **`FeedbackService` + `DriveFeedbackClient`** — "Envíame una idea": un JSON anónimo
  por envío subido a Google Drive, con cola local que reintenta sin red. Copiado de
  Toss. `DriveCredentials.swift` tiene las credenciales reales y **está en
  `.gitignore`** (este repo es público); lo versionado es `DriveCredentials.sample.swift`,
  envuelto en `#if false` para que no colisione al compilar.
  El token de Drive viaja dentro del binario, así que quien descargue la app puede
  sacarlo: el scope `drive.file` acota el daño a los archivos que creó ese cliente, y es
  el mismo trato que ya se aceptó en Toss. Si algún día estorba, el camino es un
  endpoint propio en vez de credenciales embebidas.

  **Pendiente: sacar el token del binario** (2026-11-25). El arreglo que se publicó
  hoy vuelve a meter el mismo refresh token dentro de la app, así que quien baje el
  .ipa puede extraerlo y una revocación tumba otra vez a las tres apps, cada una con
  su propia versión en la tienda para recuperarse. Ya existe el servicio que lo
  resuelve: **`~/Developer/drive-relay`**, proyecto de Firebase `fv-drive-relay`, con
  App Attest como autenticación (nada de llaves en el cliente) y el token en Secret
  Manager. Está escrito, con typecheck limpio y 5 pruebas de firma en verde;
  **bloqueado en que Felipe active el plan Blaze** de ese proyecto. Cuando se
  despliegue, esta app cambia su cliente de Drive por el relay y se publica otra
  versión — y **no se puede enviar esa versión mientras la de hoy siga en revisión**.
  El token viejo se rota al final, cuando las tres apps ya usen el relay. **Es el mismo cliente OAuth de Toss
  y Karol**: revocar el token en Google deja sin feedback a las tres apps.
  Dos invariantes que vienen de Toss y no se tocan: **un JSON por envío**, nunca un
  `feedback.json` compartido —si el token embebido se filtrara, un usuario podría leer
  los envíos de otro—, y **ningún identificador estable** en el JSON (ni id de
  dispositivo, ni nombre, ni cuenta). Eso es lo que sostiene el "Data Not Collected" de
  la ficha por la excepción de formularios de feedback de Apple.
- **`Karaoke` + `KaraokeStore` + `KaraokePlayer`** — el módulo Karaoke. `Karaoke` tiene los
  tiempos de cada verso y los agrupa en bloques (los "pedacitos"); `KaraokeStore` guarda
  el paso en que va el niño, los ajustes de tiempo del adulto y la letra ya descargada
  (`aprende.karaoke.*`); `KaraokePlayer` es dueño del `WKWebView` con el reproductor
  incrustado de YouTube. El bucle de un pedacito corre **en JavaScript**, no en Swift:
  desde Swift llegaría tarde y se oiría el principio del verso siguiente.
- **`UpdateChecker`** — la única llamada de red que se hace **sola** al abrir la app:
  pregunta al iTunes Lookup qué versión está publicada. No manda nada del niño ni del dispositivo.
- **`UpdateGate` + `ActualizaView`** — el candado de versión: si Apple contesta que hay
  una versión más nueva publicada, tapa la app entera hasta que el adulto actualiza.
  Vive en `AprendeApp` (no dentro de una pantalla) para que no se pueda esquivar
  navegando, y se revisa al arrancar y al volver del fondo, como mucho cada 30 minutos.
  **Solo bloquea con un sí de Apple**: sin red, con error o con una respuesta rara, la
  app sigue funcionando.
- **`QAShortcut` (solo DEBUG)** — abre una pantalla de dentro al arrancar
  (`-pantalla avance`), porque `simctl` no sabe dar toques. No existe en Release.
- **`GlyphLibrary` (`Glyphs.swift`)** — los trazos de cada letra y dígito en una caja
  unitaria con Y hacia abajo (ascendentes 0.08, x-height 0.38, línea base 0.88,
  descendentes 1.00). El **orden de los puntos codifica la dirección correcta** de
  escritura: por eso el motor puede castigar trazar al revés. Cubre el **abecedario
  completo** —minúsculas, mayúsculas, acentos (á é í ó ú, Á É Í Ó Ú, ü) y ñ/Ñ— para que
  "Escribir mi nombre" funcione con cualquier nombre. `scripts/render_glyphs.swift`
  los vuelca a un HTML con SVGs (con punto de inicio y dirección) para revisarlos sin
  simulador.
- **`TraceEngine`** — valida el trazo del niño contra el del glifo: inicio, final, forma
  (distancia media punto a punto tras re-muestrear a 48 puntos) y longitud. Las
  tolerancias son **generosas a propósito**; es pedagogía, no caligrafía.
  `joinStrokes` une varios trazos del glifo en un camino continuo **metiendo el
  recorrido de vuelta** entre uno y otro: al escribir la "m" sin despegar el lápiz se
  vuelve a subir por el palito, y ese tramo está en el trazo del niño aunque no esté en
  la definición del glifo.
- **`TraceCanvasView`** — `UIViewRepresentable` sobre `PKCanvasView`. Captura la tinta y
  entrega los puntos de cada trazo. Soporta borrar (`clearTrigger`) y deshacer el último
  trazo (`undoTrigger`), ambos por contador que se incrementa.
- **`DrawingGuard`** — singleton que marca "hay un trazo en curso". `ScreenScaffold`
  lo observa y desactiva su `ScrollView` mientras dura, para que un trazo vertical no
  se convierta en scroll.
- **`LetterTraceView`** — junta glifo + guías + demo animada + lienzo + validación.
  Es el componente central del módulo Escribe.
- **`GlyphText`** — dibuja una palabra con los trazos de `GlyphLibrary` en vez de con
  la fuente. En Escribe el modelo, las letras ya logradas y la lista usan esto, no
  `Text`: la fuente del sistema escribe la "a" de dos pisos y lo que el niño aprende a
  trazar es la de bola y palito. Enseñarle una forma y pedirle la otra lo confunde.
- **`Theme.swift`** — paleta, tipografía redondeada y los componentes compartidos
  (`Card`, `MenuCard`, `BigButton`, `UndoButton`, `TagPill`, `HintText`, `ScreenHeader`,
  `StarBadge`, `ScreenScaffold`).

## 4. Estructura del proyecto

```
.
├── CLAUDE.md
├── .claude/settings.json      Permisos y hooks del agente (ver sección 1)
├── .claude/hooks/             guard-bash · recordatorio-web · session-start · prueba-hooks
├── .claude/skills/            ios-deploy · capturas-app-store · qa-aprende
├── index.html                  Versión web (GitHub Pages), origen de los contenidos
├── scripts/
│   ├── avance.py               Cómo van los niños, leído de Firestore
│   ├── asc.py                  Cliente de la API de App Store Connect
│   ├── make_icon.swift         Genera el AppIcon de 1024
│   └── render_glyphs.swift     Revisión visual de los trazos
├── firebase/                   Reglas y configuración de Firestore (aprende-avance)
├── privacidad.html             Política de privacidad (la pide App Store Connect)
├── terminos.html               Términos que se aceptan al entrar
├── soporte.html                Página de soporte (la pide App Store Connect)
├── AppStoreMetadata/
│   ├── es-MX.md                Copy de la ficha, respuestas de los cuestionarios
│   └── screenshots/            Capturas 1320x2868 (iPhone) y 2064x2752 (iPad)
└── Aprende/
    ├── Aprende.xcodeproj/      pbxproj mínimo; el código entra por grupo sincronizado
    ├── Config/ExportOptions.plist  Subida a App Store Connect
    ├── Config/GoogleService-Info.sample.plist  Plantilla; el real está fuera de git
    ├── Config/Aprende.storekit     Productos de prueba (propinas) para el simulador
    ├── AprendeTests/           Tests de TraceEngine, AppData, GlyphLibrary y PerfilStore
    └── Aprende/
        ├── AprendeApp.swift    @main; fuerza esquema claro
        ├── Models.swift        AppData: todo el contenido estático
        ├── Glyphs.swift        GlyphLibrary: trazos de letras, dígitos y calentamiento
        ├── TraceEngine.swift   Validación de trazos
        ├── TraceCanvasView.swift  PKCanvasView + DrawingGuard
        ├── LetterTraceView.swift  Glifo guiado: guías, demo, validación
        ├── ProgressStore.swift    Estrellas en UserDefaults
        ├── HojaStore.swift         Hojas marcadas, en UserDefaults
        ├── PerfilStore.swift       Nombre y mano del niño, en UserDefaults
        ├── PracticeLog.swift       Acumulados de práctica (intentos, días, sumas)
        ├── Estadisticas.swift      Derivaciones para la pantalla de avance
        ├── StoreManager.swift      Propinas con StoreKit 2
        ├── UpdateChecker.swift     ¿Hay versión nueva? (única llamada de red)
        ├── UpdateGate.swift        Candado: bloquea la app si hay versión nueva
        ├── FeedbackService.swift   Envíos anónimos, con cola local
        ├── DriveFeedbackClient.swift  Subida a Google Drive
        ├── DriveCredentials.sample.swift  Plantilla; la real está fuera de git
        ├── TerminosStore.swift     Qué versión de los términos se aceptó y cuándo
        ├── TiempoDeUso.swift       Segundos en pantalla por día
        ├── AvanceRemoto.swift      Envío del avance a Firestore (siempre)
        ├── Karaoke.swift           Versos, tiempos y pasos de la canción
        ├── KaraokeStore.swift      Paso, ajustes y letra descargada
        ├── KaraokePlayer.swift     Reproductor de YouTube (WKWebView)
        ├── QAShortcut.swift        Atajo de QA (solo DEBUG)
        ├── GlyphText.swift         Palabra dibujada con los trazos del glifo
        ├── PrivacyInfo.xcprivacy  Manifiesto de privacidad (UserDefaults, CA92.1)
        ├── Theme.swift            Paleta y componentes compartidos
        ├── Assets.xcassets/       AppIcon (1024) y AccentColor
        └── Views/
            ├── HomeView.swift          Raíz de navegación (4 módulos) + primer arranque
            ├── TerminosView.swift      Aceptación de un adulto; sin ella no se entra
            ├── CapturaNombreView.swift Captura de nombre y mano (teclado de un adulto)
            ├── EspanolMenuView.swift
            ├── SilabasView.swift       Sílaba aleatoria
            ├── PalabrasView.swift      Palabra aleatoria + separar sílabas
            ├── OracionView.swift       10 oraciones: sílabas / palabras / completa
            ├── MatematicasView.swift   Sumas con 5 opciones
            ├── Karaoke/
            │   └── KaraokeView.swift       Por pedacitos y canción completa
            ├── ActualizaView.swift     Pantalla del candado de versión
            ├── Adultos/
            │   ├── AdultosView.swift       Puerta de adulto + menú
            │   ├── EstadisticasView.swift  Cómo va el niño
            │   ├── AjusteKaraokeView.swift Corregir tiempos del karaoke (solo DEBUG, oculto)
            │   ├── AcercaDeView.swift      Versión y buscar actualizaciones
            │   ├── CafeView.swift          Propinas
            │   └── IdeaView.swift          Envíame una idea
            └── Escribe/
                ├── EscribeMenuView.swift
                ├── MiNombreView.swift            Partes del nombre + nombre completo
                ├── PalabrasEscribeListView.swift
                ├── PalabraEscribeFlowView.swift  3 fases + FreeWritePad
                ├── NumerosEscribeView.swift      Lista + flujo de 2 pasos por dígito
                └── WarmUpView.swift              4 trazos de calentamiento
```

## 5. Decisiones de producto (son decisiones, no bugs)

No "arreglar" nada de esto sin consultarlo con Felipe:

- **Solo español, sin catálogo de strings.** La app es para un niño mexicano; el copy va
  escrito en el código. Si algún día se publica en más mercados, ahí se decide el contrato
  de i18n (Toss tiene uno de 87 locales que sirve de modelo).
- **Esquema claro siempre.** La paleta es fija y cálida; `AprendeApp` fuerza
  `.preferredColorScheme(.light)` para que la barra de navegación y los controles del
  sistema no se vayan a negro contra tarjetas blancas.
- **El modelo va arriba, del lado que NO tapa la mano del niño.** Diestro: a la
  izquierda; zurdo: a la derecha. La mano se elige en el primer arranque y se guarda en
  `PerfilStore`. Antes estaba fijo a la izquierda porque la app era de un solo niño
  diestro (Eliab); al bajarla un salón entero dejó de poder asumirse, igual que el
  nombre.
- **En "¡Tú solo!" el modelo empieza oculto**, con un botón "👀 Ver otra vez" que lo
  enseña 3 segundos. La idea es recordar, no copiar.
- **Al pulsar "¡Listo!" el trazo del niño NO se borra.** Se queda en el lienzo junto al
  modelo para que pueda compararlos. Es el punto pedagógico de la fase.
- **En Escribe las letras se dibujan, no se escriben con la fuente.** El modelo tiene
  que enseñar exactamente la forma que se le pide al niño. Fuera de Escribe (Español,
  Matemáticas) se usa la fuente normal: ahí se lee, no se copia.
- **Un movimiento del niño puede valer por varios trazos del glifo.** La "m" está
  definida en tres trazos, pero se escribe de un tirón; `LetterTraceView` prueba el
  trazo suelto y luego va uniendo los siguientes. Exigir que levante el lápiz entre
  parte y parte es exigir algo que nadie hace al escribir. El punto de la "i" es la
  excepción: va aparte y no se une a nada.
- **Feedback amable, nunca tache rojo.** Un fallo da "¡Casi! Otra vez 🙂", háptica suave y
  limpia el lienzo; a los 3 intentos se vuelve a demostrar el trazo.
- **Las tolerancias de `TraceEngine` son generosas a propósito.** Se valida dirección y
  forma aproximada. Subirlas convierte el juego en frustración.
- **Las estrellas solo existen en Escribe.** Español y Matemáticas no guardan progreso.
- **Matemáticas siempre ofrece las mismas 5 opciones (2–6).** Es el rango que Eliab está
  practicando. **Las sumas no dependen de la hoja**: por eso Matemáticas no lleva
  selector.
- **Las casillas de hoja van en cuatro pantallas** (las tres de Español y la lista de
  palabras de Escribe), compartiendo una sola selección. Por defecto están las dos
  marcadas. Son casillas, no botones de opción: se puede practicar con las dos a la vez.
- **Las sílabas de una hoja salen de sus palabras.** Una hoja sin página de sílabas (la 3)
  igual las tiene: las de descomponer sus propias palabras. Lo hace `AppData.silabas(en:)`
  y por eso Sílabas nunca se queda vacía. Las derivadas van en minúscula y sin repetir:
  en sílabas se lee el sonido, y las mayúsculas se practican en las palabras.
- **Las oraciones son 10: una de la hoja 2 y nueve armadas con las palabras de las hojas**
  (Felipe, 10 de diciembre). Cada oración es de una sola hoja, así que las dos tienen las
  suyas y ya no hay respaldo. Usan 30 de las 36 palabras (faltan loma, remo, ruta, mala,
  mole y muela). Los enlaces se eligieron con letras que el niño ya lee: es "atole **y**
  nata" y no "**con** nata" porque la c fuerte todavía no la ha visto. "Otra oración" va en
  orden, no al azar, para que salgan todas.
- **Karaoke: una sola canción, la de la maestra de Eliab** (10 de diciembre): "I'm the
  Happiest Christmas Tree" en la grabación de **DENIS** (3:35). Casi todas las demás
  duran unos 2 minutos y no coinciden con lo que suena en clase. Un pedacito se repite
  solo hasta que el niño dice "¡Ya me la sé!", y luego se canta junto con los anteriores.
  Cada paso tiene además su botón, en ese orden (1 · 2 · 1 2 · 3 · 1 2 3…): Felipe quiere
  elegir a mano tanto el pedacito suelto como el grupo.
  Sin estrellas ni calificación: la app no puede saber si cantó bien.
- **La letra de la canción no entra al repo** (es público y tiene derechos): la app la baja
  de LRCLIB. El audio tampoco se copia: suena en el reproductor de YouTube, **visible**,
  como piden sus reglas.
- **El nombre lo captura un adulto, una vez.** "Escribir mi nombre" (en Escribe) enseña
  a trazar el nombre del niño: primero cada parte (nombre y apellidos), luego el nombre
  completo, con el mismo flujo de 3 fases de las palabras. La app no puede adivinar el
  nombre, así que lo teclea un adulto en el primer arranque (`CapturaNombreView`) y lo
  corrige con "Modificar nombre"; **es el único teclado de la app** y el niño nunca
  escribe en él. El nombre se parte por espacios: una "palabra" trazable por parte. Por
  eso `GlyphLibrary` tuvo que crecer al abecedario completo.
- **El nombre se guarda con mayúscula inicial en cada parte**
  (`PerfilStore.conMayusculaInicial`, pedido de Felipe del 23 de noviembre). En Escribe
  el niño traza **exactamente** lo que se guardó: un "eliab" tecleado en minúsculas le
  enseñaría a escribir su propio nombre mal, al revés de lo que la app le enseña con
  Lola o Rosa. La autocapitalización del teclado no basta, porque el adulto la puede
  sobrescribir. Las partículas de los apellidos compuestos se quedan en minúscula
  ("Juan de la Cruz") y las mayúsculas internas se respetan ("D'Angelo").
- **La zona de adultos se llama "Métricas de aprendizaje"** y va detrás de una puerta.
  Lo que no es para el niño (cómo va, acerca de, el café y las ideas) vive ahí, debajo
  de los tres módulos. Delante hay un número **escrito con letra** que hay que teclear
  con dígitos: no es un candado de verdad, es que leer "cuarenta y siete" exige leer, y
  el niño está aprendiendo. Un número en dígitos sí lo sabría copiar.
  Se llamaba "Para adultos" hasta la 1.2 (decisión de Felipe, 24 de noviembre): **en una
  app de 4+ para niños de cinco años, "adultos" se lee como contenido para adultos**, que
  es justo lo contrario de lo que la app es. El nombre tiene que ser el mismo en los tres
  sitios donde aparece —el botón del inicio, la puerta y el menú— y también en
  `privacidad.html`, `soporte.html` y la ficha de la App Store. En el código los tipos
  siguen siendo `AdultosView` y `Views/Adultos/`: eso no lo ve nadie y renombrarlo sería
  ruido.
- **Las estadísticas son de aprendizaje** (decisión de Felipe, 23 de noviembre), más **el
  tiempo en la app**, que pidió el 10 de diciembre: hoy, 7 días y total. Es un dato para
  el adulto; al niño no se le enseña ni se le premia. Sigue sin haber racha como trofeo ni
  veces que abrió la app. Cada número contesta algo sobre cómo va aprendiendo: qué letras
  domina, cuáles le cuestan, **por qué** falla (empezar en otro punto es no saber por
  dónde empieza la letra; la forma desviada es pulso), si mejora semana a semana y si ya
  no necesita el ábaco. En **Español no se mide nada**: leer en voz alta no se puede
  verificar, y contar sílabas vistas no dice nada.
- **El mapa de letras va separado por caja** (minúsculas, mayúsculas, números). Juntas,
  la "l" y la "I" de Irma son la misma barra vertical y el adulto no sabe cuál mira.
- **El avance de cada niño se comparte siempre** (Felipe, 10 de diciembre: *"eso es
  mandatorio, no se lo íbamos a preguntar al usuario, ya va default desde la
  instalación"*). Sin interruptor: no volver a proponerlo como opcional.
- **Términos y condiciones antes que nada** (Felipe, mismo día; sustituye a "que la app no
  lo mencione"). Sin aceptar no se entra, y les sale **a todos** al llegar a la 1.3, también
  a quien ya la tenía, porque se le había prometido que nada salía del dispositivo. Qué se
  guarda va escrito **en la pantalla**, que es corta a propósito (Felipe: "no lo quiero tan
  burocrático, es algo rápido"): un texto, un número y "Acepto". Los términos y el aviso de
  privacidad se abren desde "Acerca de", no desde ahí. Se acepta con el candado de
  adulto (`RetoDeAdulto`) para que no lo haga el niño. "Acerca de" enseña el código del niño,
  que es lo que un papá da para pedir el borrado. El **feedback sigue siendo anónimo**.
- **Las propinas se cobran en pesos** (10 / 25 / 50 / 100 MXN): Toss cobra en dólares y
  esto es México. No desbloquean nada y la pantalla lo dice. En los otros 17 países
  queda la conversión automática de Apple hasta que se ajuste país por país.
- **Con una versión nueva publicada, la app se bloquea** (decisión de Felipe, 23 de
  noviembre): nadie se queda practicando con una versión vieja. Dos salvaguardas que no
  se tocan: **solo bloquea cuando Apple responde que sí** —sin red no se bloquea nada,
  porque la app vive sin internet— y el botón lleva directo a la ficha. Ojo para el
  futuro: si alguna versión sube el iOS mínimo, quien no pueda instalarla se queda con
  la app bloqueada para siempre.
- **Sin cuentas. Red:** buscar actualizaciones (iTunes Lookup), subir el feedback cuando el
  adulto escribe uno, el avance del niño y, solo al entrar al Karaoke, el video de YouTube
  y la letra (LRCLIB). Lo único que
  persiste es `UserDefaults`.
- **Solo en países hispanohablantes** (decisión de Felipe, 22 de noviembre): los 18
  territorios de habla hispana con App Store propia. Cuba y Guinea Ecuatorial no están
  en la lista de Apple, y Puerto Rico usa la tienda de Estados Unidos. Estados Unidos
  **no** está incluido.

## 6. Convenciones de código

### Swift
- `struct` sobre `class`; `let` sobre `var`.
- **Nunca** force unwrap (`!`), `try!` ni `as!`.
- `guard let` para early returns, no pirámides de `if let`.
- Nombres descriptivos completos.
- Funciones ~40 líneas, archivos ~300 líneas; si crece, dividir.

### SwiftUI
- Vistas pequeñas; extraer subvistas al pasar de 50 líneas.
- `#Preview` en cada vista de pantalla.
- Nada de lógica de negocio dentro del `body`.
- **La identidad de las vistas importa.** Una vista con estado interno (cualquier
  `UIViewRepresentable`, y `FreeWritePad` en particular) **nunca** va dentro de las dos
  ramas de un `if/else`: SwiftUI la trata como dos vistas distintas, recrea la vista de
  UIKit y pierde su contenido. Va una sola vez, fuera del condicional, y lo que cambia
  es un parámetro (`isEnabled`). Este fue un bug real en Escribe.
- Lo mismo con `ScrollView`: no se sustituye por un `VStack` según el estado. Si hay que
  bloquearlo, `.scrollDisabled(...)`.
- Cuando una lista de contenido se arma buscando por texto (como `palabrasEscribe`), la
  construcción lleva `assertionFailure` en los casos imposibles: un dedazo ahí se salta
  en silencio y nadie lo nota.

### Glifos
- **Todo glifo nuevo o tocado se mira dibujado** con `scripts/render_glyphs.swift`
  antes de commitear. Los tests comprueban que existe y que cae en la caja, no su
  forma: la "U" salió al revés (∩) con todos los tests en verde.
- En los arcos, **Y va hacia abajo**: 90° es el fondo y -90° (o 270°) la cima. Un arco
  de 180° a 0° pasa por abajo (∪); de 180° a 360°, por arriba (∩).
- Los acentos de las mayúsculas caben solo entre y = 0 y 0.04 (la letra empieza en
  0.10), con la punta de abajo fuera de la parte más alta de la letra.
  `testLosAcentosNoTocanSuLetra` lo vigila.

**Reglas de trazo (decisión de Felipe, 23 de noviembre).** La app enseña la **convención
estándar**, no el método de la escuela de Eliab. No hay un estándar mundial único, así
que la forma de que esto sea verificable y no una opinión es que estas reglas estén
escritas y **las cumplan los 75 glifos sin excepción**:
1. De **arriba abajo**.
2. De **izquierda a derecha** (`testLosTrazosHorizontalesVanDeIzquierdaADerecha`).
3. Los redondeles **contra reloj**, empezando como a las 2
   (`testLasLetrasRedondasGiranContraReloj`).
4. Primero el **cuerpo** y al final la **barra, el punto o el acento**, que siempre es más
   corto (`testLaMarcaFinalVaAlFinalYEsMasCorta`).
Un glifo nuevo pasa esos tres tests o no entra. Hoy 0, 1, 2, 3, 6, 7 y 8 van en 1 trazo;
4, 5 y 9 en 2 (el 5: cuerpo y luego el sombrerito).

## 7. Protocolo de actualización de este archivo

Cada cambio que toque arquitectura, estructura, decisiones, stack o estado **actualiza
este archivo en el mismo commit**. No "después", no "en la siguiente sesión".

| Tipo de cambio | Sección a actualizar |
|---|---|
| Archivo Swift nuevo, movido o eliminado | 4. Estructura del proyecto |
| Componente compartido, store o motor nuevo | 3. Arquitectura + 4. Estructura |
| Decisión de producto que no hay que "arreglar" | 5. Decisiones de producto |
| Patrón o invariante que las próximas sesiones deben respetar | 6. Convenciones |
| Cambio de bundle ID, deployment target, familia de dispositivos, firma | Encabezado + 2. Build & run |
| Framework o dependencia nueva | Encabezado + 3. Arquitectura (y por qué) |
| Herramienta, script, test o paso de CI nuevo | 2. Build & run |
| Skill nuevo en `.claude/skills/` | 1. Skills del proyecto |
| Hook, permiso o script nuevo en `.claude/` | 1. Guardarraíles: permisos y hooks |
| Pendiente resuelto o nuevo | 8. Pendientes |

**No hace falta** actualizarlo por: un typo en el copy, un cambio de color o padding, un
refactor interno que no cambia nada observable, o un bug fix que no toca ninguna de las
secciones de arriba.

Regla práctica: si una sesión que lea este archivo en frío se llevaría una **sorpresa** al
abrir el código, el cambio necesitaba actualizar el archivo.

## 8. Pendientes

### Pedidos de Felipe (hechos en la 1.1 build 7, 23 de noviembre)

Los nueve que dictó el 23 de noviembre, ya implementados y probados:

- [x] **1.** Captura de nombre: mano **izquierda a la izquierda**, **derecha a la derecha**,
      y **ninguna marcada por defecto** (`PerfilStore.mano` es `Mano?`). "Listo" no se
      activa hasta que haya nombre **y** mano, y `configurado` exige las dos cosas.
- [x] **2.** **Las sílabas de una hoja salen de sus palabras.** `AppData.silabas(en:)`
      devuelve las de la lista marcadas con esas hojas **más** las de descomponer sus
      palabras (en minúscula y sin repetir). Con eso la hoja 3 pasó de 0 a 26 sílabas,
      incluidas las 8 que no existían (`ir`, `is`, `mue`, `món`, `o`, `pas`, `rre`, `sol`).
      De paso salió un duplicado viejo: "mo" estaba en Mm y otra vez en Repaso.
- [x] **3.** Fuera la pastilla del grupo (Ll, Rr, Repaso…) en Sílabas y Palabras. El campo
      `grupo` se queda en los datos como procedencia, pero **ya no se muestra**.
- [x] **4.** Fuera los subtítulos de instrucciones en Sílabas y Palabras. `ScreenHeader`
      ahora acepta `subtitle` opcional.
- [x] **5.** La oración va a **tamaño fijo (34 pt)**, que ya no se encoge (antes bajaba a
      ~18 pt y el salto desde la sílaba de 110 pt se veía feo). Se intentó con
      `ViewThatFits` y no sirve: elegía siempre el tamaño mayor y dejaba la frase
      cortada. El carril horizontal deslizable que lo sustituyó **también falló** y se
      quitó el 23 de noviembre: en iPhone la frase aparecía cortada a media palabra
      ("…elo") y nada indicaba que siguiera. Ahora la acomoda `FlujoDePalabras`
      (`Layout` en `OracionView.swift`) en los renglones que hagan falta, centrados y
      sin partir ninguna palabra: un renglón en iPad, dos en iPhone.
- [x] **6.** Fuera el aviso `AvisoRespaldo` ("Hoja 3 no trae oración…"), componente y usos.
      El respaldo sigue, pero silencioso.
- [x] **7.** Botón **🧮 Ábaco** en Matemáticas, que alterna como "Separar sílabas": muestra
      los dos sumandos en cuentas de colores distintos separadas por un "+", para contar.
      Se esconde solo al pasar a otra suma.
- [x] **8.** La demo del trazo se repite **en cada error**, no a los 3 intentos.
- [x] **9.** Los trazos siguen la **convención estándar**, no la escuela de Eliab (decisión
      de Felipe). Las reglas están en la sección 6 y las vigilan tres tests; la auditoría
      de los 75 glifos salió limpia.

### Las cuatro utilidades de Toss (hechas el 23 de noviembre)

Las cuatro viven en la **zona de adultos** (`Views/Adultos/`), detrás de la puerta.
Felipe las pidió copiando a **Toss** (`~/Developer/Toss — Swipe & Clean`), y tres se
copiaron de allá; "buscar actualizaciones" no existía y se escribió aquí.

- [x] **Estadísticas.** "La mejor estadística posible", de avance y pedagogía (decisión
      de Felipe). Hizo falta **empezar a medir**: `TraceResult` ahora expone
      `endOK`/`shapeOK`/`lengthOK` y una `precision` de 0 a 1 que antes se tiraba, y
      `PracticeLog` acumula cada intento. La pantalla enseña dominio letra por letra,
      las tres que más cuestan **con su diagnóstico y en qué palabras practicarlas**,
      precisión por semana, constancia de 28 días y las sumas (tino, cuáles falla y
      cuánto se apoya en el ábaco). No es retroactivo: mide desde esta versión.
- [x] **Invítame un café.** Cuatro consumibles a **10 / 25 / 50 / 100 MXN** con
      StoreKit 2, **dados de alta en App Store Connect el 23 de noviembre** (los cuatro
      en "Prepare for Submission", precio base México, nombre y descripción en es-MX).
      Los puntos de precio exactos solo aparecen al pulsar **"See Additional Prices"**:
      la lista corta no trae ni $10 ni $25. En el simulador salen con
      `Config/Aprende.storekit`, que el esquema ya referencia; `simctl` no aplica esa
      configuración, así que lanzada a mano la pantalla dice que no hay opciones.
- [x] **Acerca de, con versión y buscar actualizaciones.** La versión se lee del bundle;
      el buscador consulta el iTunes Lookup y compara por número (`1.10` > `1.9`).
- [x] **Envíame una idea.** Las cuatro categorías de Toss, JSON anónimo a Drive y cola
      local. Sin el nombre del niño (sección 5). Las credenciales reales están fuera de
      git y la app lo tolera: si no están configuradas, el envío se queda en la cola.

### Qué hacer con las ideas que llegan ("Envíame una idea")

Protocolo traído de Karol, donde el feedback in-app sí tiene un ciclo definido. Aquí no
existía: la pantalla ya está publicada y sin esto los envíos llegan a Drive y nadie los
mira.

1. Los envíos caen en la carpeta **`Aprende`** del Drive de Felipe, **un JSON por envío**
   (no hay archivo compartido, a propósito; ver sección 3).
2. Felipe los baja y los pega en la conversación. Claude los **agrupa por categoría**,
   descarta duplicados y separa lo que es un bug real de lo que es una idea.
3. Cada cosa aceptada entra a este archivo: los bugs a **Revisión de código**, las ideas a
   **Mejoras propuestas, sin decidir**, y lo que Felipe descarte **no se vuelve a
   proponer**.
4. Los JSON no se editan (son de un solo envío y no llevan estado). Lo que hace de
   registro es la línea de abajo, y se actualiza en el mismo commit.

**Revisados hasta: ningún envío todavía** (la 1.1 es la primera versión con la pantalla).

### Revisión de código
- [x] Fase 3 "¡Tú solo!" borraba lo escrito al pulsar "¡Listo!" (también pasaba en
      Números). Arreglado: un solo `FreeWritePad` fuera del `if`.
- [x] `palabrasEscribe` tenía "rosa" en minúscula (entrada muerta) y le faltaba "remo".
      Arreglado, con `assertionFailure` para que no vuelva a pasar en silencio.
- [x] El `ScrollView` de `ScreenScaffold` le robaba el gesto al trazo. Arreglado con
      `DrawingGuard` + `.scrollDisabled`.
- [x] Fase 2 con palabras largas en iPhone. Arreglado: altura mínima por letra, caja de
      trazo con ancho mínimo y la fila se desplaza para seguir la letra en curso.
- [x] Modo oscuro: la app fuerza esquema claro.
- [ ] Validar el punto de la "i" con un solo toque en un dispositivo real (en el
      simulador el toque sintético no es representativo).
- [x] Revisión adversaria del código de la 1.1 (22 de noviembre). Se arreglaron: la "U"
      y la "Ú" al revés (∩), los acentos de Á/É/Í/Ó pegados a la letra, la "G" que se
      leía como "C" con guion, las pancitas de la "B" cruzadas, el nombre completo que
      se salía de la pantalla en iPhone (`GlyphText` ahora se encoge para caber) y el
      contador de la fase 1 que contaba los espacios del nombre.

### Mejoras propuestas, sin decidir
- [ ] **Voz** (`AVSpeechSynthesizer` es-MX): la app dice "lee en voz alta" en tres
      pantallas y no pronuncia nada. Es lo de mayor impacto pedagógico que falta.
- [ ] Progreso (estrellas) también en Español y Matemáticas.
- [ ] Matemáticas: restas, dificultad progresiva, racha.
- [x] Más glifos: ya está el **abecedario completo** (minúsculas, mayúsculas, acentos y
      ñ/Ñ), dibujado para que "Escribir mi nombre" sirva con cualquier nombre. Revisado
      con `render_glyphs.swift` y probado en el simulador el 22 de noviembre.
- [ ] **Letras de nombres catalanes** (Ò, À, È, ç, ï): hoy se saltan y `CapturaNombreView`
      avisa al adulto. Decidir con Felipe si se añaden (la app también sale en España).
- [ ] **Faltan las páginas de sílabas y oración de la hoja 3**, si existen. Sus cinco
      oraciones de hoy se armaron aquí con sus palabras, no vienen de la escuela.
- [ ] Zona de adultos: reiniciar el progreso, ver qué ha hecho.
- [ ] Accesibilidad: los botones son puro emoji sin `accessibilityLabel` y las fuentes
      son de tamaño fijo (ignoran Dynamic Type).

### Prueba en dispositivo real
- [ ] iPad físico con Apple Pencil: trazo, rechazo de palma, tolerancias de validación.

### TestFlight y primer deploy

Estado al 22 de noviembre de 2026: **Apple aprobó Aprende 1.0 (build 2)** a las 7:43 y
quedó en "Ready for Distribution" (Apple ID 6836391055). Gratis, 4+, Data Not Collected,
salida automática. Disponibilidad configurada el 22 de noviembre en los **18 países
hispanohablantes**; ese día quedó "En proceso: 18".

**Precio y disponibilidad son dos cosas distintas** en *Precio y disponibilidad*. La
tabla de precios decía "175 países o regiones" y se anotó como si la app estuviera
disponible ahí, pero la sección **"Disponibilidad de la app"** seguía vacía, con el
botón "Configurar disponibilidad". Una versión aprobada sin ningún país disponible sale
en la lista de apps como **"Removed from App Store"**, aunque nadie la haya retirado y
sin que llegue ningún correo. Se comprueba en esa sección, no en la de precios.

Historia corta: Apple rechazó la primera submission con **Guideline 2.1 — Information
Needed** y se contestaron los seis puntos por escrito, sin vídeo (decisión de Felipe).
**Responder en Resolution Center NO devuelve la versión a la cola**: se quedó en
"Rejected" en rojo todo el día, mientras una app en revisión se ve en amarillo como
"Waiting for Review". Para volver a la cola hubo que **cancelar la submission**
(queda como "Removed"), lo que devuelve la versión a *Prepare for Submission*, cambiar
el build y enviar otra vez. Las notas del revisor y la salida automática sobreviven a
la cancelación.

**El color de la lista de apps es el indicador fiable**: rojo = parada, amarillo = en
cola. Si después de una acción no se pone amarilla, no está en revisión.

**La 1.0 salió con la build 2**, que todavía tiene el mensaje de hoja vacía y la "m"
que no acepta el trazo continuo (decisión de Felipe del 19 de noviembre: no cambiar el
build de la revisión). Los arreglos están en TestFlight y van en la siguiente versión.

**TestFlight**: grupo interno **"Pruebas"** con distribución automática y Felipe como
único tester. La más nueva es la **1.1 (11)**, subida el 23 de noviembre: los
cuatro arreglos de la ronda de prueba de ese día, la zona de adultos con las cuatro
utilidades de Toss, el crédito de X también en "Acerca de", los tres subtítulos de
Escribe con "DISEÑADO PARA IPAD Y PENCIL" y el candado de versión.

**La 1.1 (11) está publicada**: Apple la aprobó y salió sola (`READY_FOR_SALE`), con
las **cuatro propinas en `APPROVED`**. Se envió el 23 de noviembre junto con ellas:
cinco ítems en una sola entrega, con salida automática.

**La 1.2 (12) se envió el 24 de noviembre**, también con salida automática. Lleva un
solo cambio de producto —la zona de adultos pasó a llamarse "Métricas de aprendizaje"
(sección 5)— y la corrección de la ficha que iba con él. Toda la cadena se hizo **por la
API, sin abrir el navegador**: crear la versión, escribir la ficha, enganchar el build,
reescribir las notas del revisor y enviar.

**La 1.2.1 (13) se envió el 25 de noviembre**, con salida automática. Es un arreglo de
una sola cosa: el envío de ideas llevaba días sin llegar a Drive porque el refresh token
del cliente OAuth compartido (sección 3) se revocó al exponerse desde Delivery Network, y
las apps instaladas seguían con el token viejo. El token nuevo ya está en
`DriveCredentials.swift` y esta build es la que lo lleva; los envíos que quedaron en la
cola local suben solos al abrir la app. **Revocar ese token vuelve a tumbar las tres
apps**, y cada una necesita una versión nueva en la tienda para recuperarse: no se arregla
desde el servidor.

Dos cosas que hubo que resolver en esa subida, y que valen para la próxima:

- **Xcode no tenía ninguna cuenta** (`DVTDeveloperAccountManagerAppleIDLists` vacío) y en
  el portal no existía un perfil de App Store para Aprende, así que la firma automática no
  podía crear nada. Se resolvió **sin iniciar sesión**: la llave de API también sirve para
  el aprovisionamiento, así que se creó el perfil `Aprende App Store` por
  `POST /v1/profiles` (bundle `C8327D54B6` + certificado de distribución), se instaló en
  `~/Library/MobileDevice/Provisioning Profiles/` y se archivó con firma manual pasando
  `CODE_SIGN_STYLE=Manual` y `PROVISIONING_PROFILE_SPECIFIER` por línea de comandos, sin
  tocar el proyecto.
- **Las preguntas nuevas de clasificación por edad bloquean el envío**, y el error no lo
  dice: la creación del `reviewSubmissionItem` contesta `409 ... cannot be reviewed`. Hay
  que contestarlas en la **ficha editable** (`appInfos` que no esté en `READY_FOR_SALE`),
  que solo existe después de crear la versión; en la publicada la API responde `409 not
  editable`. Para Aprende faltaban `datingAndRelationships` y `sharedLocation`, las dos
  `false`.

Tres cosas que salieron de esa subida y conviene no repetir:

- **No teclear texto con acentos por automatización del navegador.** Las novedades de la
  1.1 se escribieron así en App Store Connect y llegaron **sin un solo acento y con
  "NINO" en vez de "NIÑO"**. Estuvo publicado en la ficha hasta la 1.2. Lo que se teclea
  por el navegador pierde la ñ y los acentos; el texto en español se manda por la API o
  se pega.
- **La ficha viva y `AppStoreMetadata/es-MX.md` se habían separado.** El archivo seguía
  con el borrador de la 1.0 ("Novedades: Primera versión") mientras lo publicado tenía
  otro texto, escrito a mano en la consola. Ahora el archivo es lo que de verdad está
  arriba, y se escribe desde ahí con `scripts/asc.py`.
- **Una versión publicada tiene la ficha congelada.** Cambiar la descripción o las
  novedades de una `READY_FOR_SALE` devuelve `409 … cannot be edited at this time`: hay
  que crear una versión nueva, y una versión nueva necesita un build nuevo. Lo único que
  sí se puede cambiar con la app publicada es el **texto promocional**, que para eso
  existe. Las notas del revisor se
reescribieron: las de la 1.0 decían "no paid content or features", que con las propinas
dentro ya era falso, y ahora explican la puerta de adultos (con ejemplos de los números
escritos con letra, que si no un revisor que no lee español no entra), las propinas, el
formulario anónimo y el candado de versión.

Dos tropiezos de esa subida, por si se repiten:

- El archive lanzado **en segundo plano** falló al firmar con `errSecInternalComponent`
  aunque el llavero estaba desbloqueado. El mismo comando en primer plano firmó a la
  primera.
- `exportArchive` falló con `Failed to Use Accounts` / "App Store Connect access for
  AZDP5Q3YFJ is required". Lo que lo dice sin adivinar es
  `defaults read com.apple.dt.Xcode DVTDeveloperAccountManagerAppleIDLists`: con la
  lista vacía, Xcode no tiene ninguna cuenta y hay que añadirla en Settings › Accounts
  (entrar en developer.apple.com desde el navegador no sirve). La 1.1 (6) llevaba lo de la
build 5 (hojas + respaldo + trazo continuo + modelo dibujado) más el perfil del niño
(nombre y mano), el abecedario completo y "Escribir mi nombre". Un build recién procesado aparece
como **"Missing Compliance"** y no se distribuye hasta contestarlo; desde la build 3 ya
no debería pasar, porque el proyecto declara
`INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO`.

Lo aprendido antes, que sigue valiendo:
- Las capturas de iPhone tienen que ser **1206 × 2622** (6.1"/6.3").
- **La descripción no admite emoji.**
- El App ID hay que registrarlo a mano en developer.apple.com antes de crear la ficha.
- Las notas del revisor en **inglés**.
- Límites de los campos de la ficha, para no escribir de más y tener que recortar:
  nombre 30, subtítulo 30, texto promocional 170, descripción 4000, palabras clave 100,
  novedades 4000.

### 1.3: preparada para la App Store, sin enviar

Felipe la dio por final el 11 de diciembre. En App Store Connect ya está creada con la build
25, textos, notas del revisor y salida automática. Las respuestas de privacidad nuevas ya están
publicadas. Sale **con karaoke y letra**, tal como la probó (decisión de Felipe, sabiendo que
la letra no tiene permiso). **Falta la declaración de derechos de contenido**: hoy dice que no
hay contenido de terceros, y declarar que se tienen los derechos lo hace Felipe, no el agente.

La **1.3 (25)** está en TestFlight desde el 10 de diciembre: Karaoke, nueve oraciones más,
el avance a Firestore y el tiempo en la app. Las reglas de Firestore sí se comprobaron
contra la base real (escribir bien, y 403 al leer, listar, borrar o mandar campos de más).
Felipe pidió **solo compilar y subir**, así que nadie la ha visto correr y los tests
(`Models.swift` cambió) compilan pero **no se corrieron**.

- [ ] Karaoke en el iPhone: que el video abra y suene, que el pedacito se repita, la 🐢 y
      "¡Ya me la sé!".
- [ ] **Los tiempos son un borrador**: los sacó Gemini oyendo el video y salieron demasiado
      parejos. Felipe oyó la primera palabra del 2 y del 3 al final del anterior; desde la
      build 23 todo va 0.65 s antes (`Karaoke.anticipo`), a ojo y sin haberlo oído. Se corrigen en código; la pantalla de ajuste está oculta (Felipe) y solo existe en DEBUG. Cuando queden
      bien, pasarlos a `Karaoke.secciones`.
- [x] El avance llega a Firestore: el de Eliab entró el 11 de diciembre desde la build 25.
- [ ] La letra descargada es la de Nat King Cole; confirmar que DENIS canta la misma.
- [ ] Términos en el iPhone: que salgan al actualizar y que al aceptar se entre.
- [ ] **Antes de publicar la 1.3 en la App Store**:
  - El manifiesto `PrivacyInfo.xcprivacy` no declara el ID de usuario y la ficha sí:
    agregarlo en la siguiente build.
  - Que un abogado lea `terminos.html` y `privacidad.html`, o dejar España fuera: ahí la ley
    es más estricta con datos de niños.
  - Riesgo conocido: Apple puede objetar que sin aceptar no se pueda usar la app (guideline
    5.1.1). La salida sería dejar entrar sin enviar nada.
- [ ] Si un papá pide borrar: buscar su código en la consola de Firebase y borrar
      `ninos/{código}` **con su subcolección `dias`** (borrar solo el documento la deja).

### Pendientes del deploy
- [x] Disponibilidad confirmada el 24 de noviembre por la API: **18 territorios
      disponibles**, los 18 que se eligieron. Ya no hay nada "en proceso".
- [x] La **1.2 (12)** quedó publicada (`READY_FOR_SALE`).
- [x] La **1.2.1 (13)** quedó publicada (`READY_FOR_SALE`): arregla el envío de ideas, que se había quedado sin subir a Drive al
      revocarse el token OAuth compartido con Toss y Karol.
- [ ] De los nueve pedidos, el **8** (demo del trazo en cada error) se revisó en código
      pero **no se vio fallar en pantalla**: el trazo sintético caía fuera del lienzo
      angosto de la "r". Confirmarlo en el iPad.
- [x] Las **nuevas preguntas de clasificación por edad** quedaron contestadas el 25 de
      noviembre, en la ficha editable de la 1.2.1: `datingAndRelationships` y
      `sharedLocation` en `false` (las demás ya estaban).
- [ ] **La build 2 se envió sin que nadie la ejecutara**: la Mac se quedó sin runtimes de
      simulador. Probarla en TestFlight, sobre todo "limón" e "Irma" en Escribe, que
      estrenan los glifos "ó" e "I".
- [ ] Si Apple vuelve a pedir el vídeo: instalarla desde TestFlight y grabarla en el iPad.
- [ ] Más capturas de iPad: solo hay la de inicio.
- [ ] Subir `CURRENT_PROJECT_VERSION` antes de cada build nuevo.
- [x] Las cuatro propinas están dadas de alta (23 de noviembre). El contrato de
      **Paid Applications estaba activo** desde el 17 de noviembre y la cuenta bancaria
      configurada, así que no hizo falta nada de eso.
- [x] La captura de revisión de las cuatro propinas **dejó de importar**: Apple aprobó
      los cuatro productos (`APPROVED`) con la pantalla del café vacía. Solo la ve el
      revisor y una versión nueva no vuelve a revisar productos ya aprobados. Vuelve a
      hacer falta únicamente si algún día se edita uno (nombre, descripción, precio),
      que lo manda otra vez a revisión; entonces sale de TestFlight en el iPad.
- [ ] **Las páginas web se actualizaron el 23 de noviembre** (privacidad y soporte):
      decían que la app no se conecta a internet y que no tiene compras, las dos cosas
      falsas desde la 1.1. Viven en este mismo repo y se publican solas en
      `felipeveliz.github.io/a-leer`. **Cada cambio de la app que toque red, compras o
      datos guardados tiene que llegar también a esas dos páginas**: el revisor de Apple
      las lee.
- [x] La ficha ya dice que hay **propinas** en "Compras dentro de la app", y la versión
      de `AppStoreMetadata/es-MX.md` está en 1.1 (11) (se arrastraba el 1.0 build 1).
