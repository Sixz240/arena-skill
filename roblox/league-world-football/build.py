#!/usr/bin/env python3
"""Gera League_World_Football.rbxlx (mapa + scripts) para abrir no Roblox Studio."""
import math, os
from xml.sax.saxutils import escape

BASE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(BASE, "src")
OUT = os.path.join(BASE, "saida", "League_World_Football.rbxlx")

HALF_L, HALF_W = 130, 85
GOAL_W, GOAL_H, GOAL_D = 24, 9, 7
TOP = 0.2  # topo do gramado

MAT = {"Plastic": 256, "SmoothPlastic": 272, "Neon": 288, "Wood": 512, "Concrete": 816, "Metal": 1088,
       "Grass": 1280, "Fabric": 1312, "Glass": 1568, "ForceField": 1584, "Slate": 800}

_ref = [0]
def ref():
    _ref[0] += 1
    return "RBX%08X" % _ref[0]

def color(rgb):
    r, g, b = rgb
    return str((0xFF << 24) | (r << 16) | (g << 8) | b)

def cframe(pos, ry=0.0):
    c, s = math.cos(ry), math.sin(ry)
    x, y, z = pos
    return (f'<CoordinateFrame name="CFrame"><X>{x}</X><Y>{y}</Y><Z>{z}</Z>'
            f'<R00>{c}</R00><R01>0</R01><R02>{s}</R02><R10>0</R10><R11>1</R11><R12>0</R12>'
            f'<R20>{-s}</R20><R21>0</R21><R22>{c}</R22></CoordinateFrame>')

def part(name, size, pos, rgb=(200, 200, 200), mat="SmoothPlastic", transp=0.0, collide=True, ry=0.0,
         shape=1, cls="Part", extra=""):
    sx, sy, sz = size
    shape_xml = f'<token name="shape">{shape}</token>' if cls == "Part" else ""
    return (f'<Item class="{cls}" referent="{ref()}"><Properties>'
            f'<string name="Name">{escape(name)}</string>'
            f'<bool name="Anchored">true</bool>'
            f'<bool name="CanCollide">{"true" if collide else "false"}</bool>'
            f'<bool name="Locked">false</bool>'
            f'{cframe(pos, ry)}'
            f'<Vector3 name="size"><X>{sx}</X><Y>{sy}</Y><Z>{sz}</Z></Vector3>'
            f'<Color3uint8 name="Color3uint8">{color(rgb)}</Color3uint8>'
            f'<token name="Material">{MAT[mat]}</token>'
            f'<float name="Transparency">{transp}</float>'
            f'<token name="TopSurface">0</token><token name="BottomSurface">0</token>'
            f'{shape_xml}{extra}'
            f'</Properties></Item>')

def model(name, children):
    return (f'<Item class="Model" referent="{ref()}"><Properties><string name="Name">{escape(name)}</string></Properties>'
            + "".join(children) + '</Item>')

def folder(name, children, cls="Folder"):
    return (f'<Item class="{cls}" referent="{ref()}"><Properties><string name="Name">{escape(name)}</string></Properties>'
            + "".join(children) + '</Item>')

def script(cls, name, path):
    src = open(path, encoding="utf-8").read()
    assert "]]>" not in src, path
    return (f'<Item class="{cls}" referent="{ref()}"><Properties>'
            f'<string name="Name">{escape(name)}</string>'
            f'<ProtectedString name="Source"><![CDATA[{src}]]></ProtectedString>'
            f'</Properties></Item>')

WHITE = (245, 245, 245)

def linha(name, x0, z0, x1, z1, w=0.8):
    # linha reta no chao
    if abs(x1 - x0) > abs(z1 - z0):
        return part(name, (abs(x1 - x0) + w, 0.05, w), ((x0 + x1) / 2, TOP + 0.03, (z0 + z1) / 2), WHITE, collide=False)
    return part(name, (w, 0.05, abs(z1 - z0) + w), ((x0 + x1) / 2, TOP + 0.03, (z0 + z1) / 2), WHITE, collide=False)

def arco(name, cx, cz, r, a0, a1, n, w=0.8):
    out = []
    for i in range(n):
        t0 = a0 + (a1 - a0) * i / n
        t1 = a0 + (a1 - a0) * (i + 1) / n
        tm = (t0 + t1) / 2
        seg = 2 * r * math.sin((t1 - t0) / 2) + 0.15
        x, z = cx + r * math.cos(tm), cz + r * math.sin(tm)
        # segmento tangente: comprimento no eixo X local, girado
        out.append(part(name, (seg, 0.05, w), (x, TOP + 0.03, z), WHITE, collide=False, ry=-(tm + math.pi / 2)))
    return out

