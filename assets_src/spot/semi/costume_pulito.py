"""Il costume dello squalo da nuovo, solo per lo spot: tutto quello che non è crema (pancia, denti), rosso o interno della bocca
prende la vernice azzurra che nel gioco si sfoglia, con la sua trama appena accennata.
Uso: python costume_pulito.py <mostro_squalo_A_rig_squalo_colore.jpg> <uscita.jpg>"""
import numpy as np, sys
from PIL import Image
from scipy.ndimage import gaussian_filter
a = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(float) / 255
r, g, b = [gaussian_filter(a[..., i], 1.2) for i in range(3)]; l = (r + g + b) / 3
vernice = np.median(a[((b - r) > 0.25)], 0); print('vernice', vernice)
crema = np.clip((gaussian_filter(l, 5) - 0.52) * 12, 0, 1) * ((r - b) > 0.02)
rosso = np.clip((gaussian_filter(r - g, 3) - 0.055) * 30, 0, 1)
occhio = gaussian_filter(((b - r) > 0.45).astype(float), 14) > 0.035
tieni = np.clip(gaussian_filter(np.maximum(np.maximum(crema, rosso), occhio), 1.5), 0, 1)[..., None]
trama = 1 + np.clip(0.35 * (l - gaussian_filter(l, 8)), -0.06, 0.06)
nuovo = np.array([0.055, 0.315, 0.53])[None, None] * trama[..., None]
q = a * tieni + nuovo * (1 - tieni)
Image.fromarray((np.clip(q, 0, 1) * 255).astype('uint8')).save(sys.argv[2], quality=92)
