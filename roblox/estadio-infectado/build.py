#!/usr/bin/env python3
"""Gera Estadio_Infectado.rbxlx (mapa do estadio + scripts) para publicar no Roblox."""
import math, os, random
from xml.sax.saxutils import escape

BASE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(BASE, "src")
OUT = os.path.join(BASE, "saida", "Estadio_Infectado.rbxlx")

HL, HW = 100, 65          # metade do campo (X, Z)
ST_X, ST_Z = HL + 8, HW + 8   # onde comecam as arquibancadas
DEG, PROF, ALT = 7, 5, 3      # degraus da arquibancada
FIM_X, FIM_Z = ST_X + DEG * PROF, ST_Z + DEG * PROF   # 143, 108
CORR = 12                     # largura do corredor
SALA = 20                     # profundidade das salas
EXT_X, EXT_Z = FIM_X + CORR + SALA, FIM_Z + CORR + SALA  # 175, 140
TETO = DEG * ALT              # 21: teto do corredor = topo da arquibancada
TUNEL = 14

MAT = {"Plastic": 256, "SmoothPlastic": 272, "Neon": 288, "Wood": 512, "Concrete": 816, "Metal": 1088,
       "Grass": 1280, "Fabric": 1312, "Glass": 1568, "Slate": 800, "DiamondPlate": 1040, "Brick": 848}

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
         cls="Part", extra="", query=True):
    sx, sy, sz = size
    shape_xml = '<token name="shape">1</token>' if cls == "Part" else ""
    return (f'<Item class="{cls}" referent="{ref()}"><Properties>'
            f'<string name="Name">{escape(name)}</string>'
            f'<bool name="Anchored">true</bool>'
            f'<bool name="CanCollide">{"true" if collide else "false"}</bool>'
            f'<bool name="CanQuery">{"true" if query else "false"}</bool>'
            f'<bool name="Locked">false</bool>'
            f'{cframe(pos, ry)}'
            f'<Vector3 name="size"><X>{sx}</X><Y>{sy}</Y><Z>{sz}</Z></Vector3>'
            f'<Color3uint8 name="Color3uint8">{color(rgb)}</Color3uint8>'
            f'<token name="Material">{MAT[mat]}</token>'
            f'<float name="Transparency">{transp}</float>'
            f'<token name="TopSurface">0</token><token name="BottomSurface">0</token>'
            f'{shape_xml}{extra}'
            f'</Properties></Item>')

def marca(name, pos, size=(2, 1, 2)):
    """ponto invisivel (o servidor le a posicao)"""
    return part(name, size, pos, (255, 0, 255), transp=1, collide=False, query=False)

def model(name, children, cls="Model"):
    return (f'<Item class="{cls}" referent="{ref()}"><Properties><string name="Name">{escape(name)}</string></Properties>'
            + "".join(children) + '</Item>')

def folder(name, children, cls="Folder"):
    return model(name, children, cls)

def script(cls, name, path):
    src = open(path, encoding="utf-8").read()
    assert "]]>" not in src, path
    return (f'<Item class="{cls}" referent="{ref()}"><Properties>'
            f'<string name="Name">{escape(name)}</string>'
            f'<ProtectedString name="Source"><![CDATA[{src}]]></ProtectedString>'
            f'</Properties></Item>')

CONCRETO = (92, 92, 98)
PAREDE = (70, 68, 78)
ESCURO = (40, 38, 46)

# ---------------------------------------------------------------- pastas que o servidor usa
G = {k: [] for k in ("Estrutura", "Salas", "Portas", "ZonasSeguras", "Placas", "Luzes", "Spawns",
                     "PontosItem", "PontosTorcedor", "PontosGosma", "Especiais")}

