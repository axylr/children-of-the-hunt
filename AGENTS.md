# Guia para IAs e colaboradores — Children of the Hunt

Leia este arquivo antes de mexer no projeto. Ele diz **no que** e **como** estamos trabalhando.
O README é para jogar e abrir o projeto; o design completo está em `docs/game-design.pdf`
(seções 1–14 originais; 15 em diante são as revisões, e a seção 19 é o estado atual).

## O jogo
Jogo de caça 2D side-scroller de linha contínua (horizontal), **mobile-first** (celular em
paisagem), também no PC. O caçador sai do acampamento, revela feras em moitas e nuvens, decide
entre abater ou domesticar, segue rastros de feras em fuga e enfrenta a besta mágica que guarda a
fronteira de cada região. Fale com o dono do projeto (Axyl) em **português**.

## Stack
- Godot **4.6**, GDScript, renderizador Compatibility, 1280x720 (`canvas_items` + `expand`),
  orientação paisagem com sensor, filtro `nearest`.
- A caçadora já usa pixel art animada (`scripts/player/hunter_sprite.gd`, folhas em `assets/sprites/hunter/`). O resto da arte ainda é desenhada em código (`_draw`); sprites e sons entram aos poucos na etapa 4.
- Arte nova da caçadora: coloque a tira original (fundo transparente, um quadro por célula) em `art_source/hunter/<animação>.png` e rode `python3 tools/sprites/build_hunter_sprites.py`. Ele alinha pés e escala e regera as folhas. Se a célula/âncora impressa mudar, atualize as constantes em `hunter_sprite.gd`. `art_source/` tem `.gdignore` (não entra no jogo). O prompt usado para gerar a arte está em `docs/prompt-spritesheet.md`.
- Sem addons. Sem C#.

## Estrutura
```
project.godot            autoloads Settings e Game; cena inicial = tela de título
scenes/main/main.tscn    monta o jogo: Region, DayNight, Camp, Hunt, Companions, Hunter,
                         Camera, TouchControls, HUD, DevPanel, PauseMenu
scenes/ui/               title_screen.tscn, touch_controls.tscn
scripts/autoload/        settings.gd (configurações), game.gd (estado, inventário, relógio,
                         missões, doma/filhote/pets, salvamento, opções debug_*)
scripts/hunt/            creature.gd (estados e desenho das feras), creature_species.gd (ficha),
                         hunt_director.gd (roleta, spawns, fuga, volta a pé, chefe, culling),
                         hiding_bush.gd, cloud_shadow.gd, track_clue.gd, boss_beast.gd, floating_fx.gd
scripts/camp/            shaman.gd (missões), campfire.gd (salvar/descansar), stock_tent.gd
scripts/companions/      follower.gd (suporte/lutador/pet/filhote), mount_ride.gd, companion_manager.gd
scripts/player/hunter.gd andar, correr, pular, esquivar, atacar, interagir, vida, montaria
scripts/ui/              hud.gd (+ diálogos), dev_panel.gd, pause_menu.gd, settings_menu.gd,
                         ui_kit.gd, touch_button.gd, virtual_joystick.gd, title_screen.gd
scripts/world/           region.gd (chão, parallax, fronteira), day_night.gd
resources/creatures/     fichas .tres (geradas por tools/make_species.gd)
tools/                   setup_input_map.gd, make_species.gd, web_postprocess.py,
                         design_doc/build_design_doc.py
docs/                    game-design.pdf (gerado), game-design-original.pdf (não editar)
```

## Convenções
- Código e comentários em português; nomes de identificadores em inglês.
- Interação: nós no grupo `interactable` implementam `can_interact(hunter)`, `interact_prompt()`,
  `interact(hunter)` e `interact_position()`. Golpes: grupo `hittable` com `can_be_hit()` e
  `take_hit(dano, atacante)`. O caçador escolhe o mais perto no eixo X.
- Estado global só no autoload `Game`; configurações só em `Settings`. UI de menus com `UiKit`.
- Espécies novas: adicione em `tools/make_species.gd`, rode-o e ligue a ficha no nó `Hunt` da
  cena principal (`ground_species`, `sky_species` ou `migratory_species`).
- Ações de entrada novas: `tools/setup_input_map.gd` (e um botão em `touch_controls.tscn`).
- Botões de toque têm pelo menos ~48 px; teste sempre com os controles de toque visíveis (F2).
- Painel DEV e `Game.debug_*` são para testes; desligue `DevPanel.enabled` na versão final.

## Como testar sem o editor
```bash
G=/caminho/Godot_v4.6-stable_linux.x86_64
$G --headless --path . --import                         # erros de script
timeout 60 $G --headless --path . res://scenes/main/main.tscn --quit-after 300
```
Testes de comportamento: um script `extends SceneTree` (fora do repositório) que abre
`res://scenes/main/main.tscn` e age por número de frame (`Engine.max_fps = 60`). Não use nomes de
classe do projeto nele (compila antes dos autoloads); use números de enum e grupos. Force a sorte
com `Game.debug_*` e `HuntDirector.reveal_creature(...)`. Capturas: `xvfb-run` com
`--rendering-driver opengl3` e `get_viewport().get_texture().get_image().save_png(...)`.
Apague `user://save.json` e `user://settings.cfg` antes de testar.

## Versão Web (teste no celular)
Predefinição "Web" já existe (sem threads). Depois de exportar para `builds/web/`, rode
`python3 tools/web_postprocess.py builds/web` (divide o `.wasm` e embute o `.pck` para
hospedagens com limite por arquivo).

## Documento de design
Não edite o PDF à mão. Edite as seções em `tools/design_doc/build_design_doc.py` e rode
`python3 tools/design_doc/build_design_doc.py`; ele junta `docs/game-design-original.pdf` com o
apêndice. Atualize a seção 19 (estado do desenvolvimento) e este arquivo a cada etapa.

## Plano
Concluído: base, loop de caça, primeira região, doma (montaria/suporte/lutador/pet), esquiva e
pulo, menus e configurações, salvamento, painel DEV.
Próximo: arte e som (etapa 4) e os sistemas pendentes listados na seção 19 do documento.
