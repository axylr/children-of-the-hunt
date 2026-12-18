#!/usr/bin/env python3
"""Gera as folhas de animação da caçadora para o Godot.

Entrada: art_source/hunter/<animação>.png (uma linha de quadros com fundo
transparente, como sai da IA: cada quadro numa célula quadrada).
Saída:   assets/sprites/hunter/<animação>.png (todas com a mesma célula,
mesma escala, pés na mesma linha) + hunter_frames.json com célula/âncora.

O que o script faz:
- separa os quadros pelas colunas vazias entre eles;
- usa a célula da IA (largura da imagem / nº de quadros) para achar a escala,
  então todas as folhas ficam no mesmo tamanho (célula da IA -> 128 px);
- alinha cada animação pela posição do capuz (verde) e pelos pés do quadro
  de referência, mantendo o movimento entre os quadros;
- reduz com média por área e prende as cores numa paleta única.

Uso: python3 tools/sprites/build_hunter_sprites.py
"""
import json
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "art_source", "hunter")
OUT = os.path.join(ROOT, "assets", "sprites", "hunter")
CELL = 128      # célula da IA vira 128 px no jogo
COLORS = 64     # tamanho da paleta única
PAD = 2

# Quadro de referência (capuz e pés) de cada animação: "mean" = média de todos.
REFERENCE = {
    "idle": ("mean", 0), "walk": ("mean", 0), "run": ("mean", None),
    "attack": (0, 0), "jump": ("mean", 0), "dodge": (0, 0),
    "hurt": (-1, -1), "faint": (0, 0),
}


def segments(mask):
    cols = mask.any(0)
    segs, start = [], None
    for x, c in enumerate(cols):
        if c and start is None:
            start = x
        if not c and start is not None:
            segs.append((start, x))
            start = None
    if start is not None:
        segs.append((start, len(cols)))
    return segs


def analyze(path):
    img = Image.open(path).convert("RGBA")
    a = np.array(img).astype(int)
    mask = a[:, :, 3] > 128
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    green = mask & (g > r + 15) & (g > b + 5)
    segs = segments(mask)
    cw = a.shape[1] / len(segs)
    frames = []
    for i, (x0, x1) in enumerate(segs):
        ys = np.where(mask[:, x0:x1].any(1))[0]
        gs = green[:, x0:x1]
        hood = np.where(gs.sum(1) >= 3)[0].min()
        band = gs[hood:hood + int(0.12 * a.shape[0])]
        hx = np.where(band)[1].mean() + x0
        frames.append(dict(x0=x0, x1=x1, bot=int(ys.max()), cellx=float(hx - i * cw)))
    return img, cw, frames


def main():
    names = [n for n in REFERENCE if os.path.exists(os.path.join(SRC, n + ".png"))]
    placed, allpix = {}, []
    for n in names:
        img, cw, fr = analyze(os.path.join(SRC, n + ".png"))
        s = CELL / cw
        rx, rb = REFERENCE[n]
        ref_x = np.mean([f["cellx"] for f in fr]) if rx == "mean" else fr[rx]["cellx"]
        bot = max(f["bot"] for f in fr) if rb is None else fr[rb]["bot"]
        out = []
        for i, f in enumerate(fr):
            crop = img.crop((f["x0"], 0, f["x1"], img.height))
            w, h = max(1, round(crop.width * s)), max(1, round(crop.height * s))
            a = np.array(crop).astype(float)
            a[:, :, :3] *= a[:, :, 3:4] / 255.0
            sm = np.array(Image.fromarray(a.astype(np.uint8)).resize((w, h), Image.BOX)).astype(float)
            al = sm[:, :, 3]
            rgb = np.where(al[..., None] > 0, sm[:, :, :3] * 255.0 / np.maximum(al[..., None], 1), 0)
            m = al > 110
            out.append(dict(rgb=rgb.clip(0, 255).astype(np.uint8), mask=m,
                            gx=round((f["x0"] - i * cw - ref_x) * s), gy=round(-bot * s)))
            allpix.append(rgb[m])
        placed[n] = out

    every = [o for v in placed.values() for o in v]
    minx = min(o["gx"] for o in every)
    maxx = max(o["gx"] + o["mask"].shape[1] for o in every)
    miny = min(o["gy"] + np.where(o["mask"].any(1))[0].min() for o in every)
    maxy = max(o["gy"] + np.where(o["mask"].any(1))[0].max() for o in every)
    ax, by = int(-minx + PAD), int(-miny + PAD)
    cw, ch = int(maxx - minx + 2 * PAD), int(maxy - miny + 1 + 2 * PAD)

    px = np.concatenate(allpix).astype(np.uint8)
    palette = Image.fromarray(px.reshape(1, -1, 3)).quantize(
        colors=COLORS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)

    os.makedirs(OUT, exist_ok=True)
    meta = {"cell": [cw, ch], "anchor": [ax, by], "frames": {}}
    for n, v in placed.items():
        sheet = Image.new("RGBA", (cw * len(v), ch), (0, 0, 0, 0))
        for i, o in enumerate(v):
            q = Image.fromarray(o["rgb"]).quantize(palette=palette, dither=Image.Dither.NONE).convert("RGB")
            rgba = np.dstack([np.array(q), (o["mask"] * 255).astype(np.uint8)])
            sheet.alpha_composite(Image.fromarray(rgba, "RGBA"), (i * cw + ax + o["gx"], by + o["gy"]))
        sheet.save(os.path.join(OUT, n + ".png"))
        meta["frames"][n] = len(v)
    with open(os.path.join(OUT, "hunter_frames.json"), "w") as fp:
        json.dump(meta, fp, indent=2)
    print(json.dumps(meta))


if __name__ == "__main__":
    main()