def campo():
    E = G["Estrutura"]
    E.append(part("Chao", (2 * EXT_X + 80, 2, 2 * EXT_Z + 80), (0, -1, 0), (52, 56, 50), "Concrete"))
    n = 14
    w = (2 * HL + 16) / n
    for i in range(n):
        x = -HL - 8 + w * (i + 0.5)
        cor = (58, 110, 48) if i % 2 == 0 else (50, 98, 42)
        E.append(part("Gramado", (w, 0.2, 2 * HW + 16), (x, 0.1, 0), cor, "Grass"))
    B = (210, 210, 200)
    for z in (-HW, HW):
        E.append(part("Linha", (2 * HL, 0.05, 0.7), (0, 0.23, z), B, collide=False))
    for x in (-HL, HL, 0):
        E.append(part("Linha", (0.7, 0.05, 2 * HW), (x, 0.23, 0), B, collide=False))
    # gols (sem rede, enferrujados)
    for s in (-1, 1):
        gx = s * HL
        for z in (-12.5, 12.5):
            E.append(part("Trave", (1, 9, 1), (gx, 4.7, z), (190, 190, 180), "Metal"))
        E.append(part("Travessao", (1, 1, 26), (gx, 9.7, 0), (190, 190, 180), "Metal"))
    # heliponto no meio do campo
    H = (230, 190, 40)
    G["Especiais"].append(part("Heliponto", (36, 0.1, 36), (0, 0.26, 0), (60, 60, 64), "Concrete", collide=False))
    for a in range(4):
        x, z = [(0, 17), (0, -17), (17, 0), (-17, 0)][a]
        sz = (36, 0.06, 1.2) if a < 2 else (1.2, 0.06, 36)
        E.append(part("FaixaHeliponto", sz, (x, 0.33, z), H, "Neon", collide=False))
    E.append(part("LetraH", (1.4, 0.06, 12), (-4, 0.33, 0), H, "Neon", collide=False))
    E.append(part("LetraH", (1.4, 0.06, 12), (4, 0.33, 0), H, "Neon", collide=False))
    E.append(part("LetraH", (8, 0.06, 1.4), (0, 0.33, 0), H, "Neon", collide=False))
    # alto-falantes da vinheta (no meio do campo, num poste)
    E.append(part("PosteSom", (2, 26, 2), (0, 13, HW + 4), (80, 80, 86), "Metal"))
    G["Especiais"].append(part("AltoFalante", (8, 5, 4), (0, 27, HW + 4), (30, 30, 34), "Metal"))

def arquibancadas():
    E = G["Estrutura"]
    cores = [(110, 30, 40), (90, 24, 34)]
    def lado(eixo_x, sinal):
        # eixo_x=True: arquibancada ao longo do X (lados norte/sul)
        comp = 2 * ST_X if eixo_x else 2 * ST_Z
        for i in range(DEG):
            d = (ST_Z if eixo_x else ST_X) + i * PROF + PROF / 2
            h = ALT * (i + 1)
            # dois pedacos com o tunel no meio
            meio = comp / 2
            for s in (-1, 1):
                seg = meio - TUNEL / 2
                c = s * (TUNEL / 2 + seg / 2)
                if eixo_x:
                    E.append(part("Arquibancada", (seg, h, PROF), (c, h / 2, sinal * d), cores[i % 2], "Concrete"))
                else:
                    E.append(part("Arquibancada", (PROF, h, seg), (sinal * d, h / 2, c), cores[i % 2], "Concrete"))
        # paredes do tunel e teto
        for s in (-1, 1):
            if eixo_x:
                E.append(part("TetoTunel", (TUNEL, 1, DEG * PROF), (0, 9.5, sinal * (ST_Z + DEG * PROF / 2)), CONCRETO, "Concrete"))
            else:
                E.append(part("TetoTunel", (DEG * PROF, 1, TUNEL), (sinal * (ST_X + DEG * PROF / 2), 9.5, 0), CONCRETO, "Concrete"))
            break
    lado(True, 1)
    lado(True, -1)
    lado(False, 1)
    lado(False, -1)
    # bloqueia os cantos entre as arquibancadas (so se entra pelos tuneis)
    for sx in (-1, 1):
        for sz in (-1, 1):
            E.append(part("Canto", (FIM_X - ST_X, TETO, FIM_Z - ST_Z), (sx * (ST_X + FIM_X) / 2, TETO / 2, sz * (ST_Z + FIM_Z) / 2), cores[0], "Concrete"))
    # refletores
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (ST_X + 18), sz * (ST_Z + 18)
            E.append(part("PosteLuz", (3, 60, 3), (x, TETO + 30, z), (80, 82, 90), "Metal"))
            G["Luzes"].append(part("Refletor", (14, 6, 2), (x, TETO + 62, z), (230, 230, 210), "Neon"))

