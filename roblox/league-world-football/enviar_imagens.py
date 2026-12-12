#!/usr/bin/env python3
"""Envia as imagens da pasta imagens/ para o Roblox (Open Cloud) e coloca os IDs
no src/Config.lua. Depois roda o build.py para gerar o .rbxlx com tudo pronto.

Uso:
    python3 enviar_imagens.py <ID_DO_USUARIO_ROBLOX>

A chave da API vem da variavel ROBLOX_API_KEY. Numa sessao do Claude Code em que a
chave foi salva como "network secret" do host apis.roblox.com (cabecalho x-api-key),
nao precisa da variavel: o proxy coloca a chave sozinho.

Os IDs enviados ficam salvos em ids_imagens.json; rodar de novo pula o que ja foi.
"""
import json, os, re, ssl, sys, time, uuid, urllib.request, urllib.error

BASE = os.path.dirname(os.path.abspath(__file__))
IMG = os.path.join(BASE, "imagens")
CONFIG = os.path.join(BASE, "src", "Config.lua")
SALVO = os.path.join(BASE, "ids_imagens.json")
API = "https://apis.roblox.com/assets/v1/"

ctx = ssl.create_default_context(cafile=os.environ.get("SSL_CERT_FILE") or None)
CHAVE = os.environ.get("ROBLOX_API_KEY", "dummy-o-proxy-troca")


def pedir(metodo, url, corpo=None, tipo=None, tentativas=5):
    for i in range(tentativas):
        req = urllib.request.Request(url, data=corpo, method=metodo)
        req.add_header("x-api-key", CHAVE)
        if tipo:
            req.add_header("Content-Type", tipo)
        try:
            with urllib.request.urlopen(req, context=ctx, timeout=60) as r:
                return json.loads(r.read().decode())
        except urllib.error.HTTPError as e:
            msg = e.read().decode(errors="replace")
            if e.code in (429, 500, 502, 503) and i < tentativas - 1:
                time.sleep(5 * (i + 1))
                continue
            raise SystemExit(f"Erro {e.code} em {url}: {msg}")


def enviar(arquivo, usuario):
    nome = os.path.splitext(os.path.basename(arquivo))[0]
    pedido = {
        "assetType": "Decal",
        "displayName": "LWF " + nome,
        "description": "League World Football",
        "creationContext": {"creator": {"userId": str(usuario)}},
    }
    b = uuid.uuid4().hex
    dados = open(arquivo, "rb").read()
    corpo = (
        f"--{b}\r\nContent-Disposition: form-data; name=\"request\"\r\n\r\n{json.dumps(pedido)}\r\n"
        f"--{b}\r\nContent-Disposition: form-data; name=\"fileContent\"; filename=\"{nome}.png\"\r\n"
        f"Content-Type: image/png\r\n\r\n"
    ).encode() + dados + f"\r\n--{b}--\r\n".encode()
    op = pedir("POST", API + "assets", corpo, f"multipart/form-data; boundary={b}")
    caminho = op.get("path") or ("operations/" + op.get("operationId", ""))
    for _ in range(60):
        if op.get("done"):
            break
        time.sleep(2)
        op = pedir("GET", API + caminho)
    resp = op.get("response") or {}
    if not op.get("done") or "assetId" not in resp:
        raise SystemExit(f"Envio de {nome} nao terminou: {op}")
    return int(resp["assetId"])


def main():
    if len(sys.argv) < 2 or not sys.argv[1].isdigit():
        raise SystemExit(__doc__)
    usuario = sys.argv[1]
    ids = json.load(open(SALVO)) if os.path.exists(SALVO) else {}
    arquivos = sorted(f for f in os.listdir(IMG) if f.endswith(".png"))
    for i, f in enumerate(arquivos, 1):
        chave = f[:-4]
        if chave in ids:
            continue
        ids[chave] = enviar(os.path.join(IMG, f), usuario)
        json.dump(ids, open(SALVO, "w"), indent=1)
        print(f"[{i}/{len(arquivos)}] {chave} -> {ids[chave]}")
        time.sleep(1.2)

    # coloca os IDs no Config.lua
    src = open(CONFIG, encoding="utf-8").read()
    total = 0
    linhas = src.split("\n")
    for n, linha in enumerate(linhas):
        m = re.search(r'\{ id = "(\w+)"', linha)
        if not m:
            continue
        tid = m.group(1)
        for campo, prefixo in (("escudoId", "escudo_"), ("camisaId", "camisa_"), ("calcaoId", "calcao_")):
            if prefixo + tid in ids:
                linha, k = re.subn(campo + r" = \d+", f"{campo} = {ids[prefixo + tid]}", linha)
                total += k
        linhas[n] = linha
    open(CONFIG, "w", encoding="utf-8").write("\n".join(linhas))
    print(f"{len(ids)} imagens enviadas, {total} IDs colocados no Config.lua")


if __name__ == "__main__":
    main()
