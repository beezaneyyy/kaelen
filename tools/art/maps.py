import sys
from PIL import Image, ImageEnhance
src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGB")
boxes = {
    "bg_favelas": (290, 512, 1854, 868),
    "bg_industrial": (1876, 512, 3564, 868),
    "bg_londres": (262, 946, 1360, 1340),
    "bg_westminster": (1380, 946, 2438, 1340),
    "bg_laboratorio": (2458, 946, 3584, 1340),
}
for name, b in boxes.items():
    c = im.crop(b)
    H = 180
    W = round(c.width * H / c.height)
    c = c.resize((W, H), Image.LANCZOS)
    c = ImageEnhance.Contrast(c).enhance(1.15)
    c = c.quantize(colors=40, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    c.save(f"{out}/{name}.png"); print(name, c.size)
