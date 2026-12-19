#!/usr/bin/env python3
"""Confere as tiras da IA antes de montar as animações (sem precisar de olho humano).

Para cada art_source/<id>/<animação>.png aponta:
  - quadros repetidos (quase iguais a outro quadro da mesma tira);
  - ordem do ciclo: se outra ordem dos mesmos quadros deixa o movimento mais suave,
    sugere a ordem nova (só para animações em loop: idle, walk, run...);
  - emenda do loop: último -> primeiro com salto grande demais;
  - escala: personagem maior ou menor que nas outras animações (largura do capuz/cabeça);
  - identidade: cores muito diferentes da imagem de referência (idle quadro 0);
  - quadros grudados (dois quadros que viraram um só) ou cortados.

Saída: relatório no terminal + art_source/<id>/_conferencia.png (prancha com os quadros
numerados; vermelho = problema, amarelo = aviso) + art_source/<id>/_conferencia.json.

Com --fix, aplica o que dá para resolver sem gerar nada novo: tira quadros repetidos
(com --reordenar, também aplica a ordem sugerida do ciclo; confira antes, porque numa
caminhada as duas passadas são parecidas e a sugestão pode trocar as pernas).
A tira original vai para art_source/<id>/originais/<animação>_antes.png.
--rapido pula a checagem da grade de pixels (a parte lenta; precisa do proper-pixel-art).

Uso: python3 tools/sprites/check_sprites.py [id ...] [--fix] [--reordenar] [--rapido]
"""
import itertools
import json
import os
import shutil
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_sprites import LOOP, SRC, analyze, base_name  # noqa: E402

THUMB = 128           # altura da miniatura usada para comparar quadros
DUP_ABS = 0.035       # diferença abaixo disto = quadro repetido...
DUP_REL = 0.35        # ...se também for < 35% da diferença normal entre vizinhos
HOLD_OK = {"idle", "talk", "celebrate"}   # aqui repetir pose pode ser pausa de propósito
GRID_SPREAD = 0.34    # quadros da mesma tira com grade de pixel diferente
GRID_TOL = 0.12       # pixel da IA maior/menor que na referência
REORDER_GAIN = 0.6    # sugere nova ordem só se o ciclo ficar >= 40% mais suave
SEAM = 2.2            # emenda do loop > 2,2x a mediana = salto
SCALE_TOL = 0.15      # capuz 15% maior/menor que na referência
COLOR_TOL = 0.35      # distância de histograma de cores (0 = igual, 1 = nada em comum)
STANDING = {"idle", "walk", "run", "attack", "hurt", "jump", "whistle", "interact", "celebrate", "talk"}


def frame_cells(path, hint=None):
    """Recorta cada quadro (RGBA) da tira, usando o mesmo corte do build_sprites."""
    img, cw, fr = analyze(path, hint)
    a = np.array(img)
    cells = []
    for f in fr:
        sub = a[:, f["x0"]:f["x1"]]
        ys, xs = np.nonzero(sub[:, :, 3] > 128)
        cells.append(dict(rgba=sub[ys.min():ys.max() + 1, xs.min():xs.max() + 1],
                          x0=f["x0"], x1=f["x1"], top=int(ys.min()), bot=int(ys.max()),
                          cut=bool(ys.min() == 0 or ys.max() == a.shape[0] - 1
                                   or (f["x0"] == 0 and xs.min() == 0)
                                   or (f["x1"] == a.shape[1] and xs.max() == sub.shape[1] - 1))))
    return img, cw, fr, cells


def thumbs(cells, cw):
    """Miniaturas alinhadas pelos pés e pelo centro do corpo, na mesma escala."""
    s = THUMB / cw
    out = []
    for c in cells:
        h, w = c["rgba"].shape[:2]
        im = Image.fromarray(c["rgba"]).resize((max(1, round(w * s)), max(1, round(h * s))), Image.BOX)
        t = np.array(im).astype(float)
        m = t[:, :, 3] > 128
        cx = np.nonzero(m)[1].mean() if m.any() else t.shape[1] / 2
        canvas = np.zeros((THUMB * 2, THUMB * 3, 4))
        ox, oy = int(round(THUMB * 1.5 - cx)), THUMB * 2 - t.shape[0]
        ys, xs = slice(max(oy, 0), oy + t.shape[0]), slice(max(ox, 0), min(ox + t.shape[1], THUMB * 3))
        canvas[ys, xs] = t[max(-oy, 0):, max(-ox, 0):max(-ox, 0) + (xs.stop - xs.start)]
        out.append(canvas)
    return out