def campo():
    items = []
    # chao em volta
    items.append(part("ChaoEstadio", (700, 2, 520), (0, -1.0, 0), (70, 120, 60), "Grass"))
    # faixas do gramado
    n = 16
    w = (2 * HALF_L + 24) / n
    for i in range(n):
        x = -HALF_L - 12 + w * (i + 0.5)
        cor = (86, 168, 62) if i % 2 == 0 else (76, 152, 54)
        items.append(part("Gramado", (w, 0.2, 2 * HALF_W + 20), (x, 0.1, 0), cor, "Grass"))
    L = []
    L.append(linha("Lateral", -HALF_L, -HALF_W, HALF_L, -HALF_W))
    L.append(linha("Lateral", -HALF_L, HALF_W, HALF_L, HALF_W))
    L.append(linha("Fundo", -HALF_L, -HALF_W, -HALF_L, HALF_W))
    L.append(linha("Fundo", HALF_L, -HALF_W, HALF_L, HALF_W))
    L.append(linha("MeioCampo", 0, -HALF_W, 0, HALF_W))
    L += arco("CirculoCentral", 0, 0, 22, 0, 2 * math.pi, 48)
    L.append(part("MarcaCentral", (1.6, 0.05, 1.6), (0, TOP + 0.03, 0), WHITE, collide=False, shape=2 if False else 1))
    for s in (-1, 1):
        gx = s * HALF_L
        # grande area 36 x 80
        L.append(linha("GrandeArea", gx - s * 36, -40, gx - s * 36, 40))
        L.append(linha("GrandeArea", gx, -40, gx - s * 36, -40))
        L.append(linha("GrandeArea", gx, 40, gx - s * 36, 40))
        # pequena area 12 x 40
        L.append(linha("PequenaArea", gx - s * 12, -20, gx - s * 12, 20))
        L.append(linha("PequenaArea", gx, -20, gx - s * 12, -20))
        L.append(linha("PequenaArea", gx, 20, gx - s * 12, 20))
        L.append(part("MarcaPenalti", (1.4, 0.05, 1.4), (gx - s * 24, TOP + 0.03, 0), WHITE, collide=False))
        # meia lua
        ang = math.acos(12 / 22.0)
        if s > 0:
            L += arco("MeiaLua", gx - 24, 0, 22, math.pi - ang, math.pi + ang, 10)
        else:
            L += arco("MeiaLua", gx + 24, 0, 22, -ang, ang, 10)
    items.append(model("Linhas", L))
    # gols
    for s, nome in ((-1, "GolOeste"), (1, "GolLeste")):
        gx = s * HALF_L
        g = []
        poste = (250, 250, 250)
        for z in (-GOAL_W / 2 - 0.5, GOAL_W / 2 + 0.5):
            g.append(part("Trave", (1, GOAL_H + 1, 1), (gx + s * 0.5, TOP + (GOAL_H + 1) / 2, z), poste, "Metal"))
        g.append(part("Travessao", (1, 1, GOAL_W + 2), (gx + s * 0.5, TOP + GOAL_H + 0.5, 0), poste, "Metal"))
        net = (235, 235, 235)
        g.append(part("RedeFundo", (0.3, GOAL_H + 0.5, GOAL_W + 2), (gx + s * GOAL_D, TOP + (GOAL_H + 0.5) / 2, 0), net, "Fabric", 0.55))
        g.append(part("RedeTopo", (GOAL_D, 0.3, GOAL_W + 2), (gx + s * GOAL_D / 2, TOP + GOAL_H + 0.6, 0), net, "Fabric", 0.55))
        for z in (-GOAL_W / 2 - 1, GOAL_W / 2 + 1):
            g.append(part("RedeLado", (GOAL_D, GOAL_H + 0.5, 0.3), (gx + s * GOAL_D / 2, TOP + (GOAL_H + 0.5) / 2, z), net, "Fabric", 0.55))
        items.append(model(nome, g))
    # paredes invisiveis (a bola quica e volta)
    P = []
    P.append(part("Parede", (2, 70, 2 * HALF_W + 20), (HALF_L + 9, 35, 0), transp=1))
    P.append(part("Parede", (2, 70, 2 * HALF_W + 20), (-HALF_L - 9, 35, 0), transp=1))
    P.append(part("Parede", (2 * HALF_L + 20, 70, 2), (0, 35, HALF_W + 8), transp=1))
    P.append(part("Parede", (2 * HALF_L + 20, 70, 2), (0, 35, -HALF_W - 8), transp=1))
    items.append(model("ParedesInvisiveis", P))
    # arquibancadas
    A = []
    def degraus(cx, cz, comprimento, ao_longo_x, sentido, cores):
        for i in range(7):
            prof, alt = 5, 3
            d = 12 + i * prof
            hgt = alt * (i + 1)
            cor = cores[i % 2]
            if ao_longo_x:
                A.append(part("Arquibancada", (comprimento, hgt, prof), (cx, hgt / 2, cz + sentido * d), cor, "Concrete"))
            else:
                A.append(part("Arquibancada", (prof, hgt, comprimento), (cx + sentido * d, hgt / 2, cz), cor, "Concrete"))
    azul = [(40, 80, 200), (30, 62, 170)]
    verm = [(205, 50, 60), (175, 38, 48)]
    degraus(0, HALF_W, 2 * HALF_L + 10, True, 1, azul)
    degraus(0, -HALF_W, 2 * HALF_L + 10, True, -1, verm)
    degraus(HALF_L, 0, 2 * HALF_W - 20, False, 1, azul)
    degraus(-HALF_L, 0, 2 * HALF_W - 20, False, -1, verm)
    items.append(model("Arquibancadas", A))
    # postes de luz
    for x in (-HALF_L - 20, HALF_L + 20):
        for z in (-HALF_W - 20, HALF_W + 20):
            items.append(part("Poste", (2, 70, 2), (x, 35, z), (120, 125, 135), "Metal"))
            items.append(part("Refletor", (12, 5, 2), (x, 71, z), (250, 250, 230), "Neon"))
    # teloes (placar) — a face Front aponta para -Z
    items.append(part("TelaoNorte", (46, 16, 1.5), (0, 44, HALF_W + 50), (16, 24, 38)))
    items.append(part("TelaoSul", (46, 16, 1.5), (0, 44, -HALF_W - 50), (16, 24, 38), ry=math.pi))
    items.append(part("SuporteTelao", (3, 36, 3), (0, 18, HALF_W + 51), (90, 95, 105), "Metal"))
    items.append(part("SuporteTelao", (3, 36, 3), (0, 18, -HALF_W - 51), (90, 95, 105), "Metal"))
    return items

