"""Gera os sons da Fase 3 (Capela da Vila / Mula sem Cabeça), sintetizados.

  sino.ogg         badalada de sino de bronze (parciais inarmônicos + batimento)
  desabamento.ogg  telhas e madeira caindo
  galope.ogg       cascos batendo no chão de pedra (loop curto)
  sopro_fogo.ogg   jato de fogo saindo do pescoço

Uso (a partir da raiz do projeto; precisa de numpy, scipy e ffmpeg):
    python3 tools/gerar_sons_fase3.py
"""
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

RAIZ = Path(__file__).resolve().parent.parent
SR = 44100
rng = np.random.default_rng(1600)


def filtro(x, tipo, f, ordem=2):
    sos = butter(ordem, f, btype=tipo, fs=SR, output="sos")
    return sosfilt(sos, x)


def salvar(nome, x, loop=False):
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.85
    estereo = np.stack([x, x], axis=1)
    saida = RAIZ / "Sounds" / nome
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "a.wav"
        with wave.open(str(wav), "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((estereo * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(wav),
                        "-c:a", "libvorbis", "-q:a", "5", str(saida)], check=True)
    print(f"Sounds/{nome}: {len(x) / SR:.2f} s")


def sino():
    dur = 3.2
    t = np.arange(int(dur * SR)) / SR
    f0 = 196.0  # sol grave
    # parciais de sino (hum, prime, terça menor, quinta, nominal...)
    parciais = [(0.5, 0.5, 2.6), (1.0, 1.0, 2.0), (1.2, 0.55, 1.6), (1.5, 0.35, 1.2),
                (2.0, 0.6, 1.0), (2.5, 0.25, 0.7), (3.0, 0.22, 0.5), (4.2, 0.12, 0.3)]
    x = np.zeros_like(t)
    for mult, amp, dec in parciais:
        bat = 1 + 0.002 * mult  # leve desafinação: batimento
        x += amp * np.exp(-t / dec) * (np.sin(2 * np.pi * f0 * mult * t) + 0.3 * np.sin(2 * np.pi * f0 * mult * bat * t))
    # golpe do badalo
    golpe = filtro(rng.standard_normal(int(0.03 * SR)), "high", 1500) * np.linspace(1, 0, int(0.03 * SR))
    x[: len(golpe)] += golpe * 0.6
    return x


def desabamento():
    dur = 1.1
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = filtro(rng.standard_normal(n), "low", 900) * np.exp(-t / 0.25)
    baque = np.sin(2 * np.pi * 55 * t) * np.exp(-t / 0.15)
    x += baque * 1.5
    # telhas quebrando: estalos agudos espalhados
    for _ in range(14):
        i = int(rng.uniform(0.02, 0.7) * SR)
        m = int(0.02 * SR)
        x[i:i + m] += filtro(rng.standard_normal(m), "band", [2000, 6000]) * rng.uniform(0.3, 0.8) * np.linspace(1, 0, m)
    return x


def galope():
    # ritmo de galope: 3 batidas + pausa, duas vezes (loop de ~0.9 s)
    dur = 0.9
    n = int(dur * SR)
    x = np.zeros(n)
    for inicio in (0.0, 0.09, 0.18, 0.45, 0.54, 0.63):
        i = int(inicio * SR)
        m = int(0.07 * SR)
        tt = np.arange(m) / SR
        batida = (np.sin(2 * np.pi * 90 * tt) * 0.8 + filtro(rng.standard_normal(m), "band", [800, 3000]) * 0.5)
        x[i:i + m] += batida * np.exp(-tt / 0.02)
    return x


def sopro_fogo():
    dur = 1.6
    n = int(dur * SR)
    t = np.arange(n) / SR
    env = np.minimum(1, t / 0.15) * np.exp(-np.maximum(0, t - 0.9) / 0.3)
    x = filtro(rng.standard_normal(n), "band", [150, 2500]) * env
    # crepitar
    for _ in range(40):
        i = int(rng.uniform(0, dur - 0.01) * SR)
        x[i:i + 60] += rng.uniform(-1, 1) * 0.8
    return x


if __name__ == "__main__":
    salvar("sino.ogg", sino())
    salvar("desabamento.ogg", desabamento())
    salvar("galope.ogg", galope(), loop=True)
    salvar("sopro_fogo.ogg", sopro_fogo())
