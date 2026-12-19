# Guia para IAs e colaboradores — Children of the Hunt

Leia este arquivo antes de mexer no projeto. Ele diz **no que** e **como** estamos trabalhando.
O README é para jogar e abrir o projeto; o design completo está em `docs/game-design.pdf`
(seções 1–14 originais; 15 em diante são as revisões; a seção 19 é o estado atual e as seções
20–22 descrevem clima/temporadas, acampamento e arte/som como estão no jogo).

## O jogo
Jogo de caça 2D side-scroller de linha contínua (horizontal), **mobile-first** (celular em
paisagem), também no PC. O caçador sai do acampamento, revela feras em moitas e nuvens, decide
entre abater ou domesticar, segue rastros de feras em fuga e enfrenta a besta mágica que guarda a
fronteira de cada região. Fale com o dono do projeto (Axyl) em **português**.

## Stack
- Godot **4.6**, GDScript, renderizador Compatibility, 1280x720 (`canvas_items` + `expand`),
  orientação paisagem com sensor, filtro `nearest`.
- Arte: `SpriteActor` (`scripts/visual/sprite_actor.gd`) carrega `assets/sprites/<id>/frames.tres`.
  A caçadora (`hunter`) já tem arte; criaturas (id = nome do .tres, ex. `javali_de_musgo`, ou
  `CreatureSpecies.sprite_id`), chefe (`alce_runico`) e xamã (`xama`) trocam o desenho provisório
  pela arte sozinhos quando a pasta existir. Animações que faltam caem numa parecida (`FALLBACK`).
- Arte nova: tiras originais (fundo transparente, um quadro por célula) em
  `art_source/<id>/<animação>.png` e `python3 tools/sprites/build_sprites.py <id>`; gera as folhas
  alinhadas e o `frames.tres`. Ajustes opcionais em `art_source/<id>/config.json` (escala, fps,
  repetição). `art_source/` tem `.gdignore`. Antes de montar, confira as tiras com
  `python3 tools/sprites/check_sprites.py <id>` (quadros repetidos, saltos fora do ciclo, cortes,
  escala, cores e grade de pixel; prancha em `art_source/<id>/_conferencia.png`; `--fix` tira
  repetidos; grade precisa de `pip install proper-pixel-art`, `--rapido` pula). Prompts: `docs/prompts-arte.md` e
  `docs/prompt-spritesheet.md`. Nomes de animação: idle, walk, run, attack, hurt, death/faint, celebrate,
  jump, dodge, fly, dive, charge, stomp, talk, whistle, interact, ride. Variações: `<animação>_N.png`
  (ex.: `idle_2.png`); a parada base alterna sozinha com as variações (`variation_chance`, 35% por ciclo).
- Som: autoload `Sound`. `Sound.play("evento", posição, id_da_espécie)`; arquivos em
  `assets/audio/sfx/<evento>[_N].ogg|wav` (ou `<id_espécie>_<evento>`), música em
  `assets/audio/music/` (dia, noite, chefe), ambiente em `assets/audio/ambience/`
  (floresta_dia, floresta_noite). Lista de eventos em `Sound.EVENTS`. Sem arquivo = mudo
  (painel DEV liga bipes provisórios).
- Sem addons. Sem C#.

## Estrutura
```
project.godot            autoloads Settings, Game, Sound, Weather, Camp; cena inicial = tela de título
scenes/main/main.tscn    monta o jogo: Region, DayNight, Camp, Hunt, Companions, Hunter,
                         Camera, TouchControls, HUD, DevPanel, PauseMenu
scenes/ui/               title_screen.tscn, touch_controls.tscn
scripts/autoload/        settings.gd (configurações), game.gd (estado, inventário/bolsa, relógio,
                         calendário e temporadas, missões, doma/filhote/pets, salvamento, debug_*),
                         sound.gd (efeitos, música, ambiente), weather.gd (clima e elementos),
                         camp.gd (estoque, tenda, alquimia/buffs, troféus, mural de contratos)
scripts/hunt/            creature.gd (estados e desenho das feras), creature_species.gd (ficha),
                         hunt_director.gd (roleta, spawns, fuga, volta a pé, chefe, culling),
                         hiding_bush.gd, cloud_shadow.gd, track_clue.gd, boss_beast.gd, floating_fx.gd
scripts/camp/            shaman.gd (missões), campfire.gd (salvar/descansar), stock_tent.gd,
                         alchemy_table.gd, trophy_hall.gd, contract_board.gd (só menus; regras em Camp)
scripts/visual/          sprite_actor.gd (pixel art por id)
scripts/companions/      follower.gd (suporte/lutador/pet/filhote), mount_ride.gd, companion_manager.gd
scripts/player/hunter.gd andar, correr, pular, esquivar, atacar, interagir, vida, montaria
scripts/ui/              hud.gd (+ diálogos), dev_panel.gd, pause_menu.gd, settings_menu.gd,
                         ui_kit.gd, touch_button.gd, virtual_joystick.gd, title_screen.gd
scripts/world/           region.gd (chão, parallax, fronteira, climas regionais), day_night.gd,
                         weather_fx.gd (chuva/vento/areia na tela)
resources/creatures/     fichas .tres (geradas por tools/make_species.gd)
tools/                   setup_input_map.gd, make_species.gd, web_postprocess.py,
                         design_doc/build_design_doc.py, sprites/build_sprites.py
art_source/              arte original das IAs (não entra no jogo)
assets/sprites/<id>/     folhas geradas + frames.tres;  assets/audio/{sfx,music,ambience}/
docs/                    game-design.pdf (gerado), game-design-original.pdf (não editar)
```

## Convenções
- Código e comentários em português; nomes de identificadores em inglês.
- Interação: nós no grupo `interactable` implementam `can_interact(hunter)`, `interact_prompt()`,
  `interact(hunter)` e `interact_position()`. Golpes: grupo `hittable` com `can_be_hit()` e
  `take_hit(dano, atacante)`. O caçador escolhe o mais perto no eixo X.
- Estado global nos autoloads: `Game` (jogo), `Camp` (acampamento), `Weather` (clima);
  configurações só em `Settings`. Autoload novo com estado salvo: `save_data()`/`load_data()`/
  `reset()` chamados por `Game.save_game/load_game/new_game`. UI de menus com `UiKit`.
- Itens entram por `Game.add_item(s)` (respeita a bolsa; Frutas e talismãs não contam).
- Feras: velocidade por `_speed()` e dano por `_damage_mult()` (clima e buffs), nunca
  `species.speed` direto. Espécie nova precisa de `element` e `peak_seasons`.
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
Check-up completo (88 verificações de todas as mecânicas, ~2 min):
`$G --headless --path . -s res://tools/tests/checkup.gd` (deve terminar em "88 de 88 passaram";
acrescente verificações ao mexer numa mecânica). `tools/tests/dev_buttons.gd` aperta todos os botões
do painel DEV procurando erros.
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
pulo, menus e configurações, salvamento, painel DEV, caçadora em pixel art, sistemas de sprite e
som, clima/elementos, temporadas, mural de contratos, alquimia, troféus, bolsa/estoque/tenda.
Próximo: receber a arte e os sons do Axyl (pacote em docs/prompts-arte.md), equilibrar números e
a segunda região. Pendências na seção 19 do documento.
