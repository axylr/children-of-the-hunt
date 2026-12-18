# Pacote de prompts de arte — Children of the Hunt

Tudo aqui segue o mesmo jeito que deu certo com a caçadora. Gere **uma animação por vez**,
sempre anexando as referências, e me mande os PNGs com o nome indicado
(ex.: `javali_de_musgo/walk.png`). O jogo pega sozinho cada folha que chegar.

## Referências que vão em TODO pedido
- **Imagem 1 = referência de identidade** do bicho/personagem (a imagem-mestra dele, depois de aprovada).
- **Imagem 2 = referência de estilo**: uma folha da caçadora (use `idle.png` ou `walk.png`). Ela trava a densidade de pixels, contorno e paleta.
- **Imagem 3 (opcional) = pose** (foto, boneco 3D ou desenho simples). Só pose, nunca estilo.

Primeiro peça a imagem-mestra (o bicho parado de perfil, sem animação). Aprovou? Ela vira a Imagem 1 das animações.

---

## BLOCO FIXO (cole no começo de todos os pedidos)

```
Pixel art sprite sheet for a 2D side-scrolling hunting game.

REFERENCES
- Image 1 is the MASTER design of this subject. Keep identity exactly: same shape, colors, markings, proportions. Do not redesign.
- Image 2 is the game's style reference (the huntress). Match its pixel density, 1 px dark outline (not pure black), shading style and earthy palette exactly. Same pixel size as Image 2.
- Image 3 (if attached) is a POSE reference only. Copy only the poses, never its style. Do not mirror.

FRAMING
- Pure side view (profile), subject FACING RIGHT.
- One single horizontal row of [N] frames, left to right in animation order.
- Every frame sits in its own SQUARE cell of the same size. The whole subject stays inside its cell, nothing crosses into the neighbouring cell.
- Same scale in every frame. Feet/paws on the same baseline in every frame (except airborne frames).
- Fully TRANSPARENT background PNG. No ground, no shadow, no scenery, no text, no numbers, no grid lines.

STYLE
- Clean pixel art, hard pixels, no anti-aliasing, no blur, no gradients, no noise.
- Light from the top-left.

SUBJECT
[descrição do sujeito]

ANIMATION
[bloco da animação]
```

---

## 1. Javali-de-musgo  → pasta `javali_de_musgo/`
Dia. Montaria quando domado. Ataque: investida curta com as presas.

**Sujeito**
```
Moss Boar: a stocky wild boar, dark brown bristly fur, thick patches of green moss and tiny ferns growing on its back and shoulders, two short ivory tusks, small dark eyes, short legs, hooves. Size relative to the huntress (Image 2): body about as long as she is tall, back reaching her waist. Calm but sturdy look.
```
| Arquivo | Quadros | Bloco da animação |
|---|---|---|
| `idle.png` | 6 | Idle loop: breathing, ears twitch, small snout sniff. Hooves do not move. |
| `walk.png` | 8 | Walk cycle loop, four legs alternating naturally (diagonal pairs). |
| `run.png` | 8 | Charge/run loop, head low, tusks forward, moss bouncing. One frame with all hooves off the ground. |
| `attack.png` | 6 | Tusk charge attack: 1-2 lowers head and scrapes hoof (anticipation), 3-4 lunges forward head-butting upwards with tusks, 5-6 recover. |
| `hurt.png` | 3 | Hit reaction: flinches back, eyes shut, then recovers. |
| `death.png` | 5 | Collapses onto its side, last frame lying still (no blood). Last frame holds. |

## 2. Lobo-da-névoa  → pasta `lobo_da_nevoa/`
Noite. Lutador quando domado. Ataque: bote com mordida.

