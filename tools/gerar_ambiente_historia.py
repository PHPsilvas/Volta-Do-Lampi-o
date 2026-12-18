"""Gera o som ambiente das telas de história (introdução, cartões entre as
fases e tela final): sertão à noite e assombrado.

Camadas (tudo sintetizado, sem samples de terceiros):
  - vento quente da caatinga (ruído filtrado subindo e descendo devagar)
  - grilos ao longe (chilreios agudos em grupos)
  - um zumbido grave e baixinho, meio sobrenatural
  - de vez em quando, o pio de uma coruja rasga-mortalha bem longe

O fim do arquivo é misturado com o começo para o loop não ter emenda.

Uso (a partir da raiz do projeto; precisa de numpy, scipy e ffmpeg):
    python3 tools/gerar_ambiente_historia.py

Saída: Sounds/ambiente_historia.ogg
"""
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

RAIZ = Path(__file__).resolve().parent.parent
SR = 44100
DURACAO = 32.0  # segundos (em loop)
rng = np.random.default_rng(1938)


def passa_banda(x, lo, hi, ordem=2):
    sos = butter(ordem, [lo, hi], btype="band", fs=SR, output="sos")
    return sosfilt(sos, x)


def passa_baixa(x, f, ordem=2):
    sos = butter(ordem, f, btype="low", fs=SR, output="sos")
    return sosfilt(sos, x)


def lento(n, pontos, lo, hi):
    """Curva aleatória suave entre lo e hi (para modular volumes)."""
    xs = np.linspace(0, n, pontos)
    ys = rng.uniform(lo, hi, pontos)
    return np.interp(np.arange(n), xs, ys)


def vento(n):
    ruido = rng.standard_normal(n)
    base = passa_banda(ruido, 120, 900)
    assobio = passa_banda(ruido, 700, 1600, ordem=3) * 0.35
    env = lento(n, 12, 0.25, 1.0) ** 2
    rajada = lento(n, 40, 0.6, 1.0)
    return (base + assobio * lento(n, 9, 0.0, 1.0)) * env * rajada


def grilos(n):
    out = np.zeros(n)
    t = 0.0
    while t < DURACAO - 1:
        f = rng.uniform(4300, 5200)
        pulsos = rng.integers(3, 6)
        vol = rng.uniform(0.15, 0.4)
        for p in range(pulsos):
            ini = int((t + p * 0.055) * SR)
            dur = int(0.028 * SR)
            if ini + dur >= n:
                break
            tt = np.arange(dur) / SR
            env = np.sin(np.pi * np.arange(dur) / dur) ** 2
            out[ini:ini + dur] += np.sin(2 * np.pi * f * tt) * env * vol
        t += rng.uniform(0.35, 1.1)
    return passa_baixa(out, 7000)


def zumbido(n):
    tt = np.arange(n) / SR
    tremor = 1 + 0.003 * np.sin(2 * np.pi * 0.13 * tt)
    som = (np.sin(2 * np.pi * 55 * tremor * tt) * 0.6
           + np.sin(2 * np.pi * 82.4 * tt) * 0.3      # quinta: soa vazio
           + np.sin(2 * np.pi * 58.3 * tt) * 0.25)    # desafinado de leve: incômodo
    return som * lento(n, 6, 0.4, 1.0)


def coruja(n):
    """Pio rouco e descendente da rasga-mortalha, ecoando ao longe."""
    out = np.zeros(n)
    for inicio in (7.5, 21.0):
        dur = 0.9
        m = int(dur * SR)
        tt = np.arange(m) / SR
        freq = np.linspace(2600, 1500, m)
        fase = 2 * np.pi * np.cumsum(freq) / SR
        rouco = passa_banda(rng.standard_normal(m), 1200, 3200)
        env = np.exp(-((tt - 0.25) ** 2) / 0.03) + 0.5 * np.exp(-((tt - 0.6) ** 2) / 0.02)
        som = (np.sin(fase) * 0.4 + rouco * 0.6) * env
        i = int(inicio * SR)
        for atraso, vol in ((0, 1.0), (0.32, 0.35), (0.7, 0.15)):  # eco
            j = i + int(atraso * SR)
            out[j:j + m] += som[: max(0, min(m, n - j))] * vol
    return passa_baixa(out, 3500)


def main():
    n = int(DURACAO * SR)
    mix = (vento(n) * 0.55 + grilos(n) * 0.25 + zumbido(n) * 0.18 + coruja(n) * 0.22)
    # emenda o loop: as últimas 2 s entram cruzadas com as primeiras
    x = int(2.0 * SR)
    rampa = np.linspace(0, 1, x)
    mix[:x] = mix[:x] * rampa + mix[-x:] * (1 - rampa)
    mix = mix[:-x]
    mix = mix / np.max(np.abs(mix)) * 0.7
    estereo = np.stack([mix, np.roll(mix, int(0.012 * SR))], axis=1)  # leve abertura

    saida = RAIZ / "Sounds" / "ambiente_historia.ogg"
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "amb.wav"
        with wave.open(str(wav), "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((estereo * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(wav),
                        "-c:a", "libvorbis", "-q:a", "4", str(saida)], check=True)
    print(f"{saida.relative_to(RAIZ)}: {mix.size / SR:.1f} s")


if __name__ == "__main__":
    main()
