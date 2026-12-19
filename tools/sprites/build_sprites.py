#!/usr/bin/env python3
"""Gera as animações (SpriteFrames) de qualquer personagem ou criatura.

Entrada: art_source/<id>/<animação>.png — uma tira de quadros com fundo
transparente, do jeito que sai da IA (cada quadro numa célula quadrada).
Saída:   assets/sprites/<id>/<animação>.png (mesma célula para todas, mesma
escala, pés na mesma linha) + assets/sprites/<id>/frames.tres (SpriteFrames
pronto para o Godot, já com fps e repetição de cada animação).

Convenção de âncora: em toda célula os pés ficam em (largura/2, altura-4).
O SpriteActor do jogo calcula o offset a partir disso, então não há números
para copiar à mão.

Ajustes por pasta: art_source/<id>/config.json (opcional), por exemplo
  {"cell": 320, "fps": {"stomp": 14}, "loop": ["charge"], "frames": {"run": 8}}
- cell: quantos px do jogo vale a célula da IA (padrão em CELL_DEFAULTS).
- align: "mass" (padrão; alinha pelo centro do corpo no quadro 0 de cada
  animação) ou "hood" (caçadora: alinha pelo capuz verde).
- frames: nº de quadros quando eles vêm encostados (corta pela grade).

Variações: idle_2.png, idle_3.png... viram animações extras; o jogo alterna
entre elas sozinho (SpriteActor) a cada volta da animação base.

Uso: python3 tools/sprites/build_sprites.py [id ...]   (sem id = todas)
"""
import json
import os
import math
import re
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "art_source")
OUT = os.path.join(ROOT, "assets", "sprites")
FOOT_PAD = 4
PAD = 2
COLORS = 64

CELL_DEFAULTS = {
    "hunter": 128, "xama": 128, "javali_de_musgo": 128, "lobo_da_nevoa": 128,
    "corvo_tempestade": 112, "raposa_das_dunas": 96, "alce_runico": 320,
}
FPS = {
    "idle": 7, "walk": 10, "run": 13, "attack": 16, "jump": 10, "dodge": 24,
    "hurt": 10, "faint": 8, "death": 8, "fly": 12, "dive": 10, "charge": 13,
    "stomp": 12, "talk": 8, "whistle": 8, "interact": 12, "ride": 6, "celebrate": 10,
}
LOOP = {"idle", "walk", "run", "fly", "charge", "talk", "ride"}
# Caçadora: quadro de referência (capuz, pés) por animação; "mean" = média.
HOOD_REFERENCE = {
    "idle": ("mean", 0), "walk": ("mean", 0), "run": ("mean", None),
    "attack": (0, 0), "jump": ("mean", 0), "dodge": (0, 0),
    "hurt": (-1, -1), "faint": (0, 0),
}
ORDER = ["idle", "walk", "run", "attack", "jump", "dodge", "hurt", "faint", "death",
         "fly", "dive", "charge", "stomp", "talk", "whistle", "interact", "ride", "celebrate"]


def base_name(n):
    """idle_2 -> idle (variações usam o fps/repetição da animação base)."""
    return re.sub(r"_\d+$", "", n)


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
    # junta pedacinhos soltos (poeira, faíscas) ao quadro vizinho
    merged = []
    for s in segs:
        if merged and (s[1] - s[0] < 6 or merged[-1][1] - merged[-1][0] < 6) and s[0] - merged[-1][1] < 12:
            merged[-1] = (merged[-1][0], s[1])
        else:
            merged.append(s)
    return merged


def analyze(path, frames_hint=None):
    img = Image.open(path).convert("RGBA")
    a = np.array(img).astype(int)
    mask = a[:, :, 3] > 128
    segs = segments(mask)
    k = frames_hint or len(segs)
    # A IA espaça os quadros por largura/k (pitch); a célula é quadrada, então
    # a escala vem da altura (nem sempre pitch == altura, ex.: 5 quadros numa
    # imagem feita para 8).
    pitch = a.shape[1] / k
    cw = a.shape[0]
    if frames_hint and len(segs) != k:
        # quadros encostados: corta pela grade da IA
        segs = [(round(i * pitch), round((i + 1) * pitch)) for i in range(k)]
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    green = mask & (g > r + 15) & (g > b + 5)
    frames = []
    for i, (x0, x1) in enumerate(segs):
        sub = mask[:, x0:x1]
        ys = np.where(sub.any(1))[0]
        mass_x = np.where(sub)[1].mean() + x0
        hood_x = mass_x
        gy = np.where(green[:, x0:x1].sum(1) >= 3)[0]
        if len(gy):
            band = green[gy.min():gy.min() + int(0.12 * a.shape[0]), x0:x1]
            hood_x = np.where(band)[1].mean() + x0
        frames.append(dict(x0=x0, x1=x1, bot=int(ys.max()), base=i * pitch,
                           mass=float(mass_x - i * pitch), hood=float(hood_x - i * pitch)))
    return img, cw, frames


