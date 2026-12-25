import sys
from PIL import Image, ImageDraw
out, col = sys.argv[1], int(sys.argv[2]); f = sys.argv[3:]
ims = [Image.open(x).convert("RGB") for x in f]; w, h = ims[0].size
r = (len(ims) + col - 1) // col
s = Image.new("RGB", (w * col, h * r))
for i, im in enumerate(ims):
    d = ImageDraw.Draw(im); d.text((6, 4), f[i].split("/")[-1], fill=(255, 230, 80)); s.paste(im, ((i % col) * w, (i // col) * h))
s.save(out, quality=92)
