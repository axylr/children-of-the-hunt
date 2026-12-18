"""Gera o documento de design: as 6 páginas originais (docs/game-design-original.pdf)
mais o apêndice com as seções novas (15 em diante), no mesmo estilo.

Uso: python3 tools/design_doc/build_design_doc.py
Saída: docs/game-design.pdf

Para mudar o design, edite as listas de seções abaixo e rode de novo.
"""
import os
import sys
from reportlab.lib.pagesizes import A4
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, ListFlowable, ListItem, KeepTogether
from reportlab.lib.styles import ParagraphStyle
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.fonts import addMapping
from pypdf import PdfReader, PdfWriter

F = "/usr/share/fonts/truetype/liberation/"
pdfmetrics.registerFont(TTFont("Lib", F + "LiberationSans-Regular.ttf"))
pdfmetrics.registerFont(TTFont("Lib-B", F + "LiberationSans-Bold.ttf"))
pdfmetrics.registerFont(TTFont("Lib-I", F + "LiberationSans-Italic.ttf"))
pdfmetrics.registerFont(TTFont("Lib-BI", F + "LiberationSans-BoldItalic.ttf"))
addMapping("Lib", 0, 0, "Lib"); addMapping("Lib", 1, 0, "Lib-B"); addMapping("Lib", 0, 1, "Lib-I"); addMapping("Lib", 1, 1, "Lib-BI")

h = ParagraphStyle("h", fontName="Lib", fontSize=20, leading=26, spaceBefore=6, spaceAfter=10)
p = ParagraphStyle("p", fontName="Lib", fontSize=11, leading=15)
note = ParagraphStyle("n", fontName="Lib-I", fontSize=10, leading=14, textColor="#444444", spaceAfter=8)

def bullets(items):
    return ListFlowable([ListItem(Paragraph(it, p), leftIndent=18) for it in items], bulletType="bullet",
                        start="\u25cf", leftIndent=18, bulletFontName="Lib", bulletFontSize=7, bulletOffsetY=-2)

h.keepWithNext = 1
note.keepWithNext = 1
h2 = ParagraphStyle("h2", parent=h, fontSize=15, leading=20, keepWithNext=1)


def section(title, intro=None, items=(), subs=()):
    """Uma seção: título, nota opcional, tópicos e subseções [(título, tópicos)]."""
    head = [Paragraph(title, h)]
    if intro:
        head.append(Paragraph(intro, note))
    if items:
        head.append(bullets(items))
    flow = [KeepTogether(head)]
    for sub_title, sub_items in subs:
        flow += [Spacer(1, 6), KeepTogether([Paragraph(sub_title, h2), bullets(sub_items)])]
    flow.append(Spacer(1, 14))
    return flow