def lobby():
    items = []
    cz = -230
    items.append(part("PisoLobby", (150, 2, 110), (0, -0.7, cz), (60, 66, 80), "Concrete"))
    for i in range(-3, 4):
        items.append(part("FaixaLobby", (6, 0.1, 110), (i * 20, 0.33, cz), (242, 183, 5), "SmoothPlastic", collide=False))
    items.append(part("PlacaLobby", (60, 15, 1.5), (0, 14, cz - 54), (16, 24, 38), ry=math.pi))
    items.append(part("SuportePlaca", (2, 8, 2), (-22, 4, cz - 54), (90, 95, 105), "Metal"))
    items.append(part("SuportePlaca", (2, 8, 2), (22, 4, cz - 54), (90, 95, 105), "Metal"))
    # paredes do lobby
    items.append(part("ParedeLobby", (150, 14, 2), (0, 7, cz - 56), (40, 46, 60), "Concrete"))
    items.append(part("ParedeLobby", (150, 14, 2), (0, 7, cz + 56), (40, 46, 60), "Concrete", transp=0.6))
    items.append(part("ParedeLobby", (2, 14, 110), (76, 7, cz), (40, 46, 60), "Concrete"))
    items.append(part("ParedeLobby", (2, 14, 110), (-76, 7, cz), (40, 46, 60), "Concrete"))
    # bancos
    for x in (-50, -30, 30, 50):
        items.append(part("Banco", (14, 1.5, 4), (x, 1.5, cz + 30), (120, 80, 50), "Wood"))
    spawn_extra = '<bool name="Neutral">true</bool><float name="Duration">0</float>'
    items.append(part("SpawnLobby", (14, 1, 14), (0, 0.8, cz), (242, 183, 5), "SmoothPlastic", cls="SpawnLocation", extra=spawn_extra))
    return items

def build():
    ws = folder("Workspace", [model("Estadio", campo()), model("Lobby", lobby())], cls="Workspace")
    rs = folder("ReplicatedStorage", [script("ModuleScript", "LWFConfig", os.path.join(SRC, "Config.lua"))], cls="ReplicatedStorage")
    sss = folder("ServerScriptService", [script("Script", "LWFServer", os.path.join(SRC, "Server.lua"))], cls="ServerScriptService")
    sps = folder("StarterPlayerScripts", [script("LocalScript", "LWFClient", os.path.join(SRC, "Client.lua"))], cls="StarterPlayerScripts")
    sp = folder("StarterPlayer", [sps], cls="StarterPlayer")
    light = folder("Lighting", [], cls="Lighting")
    xml = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
           'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
           + ws + light + rs + sss + sp + '</roblox>')
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, "w", encoding="utf-8").write(xml)
    print("ok", OUT, len(xml) // 1024, "KB", _ref[0], "objetos")

if __name__ == "__main__":
    build()
