"""Il costume dello squalo da nuovo, solo per lo spot: dove è sporco (marrone e grigio scuro) torna il blu, con la sua trama."""
import numpy as np, sys
from PIL import Image
from scipy.ndimage import gaussian_filter
a = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(float) / 255
r, g, b = a[..., 0], a[..., 1], a[..., 2]; l = a.mean(-1)
sporco = np.clip((r - b + 0.10) * 6, 0, 1) * np.clip((0.62 - l) * 5, 0, 1) * (1 - np.clip((r - g - 0.16) * 8, 0, 1))
sporco = gaussian_filter(np.clip(sporco * 1.4, 0, 1), 1.2)[..., None]
blu = np.array([0.05, 0.33, 0.62]) * (0.75 + 0.9 * (l - gaussian_filter(l, 12)))[..., None]
q = a * (1 - sporco) + blu * sporco
Image.fromarray((np.clip(q ** 0.92, 0, 1) * 255).astype('uint8')).save(sys.argv[2], quality=92)
