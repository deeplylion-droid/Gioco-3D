"""Il nastro degli uccelli tropicali delle rapide: 12 s in giro, da un altoparlante di trent'anni fa. Sintesi, nessun campione.
Pappagalli, un tucano, grilli. I versi hanno due formanti e una frequenza bassa, come una gola: a velocità piena sono uccelli; al 62%
sembrano uomini che si lamentano (NastroRapide segue il sole). Uso: python3 assets_src/rapide/uccelli.py"""
import os, subprocess, wave
import numpy as np
SR = 32000; DUR = 12.0; N = int(SR * DUR)
rng = np.random.default_rng(34)
y = np.zeros(N + SR * 2)
t_ = lambda d: np.arange(int(d * SR)) / SR


def formanti(x, ff):
    f = np.fft.rfftfreq(len(x), 1 / SR); X = np.fft.rfft(x)
    g = sum(a / (1 + ((f - c) / b) ** 2) for c, b, a in ff)
    return np.fft.irfft(X * g, len(x))


def verso(quando, dur, f0, f1, ruvido, ff, vol):
    t = t_(dur); u = t / dur
    f = f0 + (f1 - f0) * u + 0.10 * f0 * np.sin(np.pi * u) + f0 * 0.02 * np.sin(2 * np.pi * 27 * t) * ruvido
    fase = 2 * np.pi * np.cumsum(f) / SR
    s = sum(np.sin(fase * k) / k ** 0.7 for k in range(1, 14) if f0 * k < SR * 0.42)
    s *= 1 + ruvido * 0.7 * np.sin(2 * np.pi * (52 + 9 * u) * t)
    s += ruvido * 0.6 * rng.normal(size=len(t))
    s = formanti(s, ff) * np.minimum(1, u / 0.06) * np.minimum(1, (1 - u) / 0.25)
    s *= vol / (np.abs(s).max() + 1e-9); i = int(quando * SR); y[i:i + len(s)] += s


GOLA = [(900, 160, 1.0), (1700, 260, 0.9), (3100, 500, 0.35)]
BECCO = [(1400, 250, 1.0), (2600, 420, 0.8), (4300, 800, 0.4)]
for q in (0.6, 0.98, 1.5, 6.4, 6.85):                               # il pappagallo grande: «aaa-rrh»
    verso(q, 0.34 + 0.12 * rng.random(), 520, 380, 1.0, GOLA, 0.42)
for k in range(5):                                                   # il tucano, a scendere
    verso(3.0 + k * 0.27, 0.17, 780 - k * 45, 690 - k * 45, 0.5, BECCO, 0.26)
for q in (4.9, 5.25, 9.0, 9.3, 9.6, 11.1):                           # fischi piccoli
    verso(q, 0.16, 1900 + 500 * rng.random(), 2700, 0.05, [(2400, 900, 1.0)], 0.15)
verso(8.0, 0.95, 440, 300, 0.7, GOLA, 0.36)                          # il lungo: rallentato è un lamento
verso(10.2, 0.6, 470, 520, 0.6, GOLA, 0.30)
for q in np.arange(0.2, 12, 0.62):                                   # grilli
    for j in range(3):
        verso(q + j * 0.045, 0.028, 4300, 4300, 0.0, [(4300, 400, 1.0)], 0.028)
y[:SR * 2] += y[N:N + SR * 2]; y = y[:N]                             # il giro si chiude senza stacco
# il nastro: fruscio, banda stretta da altoparlante a tromba, un poco di saturazione
y += 0.006 * rng.normal(size=N)
f = np.fft.rfftfreq(N, 1 / SR); Y = np.fft.rfft(y)
Y *= 1 / (1 + (280 / np.maximum(f, 1)) ** 4) / (1 + (f / 5200) ** 6); y = np.fft.irfft(Y, N)
y = np.tanh(y * 2.4); y *= 0.5 / np.abs(y).max()
qui = os.path.dirname(os.path.abspath(__file__)); fuori = os.path.join(qui, '..', '..', 'godot', 'assets', 'rapide', 'uccelli_nastro_loop.ogg')
with wave.open('/tmp/uccelli.wav', 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype('<i2').tobytes())
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', '/tmp/uccelli.wav', '-c:a', 'libvorbis', '-q:a', '3', fuori], check=True)
print('uccelli:', os.path.getsize(fuori) // 1024, 'KB, rms', round(float(np.sqrt((y ** 2).mean())), 3))