def build(sprite_id):
    src_dir = os.path.join(SRC, sprite_id)
    cfg = {}
    if os.path.exists(os.path.join(src_dir, "config.json")):
        with open(os.path.join(src_dir, "config.json")) as fp:
            cfg = json.load(fp)
    cell = cfg.get("cell", CELL_DEFAULTS.get(sprite_id, 128))
    align = cfg.get("align", "hood" if sprite_id == "hunter" else "mass")
    fps = dict(FPS, **cfg.get("fps", {}))
    loop = LOOP | set(cfg.get("loop", []))
    hints = cfg.get("frames", {})
    names = [os.path.splitext(f)[0] for f in os.listdir(src_dir)
             if f.endswith(".png") and not f.startswith("_")]
    names.sort(key=lambda n: (ORDER.index(base_name(n)) if base_name(n) in ORDER else 99, n))
    if not names:
        return

    placed, allpix = {}, []
    for n in names:
        img, cw, fr = analyze(os.path.join(src_dir, n + ".png"), hints.get(n))
        s = cell / cw
        key = "hood" if align == "hood" else "mass"
        rx, rb = HOOD_REFERENCE.get(base_name(n), (0, None)) if align == "hood" else (0, None)
        ref_x = np.mean([f[key] for f in fr]) if rx == "mean" else fr[rx][key]
        bot = max(f["bot"] for f in fr) if rb is None else fr[rb]["bot"]
        a = np.array(img).astype(float)
        a[:, :, :3] *= a[:, :, 3:4] / 255.0
        pm = Image.fromarray(a.astype(np.uint8))  # cor pré-multiplicada pelo alfa
        out = []
        for i, f in enumerate(fr):
            # A grade de pixels do jogo parte sempre da âncora do personagem: assim todo
            # quadro é reduzido na mesma "fase" e os detalhes não tremem entre quadros.
            anchor = f["base"] + ref_x
            k = math.ceil((anchor - f["x0"]) * s)
            xs = anchor - k / s
            w, h = max(1, math.ceil((f["x1"] - xs) * s)), max(1, round(img.height * s))
            box = (xs, 0.0, xs + w / s, float(img.height))
            sm = np.array(pm.resize((w, h), Image.BOX, box=box)).astype(float)
            al = sm[:, :, 3]
            rgb = np.where(al[..., None] > 0, sm[:, :, :3] * 255.0 / np.maximum(al[..., None], 1), 0)
            m = al > 110
            if not m.any():
                continue
            out.append(dict(rgb=rgb.clip(0, 255).astype(np.uint8), mask=m,
                            gx=-k, gy=round(-bot * s)))
            allpix.append(rgb[m])
        placed[n] = out

    every = [o for v in placed.values() for o in v]
    half = max(max(-o["gx"], o["gx"] + o["mask"].shape[1]) for o in every) + PAD
    top = min(o["gy"] + np.where(o["mask"].any(1))[0].min() for o in every)
    low = max(o["gy"] + np.where(o["mask"].any(1))[0].max() for o in every)
    cw, ch = int(2 * half), int(-top + FOOT_PAD + PAD + 1)
    ax, by = cw // 2, ch - FOOT_PAD
    if low >= FOOT_PAD:
        print(f"  aviso: {sprite_id} tem quadros {low}px abaixo dos pés (cortados)")

    px = np.concatenate(allpix).astype(np.uint8)
    palette = Image.fromarray(px.reshape(1, -1, 3)).quantize(
        colors=COLORS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)

    out_dir = os.path.join(OUT, sprite_id)
    os.makedirs(out_dir, exist_ok=True)
    ext, sub, anims = [], [], []
    for n, v in placed.items():
        sheet = Image.new("RGBA", (cw * len(v), ch), (0, 0, 0, 0))
        for i, o in enumerate(v):
            q = Image.fromarray(o["rgb"]).quantize(palette=palette, dither=Image.Dither.NONE).convert("RGB")
            rgba = np.dstack([np.array(q), (o["mask"] * 255).astype(np.uint8)])
            sheet.alpha_composite(Image.fromarray(rgba, "RGBA"), (i * cw + ax + o["gx"], by + o["gy"]))
        sheet.save(os.path.join(out_dir, n + ".png"))
        ext.append(f'[ext_resource type="Texture2D" path="res://assets/sprites/{sprite_id}/{n}.png" id="t_{n}"]')
        frames = []
        for i in range(len(v)):
            sub.append(f'[sub_resource type="AtlasTexture" id="a_{n}_{i}"]\natlas = ExtResource("t_{n}")\n'
                       f'region = Rect2({i * cw}, 0, {cw}, {ch})')
            frames.append(f'{{"duration": 1.0, "texture": SubResource("a_{n}_{i}")}}')
        b = base_name(n)
        anims.append(f'{{"frames": [{", ".join(frames)}], "loop": {"true" if b in loop else "false"}, '
                     f'"name": &"{n}", "speed": {float(fps.get(n, fps.get(b, 10)))}}}')
    tres = (f'[gd_resource type="SpriteFrames" load_steps={len(ext) + len(sub) + 1} format=3]\n\n'
            + "\n".join(ext) + "\n\n" + "\n\n".join(sub)
            + "\n\n[resource]\nanimations = [" + ", ".join(anims) + "]\n")
    with open(os.path.join(out_dir, "frames.tres"), "w") as fp:
        fp.write(tres)
    print(f"{sprite_id}: célula {cw}x{ch}, animações {', '.join(f'{n}({len(v)})' for n, v in placed.items())}")


def main():
    ids = sys.argv[1:] or sorted(d for d in os.listdir(SRC) if os.path.isdir(os.path.join(SRC, d)))
    for sprite_id in ids:
        build(sprite_id)


if __name__ == "__main__":
    main()