def corredores():
    E = G["Estrutura"]
    # paredes externas
    HP = TETO + 24
    E.append(part("ParedeExterna", (2 * EXT_X + 2, HP, 2), (0, HP / 2, EXT_Z + 1), PAREDE, "Brick"))
    E.append(part("ParedeExterna", (2 * EXT_X + 2, HP, 2), (0, HP / 2, -EXT_Z - 1), PAREDE, "Brick"))
    E.append(part("ParedeExterna", (2, HP, 2 * EXT_Z + 2), (EXT_X + 1, HP / 2, 0), PAREDE, "Brick"))
    E.append(part("ParedeExterna", (2, HP, 2 * EXT_Z + 2), (-EXT_X - 1, HP / 2, 0), PAREDE, "Brick"))
    # teto do corredor (anel), no nivel do topo da arquibancada
    E.append(part("Teto", (2 * EXT_X, 1, EXT_Z - FIM_Z), (0, TETO + 0.5, (EXT_Z + FIM_Z) / 2), ESCURO, "Concrete"))
    E.append(part("Teto", (2 * EXT_X, 1, EXT_Z - FIM_Z), (0, TETO + 0.5, -(EXT_Z + FIM_Z) / 2), ESCURO, "Concrete"))
    E.append(part("Teto", (EXT_X - FIM_X, 1, 2 * FIM_Z), ((EXT_X + FIM_X) / 2, TETO + 0.5, 0), ESCURO, "Concrete"))
    E.append(part("Teto", (EXT_X - FIM_X, 1, 2 * FIM_Z), (-(EXT_X + FIM_X) / 2, TETO + 0.5, 0), ESCURO, "Concrete"))
    # parede de tras da arquibancada nos cantos ja existe (blocos). Lampadas no corredor:
    for x in range(-150, 151, 30):
        for z in (FIM_Z + CORR / 2, -(FIM_Z + CORR / 2)):
            G["Luzes"].append(part("Lampada", (3, 0.4, 3), (x, TETO - 0.3, z), (255, 240, 200), "Neon", collide=False))
    for z in range(-120, 121, 30):
        for x in (FIM_X + CORR / 2, -(FIM_X + CORR / 2)):
            G["Luzes"].append(part("Lampada", (3, 0.4, 3), (x, TETO - 0.3, z), (255, 240, 200), "Neon", collide=False))