story = []
story += section(
    "15. Sistema de Doma e Companheiros",
    "Revisão de dezembro de 2026. Esta seção detalha e atualiza a domesticação da seção 4 e as montarias da seção 6; onde houver diferença, vale o texto abaixo.",
    [
        "<b>Forma de Doma por Espécie:</b> cada espécie tem a sua forma designada de doma: <b>carinho</b>, <b>frutas</b> ou outro alimento ou ação específica daquela fera (ex.: carne crua para predadores). O jogador repete a interação até a criatura confiar nele, com feedback visual de corações.",
        "<b>Última Fera Domada:</b> a fera domada mais recentemente passa a ser a companheira do caçador. Domar outra criatura substitui a anterior.",
        "<b>Assovio:</b> o jogador pode assoviar para a última fera domada levá-lo embora de volta ao acampamento, <b>mas só funciona se essa fera for do tipo Montaria</b>. Se a última fera domada for de outro tipo, o assovio não tem efeito.",
    ],
    [
        ("15.1 Tipos de Doma", [
            "<b>Montaria:</b> as montarias são domadas e podem levar o jogador rapidamente embora. Atendem ao assovio e levam o caçador ao acampamento mais próximo, evitando a volta a pé (de alto risco e alta recompensa).",
            "<b>Suporte:</b> ajudam carregando itens ou auxiliando na <b>coleta</b>, no <b>rastreio</b> ou na <b>atração de monstros específicos</b>, servindo como iscas vivas. Algumas espécies exercem só uma dessas funções; outras, várias ou até todas.",
            "<b>Lutador:</b> criaturas com instinto mais agressivo ou protetor. Depois da doma, tendem a atacar qualquer inimigo ou qualquer coisa que ameace o jogador.",
            "<b>Pet Definitivo:</b> veja 15.2.",
        ]),
        ("15.2 Filhotes e Pet Definitivo", [
            "<b>Encontro Raro:</b> existe uma chance pequena de o jogador encontrar um <b>filhote de qualquer espécie</b> no lugar de uma criatura adulta.",
            "<b>Vida Própria:</b> ao adotar o filhote, ele acompanha o caçador com uma <b>barra de vida própria</b> durante o retorno à vila e pode ser ferido nos combates.",
            "<b>Medidor de Fome:</b> o filhote precisa ser alimentado <b>uma vez por período</b> (dia ou noite) com o alimento específico da sua espécie. Se não for alimentado no período, ele foge.",
            "<b>Perda do Filhote:</b> se o jogador entrar em combate e morrer, perde o filhote. O filhote também é perdido se a vida dele chegar a zero.",
            "<b>Pet Definitivo:</b> se o jogador conseguir manter o filhote por <b>7 dias</b>, ele se torna um pet definitivo: fica presente na vila e segue o jogador para participar das caçadas.",
        ]),
        ("15.3 Exemplos da Primeira Região", [
            "<b>Javali-de-musgo</b> (diurno): doma com frutas. Tipo Montaria.",
            "<b>Lobo-da-névoa</b> (noturno): doma com carne crua. Tipo Lutador.",
            "<b>Corvo-tempestade</b> (nuvens): doma com carinho. Tipo Suporte (rastreio e coleta).",
            "<b>Raposa-das-dunas</b> (migratória, só na volta a pé): doma com frutas. Tipo Suporte com todas as funções (isca, coleta, rastreio e carga).",
        ]),
    ])

story += section(
    "16. Movimento e Combate do Caçador",
    "Revisão de dezembro de 2026. A linha continua horizontal; o pulo é curto e serve ao combate, não à exploração vertical.",
    [
        "<b>Andar e Correr:</b> movimento só no eixo horizontal; correr aumenta a velocidade (ainda sem custo de energia).",
        "<b>Ataque:</b> golpe de lança à frente do caçador, com tempo de recarga curto.",
        "<b>Esquiva:</b> botão de esquiva dá um impulso rápido (na direção apertada ou para onde o caçador olha) com uma <b>janela de imunidade</b> a dano de cerca de 0,4 s e recarga de 0,8 s.",
        "<b>Pulo:</b> pulo curto. No ar, o caçador escapa de golpes rasteiros de feras terrestres e do pisão rúnico do chefe; ataques aéreos (rasantes) ainda acertam.",
        "<b>Vida e Desmaio:</b> a vida se recupera no acampamento. Ao desmaiar, o caçador acorda no acampamento (e perde o filhote, se tiver um).",
        "<b>Progressão:</b> sem níveis; a vida máxima cresce com Talismãs de osso, dados pelo Xamã ao concluir missões.",
    ])

story += section(
    "17. Interface, Menus e Configurações",
    "Mobile-first: todos os menus têm botões grandes para toque e funcionam também com mouse, teclado e controle.",
    [
        "<b>Tela Inicial:</b> Continuar (se houver jogo salvo), Novo Jogo (pede confirmação antes de apagar o save) e Configurações.",
        "<b>Pausa:</b> botão de pausa sempre visível no canto da tela, com Continuar, Configurações e Tela Inicial.",
        "<b>Controles de Toque:</b> movimento por setas ou joystick virtual; botões de Atacar, Usar, Correr, Esquivar, Pular e Assoviar.",
    ],
    [
        ("17.1 Abas do Menu de Configuração", [
            "<b>Sistema:</b> mostrar FPS, botão do painel de desenvolvedor, controles de toque na tela e restaurar padrões.",
            "<b>Vídeo:</b> redução gráfica (camadas de fundo e efeitos) e redução de renderização e cálculo de itens, rastros e monstros no mundo: distância de cálculo, limite de feras ativas, limite de rastros e limite de FPS.",
            "<b>Sons:</b> volumes separados para Música, Ambiente, Esconderijos, Sistema e Interações, e Monstros.",
            "<b>Controles:</b> opção de joystick; com joystick, pulo pelo joystick (empurrar para cima) ou por botão, que fica próximo da esquiva.",
        ]),
    ])