**Sujeito**
```
Mist Wolf: a lean wolf with pale blue-grey fur that fades into wisps of mist at the tail, chest and paws, glowing pale yellow eyes, long snout, pointed ears, bushy misty tail. Size relative to the huntress: shoulder at her chest height. Mysterious, ghostly but natural.
```
| Arquivo | Quadros | Bloco da animação |
|---|---|---|
| `idle.png` | 6 | Idle loop: standing alert, breathing, tail mist drifting slowly. |
| `walk.png` | 8 | Prowling walk loop, head low. |
| `run.png` | 8 | Sprint loop, long strides, mist trailing behind. |
| `attack.png` | 6 | Pounce bite: 1-2 crouch and growl, 3-4 leaps forward jaws open, 5 bite, 6 lands. Keep inside the cell. |
| `hurt.png` | 3 | Yelps and recoils, then recovers. |
| `death.png` | 5 | Falls on its side and the mist fades, last frame lying still. |

## 3. Corvo-tempestade  → pasta `corvo_tempestade/`
Voa e se esconde nas nuvens. Suporte (rastreio e coleta). Ataque: rasante.

**Sujeito**
```
Storm Crow: a large raven with deep indigo-black feathers, blue-white electric highlights on the wing tips, small sparks crackling around its feathers, sharp yellow beak, glowing pale yellow eyes. Size relative to the huntress: about as big as her torso, wingspan wider than she is tall.
```
| Arquivo | Quadros | Bloco da animação |
|---|---|---|
| `idle.png` | 6 | Perched/standing on the ground, head tilts, feathers ruffle. |
| `fly.png` | 8 | Flying loop, full wing flap cycle (wings up, down, up), body level. |
| `dive.png` | 4 | Dive attack: wings fold back, body angled 45° down toward the right, talons forward. |
| `hurt.png` | 3 | Hit in the air: feathers burst, recoils, recovers. |
| `death.png` | 5 | Tumbles and falls, last frame lying on the ground, wings spread. |

## 4. Raposa-das-dunas  → pasta `raposa_das_dunas/`
Migratória (só aparece na volta a pé). Suporte com todas as funções.

**Sujeito**
```
Dune Fox: a slender fennec-like fox, sandy golden fur, very large ears, cream belly, big fluffy tail with a bright golden tip, dark amber eyes. Size relative to the huntress: back reaching her knee. Clever, playful look.
```
| Arquivo | Quadros | Bloco da animação |
|---|---|---|
| `idle.png` | 6 | Sitting/standing loop, ears rotate, tail swishes. |
| `walk.png` | 8 | Light trot loop. |
| `run.png` | 8 | Fast run loop, tail stretched back. |
| `attack.png` | 5 | Quick nip: crouch, small leap forward, bite, return. |
| `hurt.png` | 3 | Startled jump back, ears flat, recovers. |
| `death.png` | 5 | Lies down curled, last frame still. |

## 5. Filhotes
Não precisa de arte separada: o jogo encolhe o adulto. Se quiser filhotes próprios depois,
peça as mesmas animações com `cub version: rounder body, bigger head and eyes, short legs` e
salve em `<espécie>_filhote/`.

## 6. Chefe: Alce-rúnico  → pasta `alce_runico/`
Chefe da região. Golpes: investida e pisão (onda de choque azul).

**Sujeito**
```
Rune Moose (boss): a colossal moose, dark brown shaggy fur with a thick neck mane, enormous wide antlers carved with glowing cyan runes, cyan glowing eyes, heavy hooves. Size relative to the huntress: about 2.5 times her height at the shoulder. Ancient, majestic, dangerous.
```
Para o chefe, use células grandes e mantenha a mesma densidade de pixels da caçadora (ele fica maior porque É maior, não porque os pixels são maiores).
| Arquivo | Quadros | Bloco da animação |
|---|---|---|
| `idle.png` | 6 | Heavy breathing, runes pulse softly, head sways. |
| `walk.png` | 8 | Slow heavy walk loop. |
| `charge.png` | 8 | Charge loop: head lowered, antlers forward, fast gallop. |
| `stomp.png` | 7 | Rear up on hind legs (1-3), slam front hooves down (4), cyan runes flash (5), recover (6-7). |
| `hurt.png` | 3 | Shakes its head, recoils. |
| `death.png` | 6 | Kneels, collapses, runes fade out, last frame lying still. |