def sala(nome, lado, a0, a1, segura=False, placa=None, itens=0, tipo_item="ItemLivre"):
    """Sala encostada na parede externa, com porta virada pro corredor.
    lado: 'N','S','L','O'. a0..a1 = faixa ao longo do corredor."""
    S = G["Salas"]
    cor = (84, 80, 92) if not segura else (60, 80, 110)
    h = TETO
    meio = (a0 + a1) / 2
    larg = a1 - a0
    porta_w = 8
    if lado in ("N", "S"):
        sg = 1 if lado == "N" else -1
        zf = sg * (FIM_Z + CORR)        # frente
        zm = sg * (FIM_Z + CORR + SALA / 2)
        seg = (larg - porta_w) / 2
        S.append(part("ParedeSala", (seg, h, 1), (a0 + seg / 2, h / 2, zf), cor, "Brick"))
        S.append(part("ParedeSala", (seg, h, 1), (a1 - seg / 2, h / 2, zf), cor, "Brick"))
        S.append(part("ParedeSala", (porta_w, h - 10, 1), (meio, 10 + (h - 10) / 2, zf), cor, "Brick"))
        S.append(part("ParedeSala", (1, h, SALA), (a0, h / 2, zm), cor, "Brick"))
        S.append(part("ParedeSala", (1, h, SALA), (a1, h / 2, zm), cor, "Brick"))
        G["Portas"].append(part("Porta", (porta_w, 10, 0.8), (meio, 5, zf), (120, 90, 60), "Wood", transp=0.85, collide=False))
        if segura:
            G["ZonasSeguras"].append(part("Zona:" + nome, (larg - 1, h, SALA - 1), (meio, h / 2, zm), (0, 0, 255), transp=1, collide=False, query=False))
        if placa:
            G["Placas"].append(part("Placa:" + placa, (14, 3, 0.4), (meio, 12.5, zf - sg * 0.7), (20, 20, 24), ry=0 if sg > 0 else math.pi))
        G["Luzes"].append(part("Lampada", (3, 0.4, 3), (meio, h - 0.3, zm), (255, 240, 200), "Neon", collide=False))
        pts = [(a0 + 3 + (larg - 6) * (i + 0.5) / max(1, itens), 1.5, sg * (FIM_Z + CORR + SALA - 3)) for i in range(itens)]
        # balcao
        if itens:
            S.append(part("Balcao", (larg - 4, 3, 3), (meio, 1.5, sg * (FIM_Z + CORR + SALA - 3)), (100, 70, 50), "Wood"))
            pts = [(x, 3.6, z) for (x, y, z) in pts]
    else:
        sg = 1 if lado == "L" else -1
        xf = sg * (FIM_X + CORR)
        xm = sg * (FIM_X + CORR + SALA / 2)
        seg = (larg - porta_w) / 2
        S.append(part("ParedeSala", (1, h, seg), (xf, h / 2, a0 + seg / 2), cor, "Brick"))
        S.append(part("ParedeSala", (1, h, seg), (xf, h / 2, a1 - seg / 2), cor, "Brick"))
        S.append(part("ParedeSala", (1, h - 10, porta_w), (xf, 10 + (h - 10) / 2, meio), cor, "Brick"))
        S.append(part("ParedeSala", (SALA, h, 1), (xm, h / 2, a0), cor, "Brick"))
        S.append(part("ParedeSala", (SALA, h, 1), (xm, h / 2, a1), cor, "Brick"))
        G["Portas"].append(part("Porta", (0.8, 10, porta_w), (xf, 5, meio), (120, 90, 60), "Wood", transp=0.85, collide=False))
        if segura:
            G["ZonasSeguras"].append(part("Zona:" + nome, (SALA - 1, h, larg - 1), (xm, h / 2, meio), (0, 0, 255), transp=1, collide=False, query=False))
        if placa:
            G["Placas"].append(part("Placa:" + placa, (14, 3, 0.4), (xf - sg * 0.7, 12.5, meio), (20, 20, 24), ry=math.pi / 2 if sg > 0 else -math.pi / 2))
        G["Luzes"].append(part("Lampada", (3, 0.4, 3), (xm, h - 0.3, meio), (255, 240, 200), "Neon", collide=False))
        pts = []
        if itens:
            S.append(part("Balcao", (3, 3, larg - 4), (sg * (FIM_X + CORR + SALA - 3), 1.5, meio), (100, 70, 50), "Wood"))
            pts = [(sg * (FIM_X + CORR + SALA - 3), 3.6, a0 + 3 + (larg - 6) * (i + 0.5) / itens) for i in range(itens)]
    for p in pts:
        G["PontosItem"].append(marca(tipo_item, p))
    return (meio, zm if lado in ("N", "S") else xm)

