# «Affondo»: il suono che copre il nero in cui la sala entra in scena (AffondoNero). L'acqua si chiude sopra la testa, un rombo
# sordo, un cuore che rallenta. Un file solo: col gioco fermo nessuno può far partire i battiti uno per uno.
# Uso: python assets_src/audio/genera_affondo.py   (dalla radice; numpy, scipy e ffmpeg)
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt
R = 44100
DURATA = 20.0
G = "godot/audio/giocatore/"

def leggi(f):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(b, np.float32).copy()

def basso(x, hz, ordine=2):
    return sosfilt(butter(ordine, hz, fs=R, output="sos"), x)

n = int(DURATA * R)
t = np.arange(n) / R
out = np.zeros(n)
# il tuffo: chiaro all'inizio, poi l'acqua gli passa sopra
tuffo = leggi(G + "tuffo.ogg")
k = np.clip(np.arange(len(tuffo)) / R / 0.45, 0, 1)
out[:len(tuffo)] += (tuffo * (1 - k) + basso(tuffo, 260) * 2.2 * k) * 0.55
# il rombo di sotto
rng = np.random.default_rng(1997)
rombo = basso(basso(rng.standard_normal(n), 95), 160)
rombo /= np.abs(rombo).max()
rombo *= 0.16 * np.clip((t - 0.2) / 1.4, 0, 1) * (0.8 + 0.2 * np.sin(t * 1.1))
out += rombo
# il cuore, che rallenta e si allontana
dove, passo, i = 1.15, 0.98, 0
while dove < DURATA - 1.2:
    b = leggi(G + "cuore_battito_0%d.ogg" % (i % 5 + 1)) * 3.0 * max(0.55, 1.0 - i * 0.035)
    a = int(dove * R)
    out[a:a + len(b)] += b[:n - a]
    dove += passo
    passo = min(passo * 1.035, 1.55)
    i += 1
out *= np.clip((DURATA - t) / 2.5, 0, 1)
out *= 0.42 / np.abs(out).max()
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", "godot/audio/interfaccia/affondo.ogg"],
               input=out.astype(np.float32).tobytes(), check=True)
