#!/usr/bin/env python3
"""Genera los efectos de sonido provisionales del juego en sonidos/*.wav.

Los sonidos se sintetizan con ruido y ondas simples (solo biblioteca estándar
de Python), así que son propios y no dependen de bancos externos.

Uso: python3 herramientas/generar_sonidos.py
"""

import math
import random
import struct
import wave
from pathlib import Path

FRECUENCIA_MUESTREO = 22050
CARPETA = Path(__file__).resolve().parent.parent / "sonidos"


def envolvente(t: float, duracion: float, ataque: float = 0.004) -> float:
    """Subida corta y caída exponencial."""
    if t < ataque:
        return t / ataque
    return math.exp(-5.0 * (t - ataque) / duracion)


def ruido_filtrado(n: int, suavizado: float, semilla: int) -> list[float]:
    """Ruido blanco con un filtro de paso bajo: más suavizado, más grave."""
    azar = random.Random(semilla)
    valor = 0.0
    muestras = []
    for _ in range(n):
        valor += (azar.uniform(-1.0, 1.0) - valor) * suavizado
        muestras.append(valor)
    pico = max(abs(m) for m in muestras) or 1.0
    return [m / pico for m in muestras]


def generar(duracion: float, funcion) -> list[float]:
    n = int(duracion * FRECUENCIA_MUESTREO)
    return [funcion(i / FRECUENCIA_MUESTREO, i) for i in range(n)]


def disparo(grave: bool, semilla: int) -> list[float]:
    duracion = 0.22 if grave else 0.13
    ruido = ruido_filtrado(int(duracion * FRECUENCIA_MUESTREO), 0.35 if grave else 0.6, semilla)
    golpe = 70.0 if grave else 140.0

    def muestra(t, i):
        cuerpo = math.sin(2 * math.pi * golpe * t * (1.0 - t * 2.0)) * math.exp(-t * 30.0)
        return (ruido[i] * 0.8 + cuerpo * 0.6) * envolvente(t, duracion)

    return generar(duracion, muestra)


def tono(frecuencia_inicial: float, frecuencia_final: float, duracion: float, forma: str = "seno"):
    fase = [0.0]

    def muestra(t, _i):
        frecuencia = frecuencia_inicial + (frecuencia_final - frecuencia_inicial) * (t / duracion)
        fase[0] += 2 * math.pi * frecuencia / FRECUENCIA_MUESTREO
        onda = math.sin(fase[0]) if forma == "seno" else (1.0 if math.sin(fase[0]) > 0 else -1.0) * 0.5
        return onda * envolvente(t, duracion)

    return generar(duracion, muestra)


def mezclar(*pistas: tuple[list[float], float, float]) -> list[float]:
    """Cada pista: (muestras, inicio en segundos, volumen)."""
    largo = max(int(inicio * FRECUENCIA_MUESTREO) + len(m) for m, inicio, _ in pistas)
    salida = [0.0] * largo
    for muestras, inicio, volumen in pistas:
        desfase = int(inicio * FRECUENCIA_MUESTREO)
        for i, m in enumerate(muestras):
            salida[desfase + i] += m * volumen
    return salida


def chasquido(semilla: int) -> list[float]:
    ruido = ruido_filtrado(int(0.03 * FRECUENCIA_MUESTREO), 0.9, semilla)
    return [m * envolvente(i / FRECUENCIA_MUESTREO, 0.02) for i, m in enumerate(ruido)]


def guardar(nombre: str, muestras: list[float], volumen: float = 0.8) -> None:
    pico = max(abs(m) for m in muestras) or 1.0
    ruta = CARPETA / f"{nombre}.wav"
    with wave.open(str(ruta), "wb") as archivo:
        archivo.setnchannels(1)
        archivo.setsampwidth(2)
        archivo.setframerate(FRECUENCIA_MUESTREO)
        archivo.writeframes(b"".join(
            struct.pack("<h", int(m / pico * volumen * 32767)) for m in muestras))
    print(f"  {ruta.name}")


def main() -> None:
    CARPETA.mkdir(exist_ok=True)
    print(f"Generando en {CARPETA}:")
    guardar("disparo", disparo(grave=True, semilla=1))
    guardar("disparo_enemigo", disparo(grave=False, semilla=2), 0.6)
    guardar("impacto", mezclar((chasquido(3), 0.0, 1.0), (tono(900, 600, 0.04), 0.0, 0.4)), 0.5)
    guardar("critico", mezclar((tono(1200, 1200, 0.08), 0.0, 0.6), (tono(1800, 1800, 0.1), 0.04, 0.5)), 0.55)
    guardar("recarga", mezclar((chasquido(4), 0.0, 1.0), (chasquido(5), 0.28, 1.0), (tono(300, 200, 0.05), 0.28, 0.4)), 0.6)
    guardar("recoger", tono(500, 1000, 0.12), 0.45)
    guardar("dinero", mezclar((tono(1500, 1500, 0.08, "cuadrada"), 0.0, 0.5), (tono(2000, 2000, 0.12, "cuadrada"), 0.06, 0.5)), 0.35)
    guardar("muerte", mezclar(
        ([m * envolvente(i / FRECUENCIA_MUESTREO, 0.45) for i, m in enumerate(ruido_filtrado(int(0.45 * FRECUENCIA_MUESTREO), 0.08, 6))], 0.0, 1.0),
        (tono(220, 60, 0.45), 0.0, 0.7)), 0.7)
    guardar("habilidad", mezclar(
        (tono(80, 160, 0.7), 0.0, 1.0),
        ([m * math.sin(math.pi * i / (0.7 * FRECUENCIA_MUESTREO)) for i, m in enumerate(ruido_filtrado(int(0.7 * FRECUENCIA_MUESTREO), 0.15, 7))], 0.0, 0.6)), 0.8)
    guardar("dano", mezclar((tono(120, 70, 0.18), 0.0, 1.0), (chasquido(8), 0.0, 0.5)), 0.7)


if __name__ == "__main__":
    main()
