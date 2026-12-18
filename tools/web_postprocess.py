#!/usr/bin/env python3
"""Ajusta a exportação Web para hospedagens com limite de tamanho por arquivo
e sem suporte a arquivos .pck (como a página de teste no Claude).

- Divide index.wasm em duas partes (index.part1.wasm e index.part2.wasm).
- Embute index.pck em index.pck.js (base64).
- Injeta no index.html um script que remonta os dois na hora de carregar.

Uso: python3 tools/web_postprocess.py builds/web
"""
import base64
import os
import sys

DESCRIPTION = (
    "Children of the Hunt é um protótipo de jogo de caça 2D side-scroller feito em Godot. "
    "O jogador explora uma linha horizontal, revela criaturas em moitas e nuvens e escolhe "
    "entre abatê-las ou domesticá-las, com acampamento, Xamã, ciclo de dia e noite e uma "
    "besta guardiã da fronteira. Tem botões de toque para celular."
)

LOADER = r"""<meta name="claude:search" content="%s">
<script src="index.pck.js"></script>
<script>
(()=>{const parts=['index.part1.wasm','index.part2.wasm'];const f=window.fetch.bind(window);
window.fetch=async(input,init)=>{const url=typeof input==='string'?input:input.url;
if(/index\.pck(\?|$)/.test(url)&&window.__GODOT_PCK_B64){const s=atob(window.__GODOT_PCK_B64),u=new Uint8Array(s.length);for(let i=0;i<s.length;i++)u[i]=s.charCodeAt(i);return new Response(u,{status:200,headers:{'Content-Type':'application/octet-stream','Content-Length':String(u.length)}});}
if(/index\.wasm(\?|$)/.test(url)){const bufs=await Promise.all(parts.map(p=>f(p).then(r=>{if(!r.ok)throw new Error('wasm '+r.status);return r.arrayBuffer()})));
const blob=new Blob(bufs,{type:'application/wasm'});return new Response(blob,{status:200,headers:{'Content-Type':'application/wasm','Content-Length':String(blob.size)}});}
return f(input,init);};})();
</script>
"""


def main(folder: str) -> None:
    wasm = os.path.join(folder, "index.wasm")
    data = open(wasm, "rb").read()
    half = len(data) // 2
    open(os.path.join(folder, "index.part1.wasm"), "wb").write(data[:half])
    open(os.path.join(folder, "index.part2.wasm"), "wb").write(data[half:])
    os.remove(wasm)

    pck = os.path.join(folder, "index.pck")
    encoded = base64.b64encode(open(pck, "rb").read()).decode()
    open(os.path.join(folder, "index.pck.js"), "w").write('window.__GODOT_PCK_B64="%s";\n' % encoded)
    os.remove(pck)

    html_path = os.path.join(folder, "index.html")
    html = open(html_path, encoding="utf-8").read()
    html = html.replace("</title>", "</title>\n" + LOADER % DESCRIPTION, 1)
    open(html_path, "w", encoding="utf-8").write(html)
    print("Pronto:", folder)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "builds/web")