def salas():
    sala("Lanchonete Norte", "N", -110, -80, placa="🌭 LANCHONETE", itens=4, tipo_item="ItemLanchonete")
    sala("Vestiário da Casa", "N", -60, -20, segura=True, placa="🛡️ VESTIÁRIO DA CASA")
    sala("Bar do Torcedor", "N", 20, 50, placa="🥤 BAR DO TORCEDOR", itens=4, tipo_item="ItemLanchonete")
    sala("Banheiro Norte", "N", 70, 100, placa="🚻 BANHEIRO", itens=2)
    sala("Enfermaria", "S", -110, -80, placa="➕ ENFERMARIA", itens=4, tipo_item="ItemEnfermaria")
    sala("Lanchonete Sul", "S", -60, -30, placa="🍿 LANCHONETE", itens=4, tipo_item="ItemLanchonete")
    sala("Vestiário Visitante", "S", 20, 60, segura=True, placa="🛡️ VESTIÁRIO VISITANTE")
    sala("Depósito", "S", 80, 110, placa="📦 DEPÓSITO", itens=3)
    c = sala("Sala de Som", "L", -15, 15, placa="📣 SALA DE SOM")
    G["Especiais"].append(part("PainelVinheta", (2, 4, 6), (FIM_X + CORR + SALA - 2, 4, -6), (30, 30, 40), "Metal"))
    G["Especiais"].append(part("PainelHino", (2, 4, 6), (FIM_X + CORR + SALA - 2, 4, 6), (30, 30, 40), "Metal"))
    sala("Sala do Gerador", "O", -15, 15, placa="⚡ GERADOR")
    G["Especiais"].append(part("Gerador", (6, 6, 10), (-(FIM_X + CORR + SALA - 5), 3, 0), (70, 90, 60), "DiamondPlate"))
    sala("Loja do Clube", "L", 60, 100, placa="👕 LOJA DO CLUBE", itens=3)
    sala("Almoxarifado", "O", -100, -60, placa="🧰 ALMOXARIFADO", itens=3)
    # cabine de imprensa em cima do teto norte (segura), entra pelo alto da arquibancada
    S = G["Salas"]
    x0, x1, z0, z1, y0, hh = -20, 20, FIM_Z + 2, FIM_Z + 18, TETO + 1, 10
    cor = (60, 80, 110)
    S.append(part("ParedeCabine", (x1 - x0, hh, 1), (0, y0 + hh / 2, z1), cor, "Brick"))
    S.append(part("ParedeCabine", (1, hh, z1 - z0), (x0, y0 + hh / 2, (z0 + z1) / 2), cor, "Brick"))
    S.append(part("ParedeCabine", (1, hh, z1 - z0), (x1, y0 + hh / 2, (z0 + z1) / 2), cor, "Brick"))
    S.append(part("ParedeCabine", (16, hh, 1), (x0 + 8, y0 + hh / 2, z0), cor, "Glass", transp=0.4))
    S.append(part("ParedeCabine", (16, hh, 1), (x1 - 8, y0 + hh / 2, z0), cor, "Glass", transp=0.4))
    S.append(part("TetoCabine", (x1 - x0, 1, z1 - z0), (0, y0 + hh + 0.5, (z0 + z1) / 2), ESCURO, "Concrete"))
    G["Portas"].append(part("Porta", (8, 8, 0.8), (0, y0 + 4, z0), (120, 90, 60), "Wood", transp=0.85, collide=False))
    G["ZonasSeguras"].append(part("Zona:Cabine de Imprensa", (x1 - x0 - 1, hh, z1 - z0 - 1), (0, y0 + hh / 2, (z0 + z1) / 2), (0, 0, 255), transp=1, collide=False, query=False))
    G["Placas"].append(part("Placa:🎙️ CABINE DE IMPRENSA", (14, 2.5, 0.4), (0, y0 + hh - 1.2, z0 - 0.7), (20, 20, 24)))
    G["Luzes"].append(part("Lampada", (3, 0.4, 3), (0, y0 + hh - 0.3, (z0 + z1) / 2), (255, 240, 200), "Neon", collide=False))
    G["PontosItem"].append(marca("ItemLivre", (12, y0 + 1, z1 - 3)))

