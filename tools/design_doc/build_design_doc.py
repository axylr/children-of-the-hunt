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
        "<b>Arte:</b> tudo ainda é desenhado com formas simples em código; a arte e os sons definitivos são a etapa 4.",
        "<b>Concluído:</b> base mobile-first; loop de caça (moitas e nuvens, roleta, combate, domesticação, espólios distintos, fuga e rastros); primeira região (acampamento com Xamã, missões, fogueira e tenda; dia e noite com feras diurnas, noturnas e anomalias; besta da fronteira; volta a pé com feras migratórias); sistema de doma (seção 15); esquiva e pulo; menus e configurações; salvamento; painel de desenvolvedor.",
        "<b>Pendente do documento:</b> arte e som; clima e bônus elementais; crafting de poções e buffs; ala de troféus e evolução visual do acampamento; calendário com temporadas e mural de contratos; melhorias das tendas; função de carga das feras de suporte (precisa de limite de inventário); segunda região.",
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
