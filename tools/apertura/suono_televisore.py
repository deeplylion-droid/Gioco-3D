# Il tubo che si spegne (SpegnimentoTele): lo scatto dell'interruttore, il tonfo del campo che cade, il fischio di riga che cala
# mentre la riga diventa un punto, lo sfrigolio del vetro che si scarica. Solo sintesi. Uso: python3 suono_televisore.py <uscita.ogg>
import numpy as np, sys, subprocess
from scipy.signal import butter, sosfilt
R = 44100; n = int(R * 1.5); t = np.arange(n) / R; rng = np.random.default_rng(5); w = rng.standard_normal(n)
def bp(x, a, b): return sosfilt(butter(2, [a / (R / 2), b / (R / 2)], 'band', output='sos'), x)
y = 0.9 * bp(w, 1500, 6500) * np.exp(-t * 260) + 0.5 * bp(w, 500, 2200) * np.exp(-np.clip(t - 0.022, 0, None) * 190) * (t > 0.022)
d = np.clip(t - 0.04, 0, None); su = t > 0.04
y += su * 0.85 * np.sin(2 * np.pi * (58 * d + 26 * (1 - np.exp(-d * 16)))) * np.exp(-d * 7.5)
f = 420 + 6900 * np.exp(-d * 4.6); fase = 2 * np.pi * np.cumsum(f) / R
y += su * 0.24 * (np.sin(fase) + 0.25 * np.sin(2 * fase)) * np.minimum(d / 0.02, 1) * np.exp(-d * 2.6) * (1 - np.clip((d - 0.85) / 0.25, 0, 1))
grani = (rng.random(n) < 0.0035 * np.exp(-t * 2.4)) * rng.uniform(-1, 1, n); y += 2.2 * bp(grani, 2500, 9000) * su
y *= 1 - np.clip((t - 1.3) / 0.2, 0, 1); y = np.tanh(y * 1.1); y *= 0.70 / np.abs(y).max()
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '5', sys.argv[1]], input=y.astype('<f4').tobytes(), check=True)
