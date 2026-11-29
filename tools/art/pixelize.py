"""Converte as artes conceituais (celulas do elenco) em sprites pixel art."""
import sys, json
from collections import deque
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance

OUTLINE = (13, 9, 7, 255)

def lum(a):
    return a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11

def flood_bg(L, T):
    h, w = L.shape
    bg = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if L[y, x] < T and not bg[y, x]:
                bg[y, x] = True; q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if L[y, x] < T and not bg[y, x]:
                bg[y, x] = True; q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not bg[ny, nx] and L[ny, nx] < T:
                bg[ny, nx] = True; q.append((ny, nx))
    return bg

def components(m):
    h, w = m.shape
    lab = np.zeros((h, w), np.int32)
    sizes = [0]
    n = 0
    for sy in range(h):
        for sx in range(w):
            if m[sy, sx] and not lab[sy, sx]:
                n += 1; c = 0
                q = deque([(sy, sx)]); lab[sy, sx] = n
                while q:
                    y, x = q.popleft(); c += 1
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        ny, nx = y + dy, x + dx
                        if 0 <= ny < h and 0 <= nx < w and m[ny, nx] and not lab[ny, nx]:
                            lab[ny, nx] = n; q.append((ny, nx))
                sizes.append(c)
    return lab, sizes

def morph(m, size, op):
    im = Image.fromarray((m * 255).astype(np.uint8))
    f = ImageFilter.MinFilter(size) if op == "erode" else ImageFilter.MaxFilter(size)
    return np.array(im.filter(f)) > 127

def process(cell_path, cfg):
    im = Image.open(cell_path).convert("RGB")
    a = np.array(im).astype(np.float32)
    lx, ly = cfg.get("label", (215, 58))
    a[:ly, :lx] = 0
    bottom = cfg.get("cut_bottom", 0)
    if bottom:
        a[a.shape[0] - bottom:, :] = 0
    L = lum(a)
    Li = Image.fromarray(np.clip(L, 0, 255).astype(np.uint8))
    hf = np.abs(L - np.array(Li.filter(ImageFilter.GaussianBlur(3))).astype(np.float32))
    hf[:ly + 4, :lx + 4] = 0
    m = 6
    hf[:m, :] = 0; hf[-m:, :] = 0; hf[:, :m] = 0; hf[:, -m:] = 0
    if bottom:
        hf[hf.shape[0] - bottom - 4:, :] = 0
    tex = np.array(Image.fromarray(np.clip(hf * 8, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(cfg.get("blur", 4)))).astype(np.float32)
    mask0 = tex > cfg["T"]
    bg = flood_bg(np.where(mask0, 255, 0), 128)
    holes = ~mask0 & ~bg
    hl, hs = components(holes)
    fig = mask0.copy()
    hole_max = cfg.get("hole_max", 900)
    for i, sz in enumerate(hs):
        if i and sz <= hole_max:
            fig |= hl == i
    o = cfg.get("open", 3)
    if o > 1:
        fig = morph(morph(fig, o, "erode"), o, "dilate")
    lab, sizes = components(fig)
    keep = np.zeros_like(fig)
    big = max(sizes)
    for i, sz in enumerate(sizes):
        if i and sz >= big * cfg.get("keep_frac", 0.15):
            keep |= lab == i
    fig = keep
    ys, xs = np.nonzero(fig)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    rgb = a[y0:y1, x0:x1]
    mask = fig[y0:y1, x0:x1].astype(np.float32)
    H = cfg["h"]
    W = max(1, round((x1 - x0) * H / (y1 - y0)))
    # cor media ponderada pela mascara (evita sangrar o fundo escuro na borda)
    prem = rgb * mask[..., None]
    prem_s = np.array(Image.fromarray(np.clip(prem, 0, 255).astype(np.uint8)).resize((W, H), Image.BOX)).astype(np.float32)
    m_s = np.array(Image.fromarray((mask * 255).astype(np.uint8)).resize((W, H), Image.BOX)).astype(np.float32) / 255.0
    col = prem_s / np.maximum(m_s[..., None], 1e-3)
    alpha = m_s > cfg.get("alpha_t", 0.45)
    small = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8))
    small = ImageEnhance.Brightness(small).enhance(cfg.get("bright", 1.3))
    small = ImageEnhance.Contrast(small).enhance(cfg.get("contrast", 1.5))
    small = ImageEnhance.Color(small).enhance(cfg.get("sat", 1.0))
    small = small.filter(ImageFilter.UnsharpMask(radius=1, percent=60, threshold=2))
    q = small.quantize(colors=cfg.get("colors", 10), method=Image.Quantize.MEDIANCUT).convert("RGB")
    qa = np.array(q)
    # acento "brasa": vermelhos saturados do conceito viram a cor de destaque
    r, g, b = col[..., 0], col[..., 1], col[..., 2]
    red = (r > g * cfg.get("red_ratio", 1.9)) & (r > 70) & alpha
    if red.any():
        qa = qa.copy()
        bright = r > 150
        qa[red & bright] = (226, 58, 48)
        qa[red & ~bright] = (150, 34, 30)
    out = np.zeros((H + 2, W + 2, 4), np.uint8)
    out[1:-1, 1:-1, :3] = qa
    out[1:-1, 1:-1, 3] = np.where(alpha, 255, 0)
    A = out[..., 3] > 0
    ring = np.zeros_like(A)
    ring[1:, :] |= A[:-1, :]; ring[:-1, :] |= A[1:, :]
    ring[:, 1:] |= A[:, :-1]; ring[:, :-1] |= A[:, 1:]
    ring &= ~A
    out[ring] = OUTLINE
    if cfg.get("flip"):
        out = out[:, ::-1]
    return Image.fromarray(out, "RGBA")

if __name__ == "__main__":
    cells, outdir, cfgfile = sys.argv[1], sys.argv[2], sys.argv[3]
    cfgs = json.load(open(cfgfile))
    only = sys.argv[4:] 
    for name, cfg in cfgs.items():
        if only and name not in only:
            continue
        src = cfg.get("src", name)
        img = process(f"{cells}/cell_{src}.png", cfg)
        img.save(f"{outdir}/{name}.png")
        print(name, img.size)
