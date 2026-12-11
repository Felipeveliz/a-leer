#!/usr/bin/env python3
"""Cómo van los niños cuyo adulto encendió "Compartir el avance".

    python3 scripts/avance.py              resumen de todos
    python3 scripts/avance.py Eliab        solo quien se llame así, día por día

Lee Firestore (proyecto aprende-avance) con la sesión guardada de la CLI de Firebase.
Las reglas prohíben leer desde la app; esto puede porque usa la credencial de dueño.
Si pide volver a entrar:  npx firebase-tools login
"""
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request
from datetime import date, datetime, timedelta

BASE = ("https://firestore.googleapis.com/v1/projects/aprende-avance"
        "/databases/(default)/documents/")


def token():
    ruta = os.path.expanduser("~/.config/configstore/firebase-tools.json")
    with open(ruta) as f:
        refresco = json.load(f)["tokens"]["refresh_token"]
    cuerpo = urllib.parse.urlencode({
        "grant_type": "refresh_token",
        "refresh_token": refresco,
        # Cliente OAuth público de firebase-tools; viene en su código abierto.
        "client_id": "563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6.apps.googleusercontent.com",
        "client_secret": "j9iVZfS8kkCEFUPaAeJV0sAi",
    }).encode()
    with urllib.request.urlopen("https://oauth2.googleapis.com/token", data=cuerpo) as r:
        return json.load(r)["access_token"]


def plano(campo):
    """{'integerValue': '3'} -> 3"""
    tipo, valor = next(iter(campo.items()))
    if tipo == "integerValue":
        return int(valor)
    if tipo == "mapValue":
        return {k: plano(v) for k, v in valor.get("fields", {}).items()}
    return valor


def trae(coleccion, acceso):
    """{id: campos} de toda una colección."""
    docs, pagina = {}, ""
    while True:
        url = f"{BASE}{coleccion}?pageSize=300&pageToken={pagina}"
        pedido = urllib.request.Request(url, headers={"Authorization": "Bearer " + acceso})
        with urllib.request.urlopen(pedido) as r:
            datos = json.load(r)
        for d in datos.get("documents", []):
            docs[d["name"].rsplit("/", 1)[1]] = {k: plano(v) for k, v in d["fields"].items()}
        pagina = datos.get("nextPageToken", "")
        if not pagina:
            return docs


def tiempo(segundos):
    minutos = segundos // 60
    if minutos == 0:
        return f"{segundos} s"
    return f"{minutos} min" if minutos < 60 else f"{minutos // 60} h {minutos % 60} min"


def nivel(letra):
    """Los mismos cortes que Estadisticas.nivel(de:) en la app."""
    if not letra["aciertos"]:
        return "cuesta"
    coste = letra["intentos"] / letra["aciertos"]
    if coste <= 1.3 and letra["aciertos"] >= 2:
        return "domina"
    return "camino" if coste < 2 else "cuesta"


def imprime(nino, dias, detalle):
    semana = [(date.today() - timedelta(days=n)).isoformat() for n in range(7)]
    grupos = {"domina": [], "camino": [], "cuesta": []}
    for letra, datos in sorted(nino["letras"].items()):
        grupos[nivel(datos)].append(letra)
    envio = datetime.fromisoformat(nino["actualizadoEn"].replace("Z", "+00:00")).astimezone()
    print(f"\n{nino['nombre']}  ·  último envío {envio:%d/%m/%Y %H:%M}  ·  app {nino['version']}")
    print(f"  Tiempo: {tiempo(sum(dias.get(d, {}).get('segundos', 0) for d in semana))} en 7 días, "
          f"{tiempo(nino['segundos'])} en total")
    print(f"  Estrellas: {nino['estrellas']}  ·  Karaoke: paso {nino['karaoke']} de 17")
    print(f"  Ya domina: {' '.join(grupos['domina']) or '—'}")
    print(f"  En camino: {' '.join(grupos['camino']) or '—'}")
    print(f"  Le cuesta: {' '.join(grupos['cuesta']) or '—'}")
    if detalle:
        print("  Día          tiempo       trazos bien   sumas bien")
        for dia, d in sorted(dias.items()):
            print(f"  {dia}   {tiempo(d['segundos']):<11}  "
                  f"{d['trazosBien']:>3} de {d['trazos']:<5}  {d['sumasBien']:>3} de {d['sumas']}")


def main():
    buscado = " ".join(sys.argv[1:]).lower()
    try:
        acceso = token()
        ninos = {i: n for i, n in trae("ninos", acceso).items() if buscado in n["nombre"].lower()}
        for i, nino in sorted(ninos.items(), key=lambda par: par[1]["nombre"]):
            imprime(nino, trae(f"ninos/{i}/dias", acceso), bool(buscado))
    except urllib.error.HTTPError as e:
        sys.exit(f"Firebase contestó {e.code}. Si es la sesión: npx firebase-tools login")
    if not ninos:
        print("Todavía no hay ningún niño que comparta su avance.")


if __name__ == "__main__":
    main()
