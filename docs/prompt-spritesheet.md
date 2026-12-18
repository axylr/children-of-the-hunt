# Prompt para gerar os spritesheets da caçadora (PixelLab, ChatGPT, Gemini etc.)

## Como usar
1. Gere primeiro **uma imagem-mestra**: a caçadora parada, de perfil, olhando para a direita, em 64x64. Escolha a melhor e use ela como **referência 1** em TODAS as gerações seguintes.
2. Gere **uma animação por vez** (não peça a folha inteira de uma vez: as IAs repetem poses e mudam a personagem).
3. Anexe as imagens nesta ordem: **Imagem 1 = imagem-mestra** (identidade), **Imagem 2 = uma folha já aprovada** (estilo e escala), **Imagem 3 (opcional) = referência de pose** (boneco 3D/manequim funciona melhor que pixel art).
4. Troque só o bloco `ANIMAÇÃO` do prompt. O resto fica igual sempre.
5. Se errar perna/braço trocado, gere de novo 2 ou 3 vezes antes de pedir correção (é mais rápido).
6. No PixelLab: crie a personagem a partir da imagem-mestra (vista lateral/"side"), use "Animate with text" com a ação em inglês e o número de quadros, tamanho 64x64. Os prompts curtos de ação estão na tabela no fim.

---

## PROMPT PRINCIPAL (copiar e colar)

```
Create a pixel art sprite sheet for a 2D side-scrolling game.

REFERENCES
- Image 1 is the MASTER CHARACTER. Keep her identity exactly: same face, hair, outfit, colors, proportions, outline and shading. Do not redesign anything.
- Image 2 is an approved sheet. Match its pixel density, scale, outline thickness and palette exactly.
- Image 3 (if attached) is a POSE reference only. Copy only the poses, never its style. Do not mirror the poses.

CHARACTER
Young female huntress, red/ginger hair, green hood, short blue-grey cape, earthy brown leather tunic, belt with a small pouch, dark boots, carries a long wooden spear with a stone/metal tip. Chibi-ish but not cartoonish, around 3 heads tall.

VIEW AND FRAMING
- Pure side view (profile), character always FACING RIGHT.
- Every frame is a 64x64 pixel cell. Character about 48 pixels tall, horizontally centered in the cell.
- Feet always on the same baseline: 4 pixels above the bottom of the cell (except airborne frames).
- The whole character AND the spear must fit inside its own cell. Nothing may cross into a neighbouring cell. If the spear is long, shorten the pose, do not cross the cell border.
- Same scale and same proportions in every frame.

STYLE
- Clean pixel art, hard pixels, no anti-aliasing, no blur, no gradients, no dithering noise.
- 1 pixel dark outline (not pure black), limited palette of max 24 colors, the same colors as Image 1.
- Light comes from the top-left in every frame.

LAYOUT AND OUTPUT
- One single horizontal row of [N] frames, left to right, in animation order, no gaps, no borders, no grid lines, no numbers, no text.
- Fully TRANSPARENT background (PNG). No ground, no shadow, no scenery, no effects outside the cell.
- Loop: the last frame must flow smoothly into the first (for looping animations).

ANIMATION
[colar aqui o bloco da animação]
```

---

## BLOCOS DE ANIMAÇÃO (troque o [N] pelo número indicado)

**Parado (idle) - 6 quadros, loop**
```
Idle breathing loop, 6 frames. She stands relaxed holding the spear upright in the front hand. Subtle chest rise, hair and cape sway gently. Feet do not move.
```

**Andar (walk) - 8 quadros, loop**
```
Walk cycle, 8 frames: contact, down, passing, up, then the same with the other leg. Spear held diagonally, cape moves slightly. Legs must alternate correctly: the leg in front in frame 1 is behind in frame 5. Do not swap legs randomly.
```

**Correr (run) - 8 quadros, loop**
```
Run cycle, 8 frames, leaning forward, longer strides, one frame with both feet off the ground. Cape and hair flow backwards. Spear held low and forward with both hands. Keep the same baseline for the contact frames.
```

**Ataque com lança (estocada) - 6 quadros**
```
Spear thrust attack, 6 frames: 1 ready stance, 2 pull back (anticipation), 3 fast thrust forward, 4 full extension (spear tip near the right edge of the cell but INSIDE it), 5 hold, 6 return to ready. Feet stay planted.
```

**Pulo (jump) - 6 quadros**
```
Jump, 6 frames: 1 crouch (anticipation), 2 take-off, 3 rising (knees up, cape down), 4 apex, 5 falling (cape up), 6 landing crouch. Feet on the baseline only in frames 1, 2 and 6.
```

**Esquiva (dodge) - 5 quadros**
```
Quick dodge dash backwards/forwards, 5 frames: 1 lean, 2-3 low fast slide with the body very low and tilted, cape trailing, 4 recover, 5 back to stance. Keep everything inside the cell.
```

**Levar dano (hurt) - 3 quadros**
```
Hit reaction, 3 frames: recoil backwards, eyes closed, spear loosened, then recover. No blood, no effects.
```

**Desmaio (faint) - 6 quadros, não repete**
```
Faint/knocked out, 6 frames: stagger, knees bend, falls to the ground, last frame lying on her side, spear on the ground beside her. Last frame holds.
```

**Assoviar (whistle) - 4 quadros**
```
Whistle to call her mount, 4 frames: raises two fingers to her mouth, small head tilt, holds, lowers hand. Spear held in the other hand.
```

**Interagir/pegar (interact) - 4 quadros**
```
Crouch to pick something up from the ground, 4 frames, then stand back up.
```

---

## PROMPT DE CORREÇÃO (quando uma folha sair torta)

```
Normalize this sprite sheet: keep all poses exactly, but make the character identical to Image 1 in every frame (same size, same proportions, same colors), put all feet on the same baseline, center each frame in its 64x64 cell, remove any part that crosses into a neighbouring cell, and make the background fully transparent. No anti-aliasing.
```

## Ações curtas para o PixelLab ("Animate with text")
| Animação | Ação (texto) | Quadros |
|---|---|---|
| Parado | breathing idle, holding spear upright | 6 |
| Andar | walking | 8 |
| Correr | running, leaning forward, cape flowing | 8 |
| Estocada | spear thrust attack | 6 |
| Pulo | jumping | 6 |
| Esquiva | quick low dodge dash | 5 |
| Dano | taking a hit, recoil | 3 |
| Desmaio | fainting, falling to the ground | 6 |
| Assovio | whistling with fingers | 4 |
| Interagir | crouching to pick up item | 4 |

## Checklist antes de me mandar
- PNG com fundo transparente (não JPEG).
- Todas as folhas com células 64x64 e a mesma escala.
- Uma linha por animação; o nome do arquivo diz qual é (ex.: `cacadora_correr_8.png`).
- Se alguma vier com fundo branco ou pequenas falhas, pode mandar assim mesmo que eu limpo.
