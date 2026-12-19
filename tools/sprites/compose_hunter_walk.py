"""Monta a caminhada da caçadora a partir da arte da IA (originais/walk_v3_ia.png).

A IA acertou as pernas mas errou o braço livre (vai e volta fora do ritmo) e o sobe-e-desce
do segundo passo. Aqui cada quadro final junta:
  - pernas (abaixo do cinto) de um quadro da IA, na ordem de um ciclo limpo;
  - tronco, cabeça e braços (acima do corte) de um de três quadros de referência:
    braço atrás (A), no meio (M) e à frente (B), num balanço regular A A M B B B M A.
O tronco é encaixado pela fivela do cinto de cada quadro de pernas, então o corte não aparece.

Uso: python3 tools/sprites/compose_hunter_walk.py   (depois rode build_sprites.py hunter)
"""
import os
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
SRC = os.path.join(ROOT, "art_source", "hunter", "originais", "walk_v3_ia.png")
OUT = os.path.join(ROOT, "art_source", "hunter", "walk.png")

N_SRC = 9                               # quadros na imagem da IA (o 5 é descartado)
LEGS = [0, 1, 2, 3, 5, 6, 7, 3]         # contato, desce, passa, sobe (x2); o 9 da IA vira o 4
UPPER = {"A": 0, "M": 2, "B": 6}        # braço atrás / meio / à frente
SWING = ["A", "A", "M", "B", "B", "B", "M", "A"]
CUT = 62                                # px abaixo da fivela onde o tronco termina


def buckle(cell):
    a = cell.astype(int)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    mx, mn = a[..., :3].max(2), a[..., :3].min(2)
    grey = (al > 200) & (mx - mn < 18) & (mx > 95) & (mx < 210)
    h = cell.shape[0]
    band = grey[int(h * 0.57):int(h * 0.71), int(cell.shape[1] * 0.4):int(cell.shape[1] * 0.67)]
    ys, xs = np.nonzero(band)
    return int(round(ys.mean())) + int(h * 0.57), int(round(xs.mean())) + int(cell.shape[1] * 0.4)


def main():
    im = np.array(Image.open(SRC).convert("RGBA"))
    h = im.shape[0]
    pitch = im.shape[1] / N_SRC
    cw = int(pitch)
    cells = [im[:, int(i * pitch):int(i * pitch) + cw] for i in range(N_SRC)]
    marks = [buckle(c) for c in cells]
    out = np.zeros((h, h * len(LEGS), 4), np.uint8)
    for k, (li, arm) in enumerate(zip(LEGS, SWING)):
        ui = UPPER[arm]
        ly, lx = marks[li]
        uy, ux = marks[ui]
        frame = np.zeros((h, cw, 4), np.uint8)
        cut_l = ly + CUT
        frame[cut_l:] = cells[li][cut_l:]
        dy, dx = ly - uy, lx - ux
        up = cells[ui][:uy + CUT]
        for y in range(up.shape[0]):
            ty = y + dy
            if 0 <= ty < cut_l:
                row = up[y]
                if dx >= 0:
                    frame[ty, dx:] = row[:cw - dx]
                else:
                    frame[ty, :cw + dx] = row[-dx:]
        x0 = k * h + (h - cw) // 2
        out[:, x0:x0 + cw] = frame
    Image.fromarray(out, "RGBA").save(OUT)
    print("walk.png:", len(LEGS), "quadros; fivelas", [marks[i][0] for i in LEGS])


if __name__ == "__main__":
    main()
