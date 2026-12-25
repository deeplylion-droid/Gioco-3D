"""Le onde che disegnano le caustiche: la stessa superficie periodica di caustics_3d.png (stesso seme, stesse 48 onde),
salvata come pendenza (R, G), altezza (B) e cresta (A): 64 fotogrammi 128x128 in una griglia 8x8."""
import importlib.util, sys, os, time
import numpy as np
from PIL import Image
lab, out = sys.argv[1], sys.argv[2]
spec = importlib.util.spec_from_file_location("gen", os.path.join(lab, "tools", "genera_texture_acqua.py"))
g = importlib.util.module_from_spec(spec); spec.loader.exec_module(g)
g.OUT = os.path.join(out, "scarto"); os.makedirs(g.OUT, exist_ok=True)
rng = np.random.default_rng(1997)
g.normal_maps(rng); g.foam(rng); g.noise_rgba(rng)
# --- le stesse componenti di caustics()
slope_rms = 0.1
comps = []
while len(comps) < 48:
    kx, ky = rng.integers(-14, 15, size=2)
    kk = np.hypot(kx, ky)
    if kk < 3.5 or kk > 14: continue
    if any((c[0] == kx and c[1] == ky) or (c[0] == -kx and c[1] == -ky) for c in comps): continue
    a = kk ** -1.9 * rng.uniform(0.6, 1.0)
    w = max(1, int(round(0.95 * np.sqrt(kk))))
    if rng.random() < 0.5: w = -w
    comps.append((int(kx), int(ky), a, w, rng.uniform(0, 2 * np.pi)))
srms = np.sqrt(sum(0.5 * (2 * np.pi * np.hypot(c[0], c[1]) * c[2]) ** 2 for c in comps))
comps = [(c[0], c[1], c[2] * slope_rms / srms, c[3], c[4]) for c in comps]
n, frames, grid = 128, 64, 8
xs = (np.arange(n) + 0.5) / n
X, Y = np.meshgrid(xs, xs, indexing="xy")
H = np.zeros((frames, n, n)); GX = H.copy(); GY = H.copy(); LAP = H.copy()
for f in range(frames):
    t = f / frames
    for kx, ky, a, w, ph in comps:
        th = 2 * np.pi * (kx * X + ky * Y - w * t) + ph
        c, s = np.cos(th), np.sin(th)
        H[f] += a * c
        GX[f] += -a * 2 * np.pi * kx * s
        GY[f] += -a * 2 * np.pi * ky * s
        LAP[f] += -a * (2 * np.pi) ** 2 * (kx * kx + ky * ky) * c
print("altezza max (tile)", abs(H).max(), "pendenza max", max(abs(GX).max(), abs(GY).max()), "rms", np.sqrt((GX**2+GY**2).mean()))
PM = 0.5; HM = 0.012
atl = np.zeros((grid * n, grid * n, 4), np.uint8)
cr = np.clip(-LAP / (3.2 * LAP.std()), 0, 1)   # creste: dove la superficie e' piu' curva verso l'alto
for f in range(frames):
    gx, gy = f % grid, f // grid
    im = np.stack([GX[f] / PM * 0.5 + 0.5, GY[f] / PM * 0.5 + 0.5, H[f] / HM * 0.5 + 0.5, cr[f]], -1)
    atl[gy * n:(gy + 1) * n, gx * n:(gx + 1) * n] = np.clip(im * 255 + 0.5, 0, 255).astype(np.uint8)
Image.fromarray(atl, "RGBA").save(os.path.join(out, "onde_3d.png"), optimize=True)
# --- controllo: il fotogramma 0 delle caustiche rifatto da queste onde contro quello dell'addon
m = 1024
xs = (np.arange(m) + 0.5) / m
X, Y = np.meshgrid(xs, xs, indexing="xy")
gx = np.zeros((m, m)); gy = gx.copy(); h = gx.copy()
for kx, ky, a, w, ph in comps:
    th = 2 * np.pi * (kx * X + ky * Y) + ph
    s = np.sin(th); h += a * np.cos(th); gx += -a * 2 * np.pi * kx * s; gy += -a * 2 * np.pi * ky * s
inv = 1 / np.sqrt(1 + gx**2 + gy**2); nx, ny, nz = -gx * inv, -gy * inv, inv
eta = 1 / 1.333; cosi = nz; k = 1 - eta**2 * (1 - cosi**2); tc = eta * cosi - np.sqrt(k)
tx, ty, tz = tc * nx, tc * ny, -eta + tc * nz
d = (0.65 + h) / np.maximum(-tz, 1e-3)
px = ((X + tx * d) % 1 * 256).astype(int) % 256; py = ((Y + ty * d) % 1 * 256).astype(int) % 256
img = np.bincount((py * 256 + px).ravel(), minlength=65536).reshape(256, 256).astype(float); img /= img.mean()
a = np.asarray(Image.open(os.path.join(lab, "addons/acqua/textures/caustics_3d.png")).convert("L"))[:256, :256] / 255.0
a = a * a * 5
def blur(z):
    F = np.fft.fft2(z); f = np.fft.fftfreq(256); FX, FY = np.meshgrid(f, f)
    return np.real(np.fft.ifft2(F * np.exp(-2 * np.pi**2 * 4 * (FX**2 + FY**2))))
print("correlazione caustiche rifatte / addon (fotogramma 0):", np.corrcoef(blur(img).ravel(), blur(a).ravel())[0, 1])