def diff(a, b):
    ma, mb = a[:, :, 3] > 128, b[:, :, 3] > 128
    union = ma | mb
    if not union.any():
        return 0.0
    shape = (ma ^ mb)[union].mean()
    both = ma & mb
    color = np.abs(a[both, :3] - b[both, :3]).mean() / 255 if both.any() else 1.0
    return float(shape + color)


def histogram(rgba):
    m = rgba[:, :, 3] > 128
    q = (rgba[m, :3] // 32).astype(int)
    h = np.bincount(q[:, 0] * 64 + q[:, 1] * 8 + q[:, 2], minlength=512).astype(float)
    return h / max(h.sum(), 1)


def hood_width(rgba):
    """Largura do topo verde (capuz) ou, sem verde, do topo do corpo: mede a escala."""
    a = rgba.astype(int)
    m = a[:, :, 3] > 128
    green = m & (a[:, :, 1] > a[:, :, 0] + 15) & (a[:, :, 1] > a[:, :, 2] + 5)
    src = green if green.sum() > 0.02 * m.sum() else m
    rows = np.nonzero(src.sum(1) >= 2)[0]
    if not len(rows):
        return None
    band = src[rows.min():rows.min() + max(2, int(0.25 * len(rows)))]
    cols = np.nonzero(band.any(0))[0]
    return float(cols.max() - cols.min() + 1)


def grid_scale(path, cw, k):
    """Tamanho do pixel da IA (em fração da célula) e quanto ele varia entre os quadros.

    Usa o proper-pixel-art (pip install proper-pixel-art) para achar a grade; sem ele, pula."""
    try:
        import warnings
        warnings.filterwarnings("ignore")
        from proper_pixel_art import pixelate
    except ImportError:
        return None
    img = Image.open(path).convert("RGBA")
    pitch = img.width / k
    sizes = []
    for i in range(k):
        x0 = int(i * pitch + (pitch - cw) / 2)
        try:
            pw = pixelate(img.crop((max(0, x0), 0, max(0, x0) + cw, cw))).pixel_width
        except Exception:
            continue
        if pw:
            sizes.append(pw / cw)
    if not sizes:
        return None
    med = float(np.median(sizes))
    # meio pixel ou pixel dobrado é a mesma grade (o detector às vezes pega o múltiplo)
    norm = [x * round(med / x) if round(med / x) > 1 else x / max(1, round(x / med)) for x in sizes]
    spread = float(np.mean([abs(x / med - 1) > 0.1 for x in norm]))
    return med, spread


def best_cycle(d):
    """Melhor ordem cíclica (quadro 0 fixo) pela soma das diferenças entre vizinhos."""
    n = len(d)
    if n < 4 or n > 9:
        return None, None
    best, order = None, None
    for p in itertools.permutations(range(1, n)):
        if p[0] > p[-1]:          # o mesmo ciclo de trás para frente
            continue
        seq = (0,) + p
        cost = sum(d[seq[i]][seq[(i + 1) % n]] for i in range(n))
        if best is None or cost < best:
            best, order = cost, list(seq)
    # mantém o sentido da IA (passo para a frente): escolhe a direção mais parecida com a original
    rev = [order[0]] + order[1:][::-1]
    if sum(abs(a - i) for i, a in enumerate(rev)) < sum(abs(a - i) for i, a in enumerate(order)):
        order = rev
    return order, best


def check(sprite_id, fix=False, reorder=False, fast=False):
    src_dir = os.path.join(SRC, sprite_id)
    cfg = {}
    if os.path.exists(os.path.join(src_dir, "config.json")):
        with open(os.path.join(src_dir, "config.json")) as fp:
            cfg = json.load(fp)
    hints = cfg.get("frames", {})
    names = sorted(os.path.splitext(f)[0] for f in os.listdir(src_dir)
                   if f.endswith(".png") and not f.startswith("_"))
    data = {}
    for n in names:
        img, cw, fr, cells = frame_cells(os.path.join(src_dir, n + ".png"), hints.get(n))
        data[n] = dict(cw=cw, cells=cells, thumbs=thumbs(cells, cw))

    ref_name = "idle" if "idle" in data else names[0]
    ref = data[ref_name]
    ref_hist = histogram(ref["cells"][0]["rgba"])
    ref_hoods = [hood_width(c["rgba"]) / ref["cw"] for c in ref["cells"] if hood_width(c["rgba"])]
    ref_hood = float(np.median(ref_hoods)) if ref_hoods else None

    ref_grid = None if fast else grid_scale(os.path.join(src_dir, ref_name + ".png"), ref["cw"], len(ref["cells"]))

    report = {}
    for n, v in data.items():
        cells, th, k = v["cells"], v["thumbs"], len(v["cells"])
        issues, flags = [], {}

        def flag(i, level, msg):
            if i is not None:
                flags.setdefault(i, []).append(level)
            issues.append(dict(frame=i, level=level, msg=msg))

        d = [[diff(th[i], th[j]) for j in range(k)] for i in range(k)]
        neigh = [d[i][i + 1] for i in range(k - 1)]
        med = float(np.median(neigh)) if neigh else 0.0
        is_loop = base_name(n) in LOOP | set(cfg.get("loop", []))

        # quadros repetidos
        dups = set()
        half_repeat = False
        half = k // 2
        if is_loop and k >= 6 and k % 2 == 0 and all(d[i][i + half] < min(DUP_ABS, DUP_REL * med) for i in range(half)):
            dups.update(range(half, k))   # para a ordem, olha só a primeira metade
            flag(None, "aviso", f"o ciclo vem repetido 2x: só {half} poses diferentes")
            half_repeat = True
        else:
            for i in range(k):
                for j in range(i + 1, k):
                    if j in dups or d[i][j] >= DUP_ABS or d[i][j] >= DUP_REL * med:
                        continue
                    if not is_loop and i == 0 and j == k - 1:
                        continue          # volta à pose inicial no fim: de propósito
                    dups.add(j)
                    hold = base_name(n) in HOLD_OK
                    flag(j, "aviso" if hold else "erro", f"quadro {j} repete o quadro {i}")
        # saltos: um quadro muito diferente dos vizinhos (fora do ciclo ou de outra geração)
        pairs = [(i, i + 1) for i in range(k - 1)] + ([(k - 1, 0)] if is_loop and k > 2 else [])
        for i, j in pairs:
            if med and d[i][j] > SEAM * med and d[i][j] > 0.15:
                flag(j, "aviso", f"salto do quadro {i} para o {j} ({d[i][j] / med:.1f}x o normal)")
        # ordem do ciclo
        order = None
        if is_loop:
            keep = [i for i in range(k) if i not in dups]
            sub = [[d[a][b] for b in keep] for a in keep]
            o, cost = best_cycle(sub)
            cur = sum(sub[i][(i + 1) % len(keep)] for i in range(len(keep)))
            if o and cost < REORDER_GAIN * cur:
                order = [keep[i] for i in o]
                flag(None, "aviso", f"ciclo fora de ordem: melhor {order} (hoje {keep}), "
                                   f"{100 * (1 - cost / cur):.0f}% mais suave")
        # quadros cortados ou grudados
        widths = [c["x1"] - c["x0"] for c in cells]
        for i, c in enumerate(cells):
            if c["cut"]:
                flag(i, "erro", f"quadro {i} cortado na borda da imagem")
            if k > 2 and widths[i] > 1.5 * np.median(widths):
                flag(i, "erro", f"quadro {i} largo demais: talvez dois quadros grudados")
        # escala (pelo capuz/cabeça) e cores, pela mediana da tira
        if ref_hood and base_name(n) in STANDING and n != ref_name:
            hw = [hood_width(c["rgba"]) for c in cells]
            hw = [x / v["cw"] for x in hw if x]
            if hw and abs(np.median(hw) / ref_hood - 1) > SCALE_TOL:
                flag(None, "aviso", f"personagem {np.median(hw) / ref_hood:.2f}x do tamanho em {ref_name}")
        hd = float(np.median([0.5 * np.abs(histogram(c["rgba"]) - ref_hist).sum() for c in cells]))
        if n != ref_name and hd > COLOR_TOL:
            flag(None, "aviso", f"cores diferentes de {ref_name} ({hd:.2f}); a paleta comum do build corrige parte")
        # grade de pixels da IA
        grid = None if fast else grid_scale(os.path.join(src_dir, n + ".png"), v["cw"], k)
        if grid:
            px, spread = grid
            if spread > GRID_SPREAD:
                flag(None, "aviso", f"pixels da IA irregulares entre quadros (variação {100 * spread:.0f}%)")
            elif ref_grid and abs(px / ref_grid[0] - 1) > GRID_TOL:
                flag(None, "aviso", f"pixel da IA {px / ref_grid[0]:.2f}x do tamanho em {ref_name}")
        report[n] = dict(frames=k, issues=issues, order=order, dups=sorted(dups), flags=flags,
                         grid_px=round(grid[0], 2) if grid else None)

        if fix and dups and not half_repeat:
            final = [i for i in range(k) if i not in dups]
            if reorder and order:
                final = [i for i in order if i in final]
            rewrite(src_dir, n, cells, v["cw"], final)
            report[n]["fixed"] = final

    contact_sheet(src_dir, data, report)
    with open(os.path.join(src_dir, "_conferencia.json"), "w") as fp:
        json.dump({n: {kk: vv for kk, vv in r.items() if kk != "flags"} for n, r in report.items()},
                  fp, ensure_ascii=False, indent=1)
    print_report(sprite_id, report, fix)
    return report


def rewrite(src_dir, n, cells, cw, order):
    """Reescreve a tira só com os quadros escolhidos, na ordem dada (um por célula)."""
    os.makedirs(os.path.join(src_dir, "originais"), exist_ok=True)
    path = os.path.join(src_dir, n + ".png")
    backup = os.path.join(src_dir, "originais", n + "_antes.png")
    if not os.path.exists(backup):
        shutil.copy(path, backup)
    h = Image.open(path).height
    sheet = Image.new("RGBA", (h * len(order), h), (0, 0, 0, 0))
    src = Image.open(backup).convert("RGBA")
    for slot, i in enumerate(order):
        c = cells[i]
        crop = src.crop((c["x0"], 0, c["x1"], h))
        sheet.alpha_composite(crop, (slot * h + (h - crop.width) // 2, 0))
    sheet.save(path)


def contact_sheet(src_dir, data, report):
    rows = list(data)
    size = 96
    cols = max(len(v["cells"]) for v in data.values())
    sheet = Image.new("RGB", (110 + cols * (size + 6), len(rows) * (size + 22) + 6), (40, 40, 46))
    dr = ImageDraw.Draw(sheet)
    for r, n in enumerate(rows):
        y = 6 + r * (size + 22)
        dr.text((6, y + size // 2), n, fill=(230, 230, 230))
        for i, c in enumerate(data[n]["cells"]):
            x = 110 + i * (size + 6)
            lv = report[n]["flags"].get(i, [])
            border = (220, 60, 60) if "erro" in lv else (230, 190, 60) if lv else (90, 90, 100)
            dr.rectangle([x - 2, y - 2, x + size + 1, y + size + 1], outline=border, width=2)
            im = Image.fromarray(c["rgba"])
            s = size / max(im.size)
            im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.NEAREST)
            bg = Image.new("RGBA", (size, size), (70, 70, 80, 255))
            bg.alpha_composite(im, ((size - im.width) // 2, size - im.height))
            sheet.paste(bg.convert("RGB"), (x, y))
            dr.text((x + 2, y + size + 4), str(i), fill=border if lv else (180, 180, 180))
    sheet.save(os.path.join(src_dir, "_conferencia.png"))


def print_report(sprite_id, report, fix):
    total = sum(1 for r in report.values() for i in r["issues"] if i["level"] == "erro")
    print(f"== {sprite_id}: {len(report)} animações, {total} erro(s)")
    for n, r in report.items():
        tag = "ok" if not r["issues"] else ""
        print(f"  {n} ({r['frames']} quadros) {tag}")
        for i in r["issues"]:
            print(f"    [{i['level']}] {i['msg']}")
        if r.get("fixed"):
            print("    -> corrigido (original em originais/)")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    fix = "--fix" in sys.argv
    ids = args or sorted(d for d in os.listdir(SRC) if os.path.isdir(os.path.join(SRC, d)))
    for sprite_id in ids:
        check(sprite_id, fix, "--reordenar" in sys.argv, "--rapido" in sys.argv)


if __name__ == "__main__":
    main()