story += section(
    "18. Salvamento e Ferramentas de Teste",
    None,
    [
        "<b>Salvamento:</b> manual na fogueira do acampamento (ponto de save territorial) e automático sempre que o caçador volta ao acampamento, a pé ou de montaria. Ao abrir o jogo, Continuar carrega o último save.",
        "<b>Painel de Desenvolvedor:</b> ferramenta interna (botão DEV ou F1) para testar sem depender da aleatoriedade: forçar a roleta de comportamento, chances de filhote e anomalia, criar qualquer fera, domar ou adotar na hora, forçar fuga e emboscadas, modo deus, teletransporte, controle do relógio, itens, filhote, chefe, missões e salvamento. Deve ser desligado na versão final.",
    ])

story += section(
    "19. Estado do Desenvolvimento (para quem continuar o projeto)",
    "Esta seção existe para que qualquer pessoa ou IA saiba no que e como estamos trabalhando. Atualize-a a cada etapa.",
    [
        "<b>Motor e Plataforma:</b> Godot 4.6 (GDScript), renderizador Compatibility, paisagem 1280x720 com stretch canvas_items/expand. Teste no celular pela exportação Web.",
        "<b>Repositório:</b> github.com/axylr/children-of-the-hunt (branch main). O arquivo AGENTS.md na raiz é o guia técnico: estrutura, convenções, como testar e exportar.",
        "<b>Arte e som:</b> a caçadora já usa pixel art animada (11 animações, incluindo pegar item, assovio e comemoração). Criaturas, chefe, xamã e cenário ainda usam formas provisórias e trocam sozinhos pela arte quando ela chegar (seção 22). O som está ligado em todos os eventos e espera os arquivos.",
        "<b>Concluído:</b> base mobile-first; loop de caça (moitas e nuvens, roleta, combate, domesticação, espólios distintos, fuga e rastros); primeira região (acampamento com Xamã, missões, fogueira e tenda; dia e noite com feras diurnas, noturnas e anomalias; besta da fronteira; volta a pé com feras migratórias); sistema de doma (seção 15); esquiva e pulo; menus e configurações; salvamento; painel de desenvolvedor; estrutura de clima e elementos, temporadas, mural de contratos, alquimia, ala de troféus, bolsa com limite, estoque e melhorias da tenda (seções 20 e 21); sistema de sprites e de som (seção 22).",
        "<b>Pendente:</b> arte das criaturas, chefe, xamã, cenário e ícones (prompts prontos em docs/prompts-arte.md) e os sons; equilíbrio de números (custos, bônus, durações); capas de equipamento com resistência climática; decoração do acampamento mais rica conforme os troféus; segunda região (com climas regionais); montar acampamento em outras regiões.",
    ])

story += section(
    "20. Clima, Elementos e Temporadas (como está no jogo)",
    "Detalha e atualiza as seções 11 e 14; onde houver diferença, vale o texto abaixo.",
    [
        "<b>Elemento de cada fera:</b> toda espécie tem um elemento (Água, Elétrico, Vento, Terra, Areia ou Fogo). Javali-de-musgo é Terra, Lobo-da-névoa é Água, Corvo-tempestade é Elétrico e Raposa-das-dunas é Areia.",
        "<b>Clima por período:</b> a cada troca entre dia e noite o clima é sorteado: céu limpo (mais comum), chuva, tempestade ou ventania. Chuva deixa feras de Água mais fortes; tempestade dá dano e velocidade a feras Elétricas; ventania acelera feras de Vento.",
        "<b>Climas regionais:</b> tempestade de areia (Terra e Areia) e erupção vulcânica (Fogo) só podem acontecer nas regiões que os permitem. A floresta inicial não tem clima regional.",
        "<b>Proteção:</b> o Manto encerado, feito na mesa de alquimia, anula o bônus de clima das feras contra a caçadora enquanto durar.",
        "<b>Calendário:</b> o ano tem quatro temporadas de 7 dias: Brotação, Sol alto, Folhas caídas e Geada. O relógio mostra o dia e a temporada.",
        "<b>Temporadas de monstros:</b> cada espécie tem temporadas de pico, em que aparece três vezes mais e ganha destaque no mural. Javali: Brotação e Folhas caídas. Lobo: Geada. Corvo: Sol alto. Raposa: Sol alto e Folhas caídas.",
    ])

