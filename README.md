# Children of the Hunt

Jogo de caça em 2D, side-scroller horizontal de linha contínua, feito em **Godot 4.6**.
O caçador sai do acampamento, rastreia sinais no cenário vivo, encontra bestas e decide
entre **abater** ou **domesticar**. Cada região termina numa fronteira guardada por uma
besta mágica; derrotá-la abre a próxima região.

O jogo é **multiplataforma com foco mobile-first**: pensado para celular em paisagem,
mas roda também no PC (teclado, mouse e controle).

O documento de design completo está em [`docs/game-design.pdf`](docs/game-design.pdf).
Para IAs e colaboradores: leia [`AGENTS.md`](AGENTS.md) (estrutura, convenções, testes).

## Como abrir

1. Instale o [Godot 4.6](https://godotengine.org/download) (versão padrão, sem .NET).
2. No Godot, clique em **Importar**, escolha a pasta do projeto e abra o `project.godot`.
3. Aperte **F5** para rodar. O jogo abre na tela inicial (`scenes/ui/title_screen.tscn`);
   a cena do jogo é `scenes/main/main.tscn` (F6 nela pula a tela inicial).

## Tela inicial, pausa e configurações

- **Tela inicial** (provisória): Continuar, Novo jogo (pede confirmação se houver save) e
  Configurações.
- **Pausa**: botão "II" no canto superior direito (ou Esc/P): Continuar, Configurações e Tela
  inicial.
- **Configurações** (salvas em `user://settings.cfg`, autoload `Settings`):
  - *Sistema*: mostrar FPS, botão DEV, controles de toque, restaurar padrões.
  - *Vídeo*: qualidade gráfica (camadas de fundo e efeitos), distância de cálculo (moitas,
    nuvens, feras e rastros longe do caçador param de ser processados), limite de feras ativas,
    limite de rastros e limite de FPS.
  - *Sons*: volumes dos canais Música, Ambiente, Esconderijos, Sistema e Monstros (buses de
    áudio). Os sons definitivos chegam no passo 4; "Testar" toca um bipe no canal.
  - *Controles*: setas ou joystick; com joystick, pulo pelo joystick (empurrar para cima) ou
    pelo botão "Pular", perto da esquiva.
- **Pulo**: no ar, golpes rasteiros de feras terrestres e o pisão do chefe não acertam.

## Salvamento

- **Fogueira** do acampamento: salva quando você quiser.
- **Automático**: o jogo salva sozinho toda vez que você volta ao acampamento (a pé ou de
  montaria).
- Ao abrir, o jogo continua do último save. Na versão web o save fica no navegador.

## Painel de desenvolvedor

Botão **DEV** no topo da tela (ou **F1**). Serve para testar sem depender da sorte:

- **Roleta e chances**: forçar a roleta para sempre agressiva ou sempre passiva, filhote sempre,
  anomalia sempre ou nunca.
- **Criar feras** de cada espécie ao seu lado (agressiva, passiva ou filhote), **domar na hora**
  (vira seu companheiro) e **adotar filhote**.
- **Feras no cenário**: forçar a fuga da mais próxima (para testar rastros), eliminar todas,
  encher as moitas, criar nuvem com sombra, forçar emboscada da volta a pé.
- **Caçador**: modo deus, curar, desmaiar, assoviar, remover companheiro.
- **Teletransporte**, **tempo** (parar o relógio, +1 hora, pular para dia/noite, +1 dia),
  **itens**, **filhote** (+1 dia alimentado, virar pet agora, perder), **chefe** (recriar,
  deixar com 10% de vida, derrotar), **missões** e **salvamento** (salvar, carregar, apagar).

Para o jogo final, desligue `enabled` no nó `DevPanel` da cena principal. As opções ficam em
`Game.debug_*` (`scripts/autoload/game.gd`) e também servem para scripts de teste.

## Controles

| Ação | PC (teclado) | Controle | Toque |
|---|---|---|---|
| Andar | A / D ou ← / → | D-pad ou analógico | Botões `<` e `>` |
| Correr | Shift | RB | Botão "Correr" |
| Interagir | E | Y | Botão "Usar" |
| Atacar | J ou Espaço | X | Botão "Atacar" |
| Esquivar (imune por um instante) | K ou Ctrl | A | Botão "Esquivar" |
| Pular | W ou ↑ | LB | Botão "Pular" ou joystick para cima |
| Pausar | Esc ou P | Start | Botão "II" |
| Assoviar (montaria) | Q | B | Botão "Assoviar" |
| Beber Poção de cura | R | Back/Select | Botão "Poção" |
| Mostrar/esconder botões de toque | F2 | | |
| Painel de desenvolvedor | F1 | | Botão "DEV" |

Os botões de toque aparecem sozinhos em celular e tablet. No PC dá para ligá-los com **F2**
e testar com o mouse (o projeto emula toque a partir do mouse). "Assoviar" chama a
montaria (veja "Doma e companheiros").

## Acampamento, clima e temporadas

- **Tenda de estoque**: guarde o que está na bolsa (ela tem limite, mostrado no canto) e melhore
  a tenda com materiais da região para carregar e guardar mais.
- **Mesa de alquimia**: Poção de cura (beba no botão "Poção") e elixires de força, velocidade,
  defesa e proteção do clima.
- **Ala de troféus**: exponha troféus raros (o chifre do chefe, espólios de anomalias e domas).
- **Mural de contratos**: três caçadas/domas por dia; as feras da temporada pagam mais (★).
- **Clima** muda a cada período (chuva, tempestade, ventania) e fortalece feras do elemento certo.
- **Temporadas**: Brotação, Sol alto, Folhas caídas e Geada, 7 dias cada.

## Como jogar o protótipo de caça

- **Moitas que se mexem** escondem um Javali-de-musgo. Chegue perto e use "Usar" (vasculhar)
  ou ataque a moita para revelar. Moitas paradas com frutinhas vermelhas dão **Frutas**.
- **Sombras nas nuvens** escondem um Corvo-tempestade. Fique embaixo um pouco e a roleta decide:
  ele mergulha para atacar, ou fica observando e só desce se você atrair com comida.
- **Roleta de comportamento**: toda criatura revelada mostra `!` (agressiva, ataca você) ou
  `?` (passiva, foge ou revida só se for atacada primeiro).
- **Abater** (Atacar) dá couro, presas e penas. **Domesticar** (Usar com comida numa criatura
  passiva) enche os corações e dá itens que o abate nunca dá, como o Musgo macio.
- **Fuga e rastreamento**: criaturas feridas podem fugir. Elas deixam rastros com o ícone de
  lupa e seta; examine para ver a espécie e a direção, e siga até a moita ou nuvem onde ela se
  escondeu de novo (com a vida que tinha).
- **Vida**: se desmaiar, você acorda no acampamento. Ficar no acampamento cura.
- Novos encontros aparecem fora da tela com o tempo.

## Primeira região (passo 3)

- **Acampamento**: a **Tenda de estoque** mostra o inventário; a **Fogueira** salva o jogo
  (ponto de save territorial) e deixa descansar até o amanhecer ou o anoitecer; o **Xamã**
  conta a situação da história e dá missões procedurais leves (abater, domesticar ou trazer
  materiais). Cada missão rende um **Talismã de osso** (+15 de vida máxima, até 3): a
  progressão é por itens, sem níveis. O jogo salvo carrega sozinho ao abrir.
- **Dia e noite**: um dia inteiro dura 6 minutos, com relógio na tela. De dia aparecem
  Javalis-de-musgo; de noite, Lobos-da-névoa. Raramente uma fera aparece fora do seu período
  (com um brilho dourado) e dá um espólio raro.
- **Besta mágica da fronteira**: o **Alce-rúnico** dorme no fim da região. Ele faz investidas
  (pisca vermelho e dispara) e pisões rúnicos (empina; saia do círculo). Golpes enquanto ele se
  recupera causam mais dano. Se você fugir, ele volta ao lugar e se cura. Derrotá-lo dá o troféu
  Chifre rúnico e abre a passagem para a próxima região.
- **Volta a pé**: depois de passar da metade da região, voltar andando traz emboscadas
  frequentes, inclusive a Raposa-das-dunas, uma fera migratória de outra região que só aparece
  nesse trajeto.

## Doma e companheiros

Cada espécie tem sua forma de doma e um tipo (veja a seção 15 do documento de design):

| Espécie | Doma com | Tipo |
|---|---|---|
| Javali-de-musgo | Frutas | Montaria |
| Lobo-da-névoa | Carne crua | Lutador |
| Corvo-tempestade | Carinho | Suporte (rastreio, coleta) |
| Raposa-das-dunas | Frutas | Suporte (isca, coleta, rastreio, carga) |

- A **última fera domada** vira sua companheira. Suporte e Lutador seguem você.
- **Assoviar** (Q ou o botão "Assoviar") só funciona se a última fera domada for **Montaria**:
  ela chega correndo e leva você de volta ao acampamento, sem as emboscadas da volta a pé.
- **Suporte** coleta frutas das moitas, fareja feras escondidas (seta amarela) ou serve de
  isca, atraindo a fera de uma moita próxima. "Carga" ainda não tem efeito.
- **Lutador** ataca feras agressivas e o chefe perto de você.
- **Filhote** (chance pequena ao revelar uma fera): adote, alimente-o uma vez por período (dia
  ou noite) com o alimento da espécie e proteja-o. Ele foge se ficar com fome e é perdido se
  você desmaiar ou se a vida dele acabar. Depois de 7 dias vira **pet definitivo**, que mora na
  vila e caça com você.

As espécies ficam em `resources/creatures/*.tres` e podem ser ajustadas no Inspetor do Godot
(vida, velocidade, dano, chances da roleta, comida para domesticar, espólios).

## Configuração mobile-first

- Resolução base 1280×720, modo de stretch `canvas_items` com aspecto `expand`
  (telas mais largas mostram mais cenário dos lados, sem barras pretas).
- Orientação em paisagem com sensor (`sensor_landscape`): gira entre as duas paisagens.
- Renderizador **Compatibility** (OpenGL), o mais leve e compatível com celulares e Web.
- Filtro de textura `nearest`, pronto para pixel art.
- Botões de toque com multitoque (andar e atacar ao mesmo tempo).

## Estrutura de pastas

```
assets/            Arte, áudio, fontes e UI (já tem as animações da caçadora)
art_source/        Arte original (não entra no jogo)
docs/              Documento de design
scenes/
  main/            Cena principal (monta tudo)
  player/          Caçador
  world/           Regiões do mundo
  ui/              Controles de toque e interface
scripts/
  autoload/        Estado global (autoload "Game")
  camera/          Câmera side-scroller
  camp/            Acampamento: Xamã, fogueira, tenda de estoque
  companions/      Feras domadas: seguidores, montaria, filhote e pets
  hunt/            Loop de caça: criaturas, moitas, nuvens, rastros, roleta, chefe
  main/ player/ world/ ui/
resources/
  creatures/       Fichas das espécies (.tres)
tools/             Scripts de manutenção (ex.: recriar o mapa de entradas)
```

### Peças principais

- **`Region`** (`scripts/world/region.gd`): um trecho da linha horizontal. Acampamento no
  começo (x = 0), fronteira da besta mágica no fim (x = `width`), chão em y = 0. O fundo
  em parallax é gerado com formas simples até a arte final chegar.
- **`Hunter`** (`scripts/player/hunter.gd`): anda e corre para os lados, sem pulo,
  porque o jogo não tem foco em verticalidade.
- **`SideScrollCamera`** (`scripts/camera/side_scroll_camera.gd`): segue o caçador só no
  eixo X, com altura fixa e um avanço (look-ahead) para o lado em que ele olha.
- **`TouchActionButton`** (`scripts/ui/touch_button.gd`): botão de toque que aperta uma
  ação do InputMap. Serve para qualquer ação nova.
- **`Game`** (`scripts/autoload/game.gd`): estado global: botões de toque, inventário e
  avisos na tela.
- **`HuntDirector`** (`scripts/hunt/hunt_director.gd`): espalha moitas e nuvens, gira a
  roleta de comportamento, cria rastros de fuga e repõe encontros.
- **`Creature`** (`scripts/hunt/creature.gd`): estados revelada, agressiva, passiva, em fuga,
  domesticada e abatida.

## Testar no celular

O jeito mais rápido é a versão Web: em **Projeto → Exportar**, use a predefinição "Web"
(já incluída em `export_presets.cfg`, sem threads, para funcionar em qualquer hospedagem)
e abra o `index.html` gerado num servidor. Os botões de toque aparecem sozinhos.
Para hospedagens com limite de tamanho por arquivo, rode depois
`python3 tools/web_postprocess.py builds/web` (divide o `.wasm` e embute o `.pck`).

## Exportar

Instale os *export templates* do Godot 4.6 (Editor → Gerenciar Modelos de Exportação) e
crie as predefinições em **Projeto → Exportar**:

- **Android**: precisa do Android SDK e do JDK 17 configurados no editor.
- **Windows / Linux / macOS**: funcionam direto.
- **Web**: funciona com o renderizador Compatibility já configurado.

## Plano

1. **Repositório + base do projeto** ✅: estrutura, configuração mobile,
   cena principal com câmera side-scroller, controles de toque.
2. **Protótipo do loop de caça com formas simples** ✅: moitas que se mexem e sombras nas
   nuvens revelando criaturas, roleta de comportamento (agressiva ou passiva/fugitiva),
   combate básico, domesticação com comida e drops diferentes para cada caminho,
   rastreamento de monstros em fuga.
3. **Primeira região completa** ✅: acampamento com tendas e Xamã, besta mágica da
   fronteira, retorno a pé ou por montaria, ciclo de dia e noite.
4. **Arte e som**: trocar as formas provisórias pela arte e pelos sons do projeto.

Sistemas do documento que ficam para depois do passo 3: clima e bônus elementais,
crafting de poções, troféus e evolução visual do acampamento, calendário com temporadas
e mural de contratos.
