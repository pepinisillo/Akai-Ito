#!/usr/bin/env python3
"""Genera las voces de los diálogos con Piper (síntesis de voz local y libre).

Recorre los archivos de diálogos (menos ejemplo.json), genera un WAV por línea
con el modelo de voz de quien habla y escribe la ruta en el campo "audio" de
la línea. Las líneas que empiezan con "(" son pistas sin escribir y se saltan.

Las voces deben ser genéricas: no se clonan ni se imitan voces de actores reales.

Requisitos: el programa `piper` en el PATH y un modelo .onnx por personaje
(https://github.com/rhasspy/piper; hay modelos en español).

Uso:
  python3 herramientas/generar_voces.py --modelo yuu=modelos/voz_a.onnx --modelo mika=modelos/voz_b.onnx
Opciones:
  --carpeta DIR      carpeta de los JSON (por defecto, datos/dialogos)
  --salida DIR       carpeta de los WAV (por defecto, voces)
  --sobrescribir     vuelve a generar los audios que ya existen
"""

import argparse
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent


def ruta_res(ruta: Path) -> str:
    return "res://" + ruta.resolve().relative_to(RAIZ).as_posix()


def nombre_seguro(texto: str) -> str:
    return re.sub(r"[^a-z0-9_]+", "_", texto.lower()).strip("_")


def lineas_de(datos: dict):
    """Cada línea con el identificador de su archivo de audio."""
    for linea in datos.get("lineas", []):
        yield linea, linea.get("id", "linea")
    for evento, reacciones in datos.get("reacciones", {}).items():
        for i, reaccion in enumerate(reacciones):
            secuencia = reaccion if isinstance(reaccion, list) else [reaccion]
            for j, linea in enumerate(secuencia):
                yield linea, f"reaccion_{nombre_seguro(evento)}_{i}_{j}"


def main() -> int:
    analizador = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    analizador.add_argument("--modelo", action="append", default=[], metavar="PERSONAJE=RUTA")
    analizador.add_argument("--carpeta", default=str(RAIZ / "datos" / "dialogos"))
    analizador.add_argument("--salida", default=str(RAIZ / "voces"))
    analizador.add_argument("--sobrescribir", action="store_true")
    opciones = analizador.parse_args()

    if shutil.which("piper") is None:
        print("No se encontró el programa «piper» en el PATH.", file=sys.stderr)
        return 1
    modelos = dict(m.split("=", 1) for m in opciones.modelo)
    if not modelos:
        print("Falta al menos un --modelo personaje=ruta.onnx", file=sys.stderr)
        return 1

    generados = saltados = 0
    for archivo in sorted(Path(opciones.carpeta).glob("*.json")):
        if archivo.name == "ejemplo.json":
            continue
        datos = json.loads(archivo.read_text(encoding="utf-8"))
        destino = Path(opciones.salida) / archivo.stem
        destino.mkdir(parents=True, exist_ok=True)
        cambios = False
        for linea, identificador in lineas_de(datos):
            texto = linea.get("texto", "").strip()
            modelo = modelos.get(linea.get("habla", ""))
            if not texto or texto.startswith("(") or modelo is None:
                saltados += 1
                continue
            wav = destino / f"{nombre_seguro(identificador)}.wav"
            if opciones.sobrescribir or not wav.exists():
                subprocess.run(["piper", "--model", modelo, "--output_file", str(wav)],
                               input=texto.encode("utf-8"), check=True, capture_output=True)
                generados += 1
            if linea.get("audio") != ruta_res(wav):
                linea["audio"] = ruta_res(wav)
                cambios = True
        if cambios:
            archivo.write_text(json.dumps(datos, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(f"{archivo.name}: listo")
    print(f"Audios generados: {generados} · líneas saltadas (pistas o sin modelo): {saltados}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