story += section(
    "21. Acampamento: Bolsa, Estoque, Alquimia, Troféus e Contratos",
    "Detalha e atualiza as seções 3, 10, 12 e 14; onde houver diferença, vale o texto abaixo.",
    [
        "<b>Bolsa com limite:</b> a caçadora carrega um número limitado de itens (24 no começo). Frutas e talismãs têm bolsa própria e não contam. Com a bolsa cheia, o espólio que não cabe fica para trás.",
        "<b>Tenda de estoque:</b> guarda o que está na bolsa e devolve quando precisar. Receitas e melhorias usam o que está na bolsa e no estoque.",
        "<b>Melhorias da tenda:</b> com materiais da própria região (couro, musgo, peles, penas, presas) a tenda sobe de nível, aumentando a bolsa e o estoque. Cada nível aparece na lona da tenda.",
        "<b>Função de carga:</b> uma fera de suporte com a função carga, quando é a companheira atual, aumenta o espaço da bolsa.",
        "<b>Mesa de alquimia:</b> transforma espólios em Poção de cura (vai para a bolsa e é bebida no botão Poção, durante a caçada) e em elixires bebidos na hora, com efeito temporário: força (mais dano), velocidade, defesa (menos dano recebido) e proteção do clima.",
        "<b>Ala de Troféus:</b> troféus regionais (o chifre do chefe e os espólios raros de anomalias e domas especiais) são expostos na ala. Cada troféu ganha um pedestal, e o acampamento vai mudando de cara com o progresso.",
        "<b>Mural de contratos:</b> três contratos de caça ou doma por dia, renovados diariamente e puxados para as feras da temporada, que pagam mais. Um contrato ativo por vez, separado das missões do Xamã.",
    ])

story += section(
    "22. Arte e Som (como entram no jogo)",
    "Como a arte e os sons do Axyl entram no jogo sem mexer em código.",
    [
        "<b>Animações:</b> cada personagem ou criatura recebe tiras de animação geradas por IA (uma animação por imagem, fundo transparente). Uma ferramenta separa os quadros, iguala a escala, alinha os pés e monta as animações para o Godot.",
        "<b>Troca automática:</b> criaturas, companheiros, montaria, chefe e xamã continuam com o desenho provisório até a arte da espécie existir; daí em diante usam a pixel art. Animações que ainda faltam usam a mais parecida.",
        "<b>Prompts de arte:</b> o pacote de prompts (docs/prompts-arte.md) mantém todo o visual coeso com a caçadora: sempre a imagem-mestra do bicho e uma folha da caçadora como referência de estilo.",
        "<b>Som por evento:</b> cada ação do jogo dispara um evento de som (passos, lança, esquiva, moitas, rugidos, chefe, missões, itens, botões). Basta colocar o arquivo com o nome do evento na pasta de áudio. Feras podem ter sons próprios por espécie.",
        "<b>Música e ambiente:</b> música de dia, de noite e de luta contra o chefe, com transição suave, e ambiente de floresta de dia e de noite, cada um no seu controle de volume.",
    ])

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.normpath(os.path.join(here, "..", ".."))
appendix = os.path.join(root, "builds", "design_appendix.pdf")
os.makedirs(os.path.dirname(appendix), exist_ok=True)
SimpleDocTemplate(appendix, pagesize=(596, 842), leftMargin=72, rightMargin=72, topMargin=60, bottomMargin=60).build(story)

w = PdfWriter()
for page in PdfReader(os.path.join(root, "docs", "game-design-original.pdf")).pages:
    w.add_page(page)
for page in PdfReader(appendix).pages:
    w.add_page(page)
out_path = os.path.join(root, "docs", "game-design.pdf")
w.write(out_path)
print("Documento gerado:", out_path)
