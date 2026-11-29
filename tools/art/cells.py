from PIL import Image
import sys
src = sys.argv[1]; out = sys.argv[2]
im = Image.open(src).convert('RGB')
cols = [(5, 428), (435, 851), (858, 1285)]
rows = [(5, 307), (318, 590), (600, 880), (890, 1197)]
names = [["kaelen","brittany","whitmore"],["alquimista","minerador","rato"],["operario","soldado","cultista"],["infectado","fanatico","mulher"]]
for r,(y0,y1) in enumerate(rows):
    for c,(x0,x1) in enumerate(cols):
        im.crop((x0,y0,x1,y1)).save(f"{out}/cell_{names[r][c]}.png")