def pontos():
    rnd = random.Random(7)
    # spawns dos sobreviventes: corredores e campo
    for x in range(-150, 151, 50):
        G["Spawns"].append(marca("Spawn", (x, 3, FIM_Z + CORR / 2)))
        G["Spawns"].append(marca("Spawn", (x, 3, -(FIM_Z + CORR / 2))))
    for (x, z) in [(-70, -40), (70, 40), (-70, 40), (70, -40)]:
        G["Spawns"].append(marca("Spawn", (x, 3, z)))
    # torcedores: arquibancadas, campo e corredores
    for i in range(40):
        q = rnd.random()
        if q < 0.45:
            deg = rnd.randrange(DEG)
            y = ALT * (deg + 1) + 3
            if rnd.random() < 0.5:
                x = rnd.uniform(-ST_X + 10, ST_X - 10)
                if abs(x) < TUNEL: x += 20
                z = rnd.choice((-1, 1)) * (ST_Z + deg * PROF + PROF / 2)
            else:
                z = rnd.uniform(-ST_Z + 10, ST_Z - 10)
                if abs(z) < TUNEL: z += 20
                x = rnd.choice((-1, 1)) * (ST_X + deg * PROF + PROF / 2)
        elif q < 0.75:
            x, z, y = rnd.uniform(-HL, HL), rnd.uniform(-HW, HW), 3
        else:
            if rnd.random() < 0.5:
                x, z = rnd.uniform(-150, 150), rnd.choice((-1, 1)) * (FIM_Z + CORR / 2)
            else:
                x, z = rnd.choice((-1, 1)) * (FIM_X + CORR / 2), rnd.uniform(-110, 110)
            y = 3
        G["PontosTorcedor"].append(marca("Torcedor", (round(x, 1), y, round(z, 1))))
    # itens soltos pelo estadio
    for i in range(14):
        if i % 2:
            x, z = rnd.uniform(-150, 150), rnd.choice((-1, 1)) * (FIM_Z + CORR / 2 + rnd.uniform(-3, 3))
        else:
            x, z = rnd.choice((-1, 1)) * (FIM_X + CORR / 2 + rnd.uniform(-3, 3)), rnd.uniform(-110, 110)
        G["PontosItem"].append(marca("ItemLivre", (round(x, 1), 2, round(z, 1))))
    for (x, z) in [(-90, -55), (90, 55), (0, -50), (-30, 50)]:
        G["PontosItem"].append(marca("ItemLivre", (x, 2, z)))
    # gosma inicial
    for (x, z) in [(30, 10), (-45, -25), (60, -45), (-80, 40), (-120, FIM_Z + 6), (120, -(FIM_Z + 6)), (FIM_X + 6, 70), (-(FIM_X + 6), -70)]:
        G["PontosGosma"].append(marca("Gosma", (x, 0.3, z)))

def lobby():
    L = []
    cz = -EXT_Z - 90
    L.append(part("PisoLobby", (90, 2, 70), (0, -0.5, cz), (40, 34, 52), "Concrete"))
    L.append(part("ParedeLobby", (90, 16, 2), (0, 8, cz - 36), (30, 26, 40), "Brick"))
    L.append(part("ParedeLobby", (90, 16, 2), (0, 8, cz + 36), (30, 26, 40), "Brick"))
    L.append(part("ParedeLobby", (2, 16, 70), (46, 8, cz), (30, 26, 40), "Brick"))
    L.append(part("ParedeLobby", (2, 16, 70), (-46, 8, cz), (30, 26, 40), "Brick"))
    L.append(part("TetoLobby", (90, 1, 70), (0, 16.5, cz), (20, 18, 28), "Concrete"))
    G["Placas"].append(part("Placa:☣️ ESTÁDIO INFECTADO", (40, 8, 0.4), (0, 9, cz + 34.6), (20, 20, 24), ry=math.pi))
    G["Luzes"].append(part("LampadaLobby", (4, 0.4, 4), (0, 16, cz), (180, 120, 255), "Neon", collide=False))
    extra = '<bool name="Neutral">true</bool><float name="Duration">0</float>'
    L.append(part("SpawnLobby", (12, 1, 12), (0, 0.6, cz), (140, 60, 200), "Neon", cls="SpawnLocation", extra=extra))
    return L

def build():
    campo(); arquibancadas(); corredores(); salas(); pontos()
    mapa = model("Mapa", [model(k, v) if k in ("Estrutura", "Salas") else folder(k, v) for k, v in G.items()] + [model("Lobby", lobby())])
    ws = folder("Workspace", [mapa], cls="Workspace")
    rs = folder("ReplicatedStorage", [script("ModuleScript", "EIConfig", os.path.join(SRC, "Config.lua"))], cls="ReplicatedStorage")
    sss = folder("ServerScriptService", [script("Script", "EIServer", os.path.join(SRC, "Server.lua"))], cls="ServerScriptService")
    sps = folder("StarterPlayerScripts", [script("LocalScript", "EIClient", os.path.join(SRC, "Client.lua"))], cls="StarterPlayerScripts")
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