## 7. Xamã do acampamento  → pasta `xama/`
Dá as missões e a história.

**Sujeito**
```
Village Shaman: an old wise woman with grey braided hair, tanned wrinkled skin, a feathered headdress, a long robe of earthy brown and dark red with bone and bead necklaces, holding a tall wooden staff topped with a glowing pale blue crystal and feathers. Same height as the huntress, slightly hunched.
```
| Arquivo | Quadros | Bloco da animação |
|---|---|---|
| `idle.png` | 6 | Leaning on the staff, breathing, crystal glows softly. |
| `talk.png` | 6 | Talking: gestures with the free hand, head nods. |

## 8. Caçadora (o que falta)  → pasta `hunter/` (mesmo prompt de `prompt-spritesheet.md`)
| Arquivo | Quadros | Bloco da animação |
|---|---|---|
| `whistle.png` | 4 | Whistle: raises two fingers to her mouth, holds, lowers hand. Spear in the other hand. |
| `interact.png` | 4 | Crouches to pick something up from the ground and stands back up. |
| `ride.png` | 4 | Sitting astride (riding pose), legs apart, spear held upright, gentle bounce. |

---

## 9. Cenário em camadas (parallax)  → pasta `cenario/`
Aqui não é spritesheet: são faixas largas que se repetem lado a lado.

**Bloco fixo do cenário**
```
Pixel art background layer for a 2D side-scrolling game, same pixel density and earthy palette as Image 2. Seamless horizontally: the left edge must continue exactly into the right edge so it can tile. Wide panorama, 4:1 aspect ratio. Daytime lighting (the game tints it for night). [transparent?]
LAYER: [camada]
```
| Arquivo | Transparente? | Camada |
|---|---|---|
| `ceu.png` | não | Sky only: soft gradient blue sky with a few pixel clouds. |
| `montanhas.png` | sim (céu transparente) | Distant blue-grey mountain silhouettes, low detail, misty. |
| `floresta_longe.png` | sim | Far pine forest silhouettes, muted dark green, slightly bluish. |
| `floresta_perto.png` | sim | Near forest: tall pine trunks and bushes, darker greens, more detail. |
| `chao.png` | sim, só a faixa do chão | Ground strip: grass on top, dark earth below, small stones and roots. Seamless. |

Objetos soltos (fundo transparente, um por imagem, de perfil):
`moita.png` (moita grande onde as feras se escondem), `nuvem_sombra.png` (nuvem escura baixa onde o corvo se esconde),
`fogueira.png` (4 quadros de fogo em linha), `tenda.png` (tenda de estoque de couro), `totem.png` (totem/estandarte do acampamento).

## 10. Ícones do HUD  → pasta `icones/`
```
Pixel art inventory icon, 32x32 pixels, same style and palette as Image 2, 1 px dark outline, transparent background, centered, no text.
ITEM: [item]
```
Itens: Frutas · Carne crua · Talismã de osso · Couro de javali · Musgo macio · Presa · Presa ao luar · Pele de névoa · Tufo de pelo prateado · Pena negra · Pena de tempestade · Olho solar · Pelo de areia · Cauda dourada · coração (vida) · sol e lua (relógio) · pegada (rastro).

Dica: peça vários ícones de uma vez como "a 4x4 grid of separate icons", eu separo.

---

## Checklist antes de mandar
- PNG com fundo transparente.
- Uma tira por animação, células quadradas, o nome do arquivo igual ao da tabela.
- Sempre a mesma imagem-mestra como Imagem 1 e uma folha da caçadora como Imagem 2.
- Se trocar as pernas ou mudar o bicho, gere de novo 2 ou 3 vezes antes de corrigir.
