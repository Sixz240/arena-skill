-- League World Football - configuracao
-- Depois de subir as imagens no Roblox (Asset Manager > Bulk Import),
-- cole os numeros (Image ID) em escudoId, camisaId e calcaoId de cada time.
local C = {}

C.NOME_JOGO = "League World Football"

-- campo (em studs)
C.HALF_L = 130      -- metade do comprimento (eixo X)
C.HALF_W = 85       -- metade da largura (eixo Z)
C.GOAL_W = 24       -- largura do gol
C.GOAL_H = 9        -- altura do gol
C.ALTURA_CAMPO = 0.2

-- partida
C.SEG_POR_MINUTO = 6     -- 6 segundos reais = 1 minuto de jogo (90' = 9 min)
C.INTERVALO_SEG = 8
C.MIN_LINHA = 3          -- minimo de pessoas na linha para buscar partida
C.MAX_LINHA = 8
C.ESPERA_BOT_SEG = 12    -- se ninguem mais buscar, joga contra um time de bots

-- recompensas (moedas)
C.MOEDAS_VITORIA = 100
C.MOEDAS_EMPATE = 50
C.MOEDAS_DERROTA = 25
C.COFRE_VITORIA = 100

-- liga: 3 pontos vitoria, 1 empate, 0 derrota. Todo jogo conta.
C.PONTOS_VITORIA = 3
C.PONTOS_EMPATE = 1
C.DURACAO_TEMPORADA = 7 * 24 * 60 * 60   -- 7 dias
C.PREMIO_CAMPEAO = 1000                   -- moedas no cofre do campeao

C.LOBBY = Vector3.new(0, 4, -230)

local function hex(h)
	return Color3.fromRGB(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16))
end
C.hex = hex

-- cores das camisas reais (sem patrocinio); o escudo e o nosso, nao licenciado
C.Times = {
	{ id = "city", nome = "City England", estadio = "City Stadium", sigla = "CIT", camisa = hex("98C6EB"), calcao = hex("FFFFFF"), meiao = hex("1C214F"), goleiro = hex("F28C28"), escudoId = 77801364696087, camisaId = 134362843627474, calcaoId = 119639052950268 },
	{ id = "palmeira", nome = "Palmeira de São Paulo", estadio = "Palestra Itália", sigla = "PAL", camisa = hex("035F30"), calcao = hex("FFFFFF"), meiao = hex("035F30"), goleiro = hex("222222"), escudoId = 139250974511211, camisaId = 123021536683011, calcaoId = 104695164106204 },
	{ id = "paris", nome = "Paris Saint", estadio = "Auteuil Paris", sigla = "PAR", camisa = hex("1A2B8C"), calcao = hex("1A2B8C"), meiao = hex("1A2B8C"), goleiro = hex("F5D300"), escudoId = 83412447958300, camisaId = 81963226592760, calcaoId = 104598215594770 },
	{ id = "madrid", nome = "Madrid Bernabéu", estadio = "Santiago Bernabéu", sigla = "MAD", camisa = hex("FFFFFF"), calcao = hex("FFFFFF"), meiao = hex("FFFFFF"), goleiro = hex("7A2BBF"), escudoId = 132652548994754, camisaId = 80520097255325, calcaoId = 95807661340918 },
	{ id = "inter", nome = "Inter", estadio = "Giuseppe Meazza", sigla = "INT", camisa = hex("0A5BC4"), calcao = hex("111111"), meiao = hex("111111"), goleiro = hex("E8E8E8"), escudoId = 129952856317078, camisaId = 112084406794466, calcaoId = 91117865778615 },
	{ id = "bayern", nome = "Bayern Arena", estadio = "München Arena", sigla = "BAY", camisa = hex("DC052D"), calcao = hex("DC052D"), meiao = hex("DC052D"), goleiro = hex("1E9E4A"), escudoId = 90164796472959, camisaId = 96008156796623, calcaoId = 137091076206996 },
	{ id = "ajax", nome = "Johan Ajax", estadio = "Johan Cruijff Arena", sigla = "AJX", camisa = hex("FFFFFF"), calcao = hex("FFFFFF"), meiao = hex("FFFFFF"), goleiro = hex("222222"), escudoId = 96625099363880, camisaId = 130426551524826, calcaoId = 112244831539761 },
	{ id = "lask", nome = "LASK Black", estadio = "Linz Froschberg", sigla = "LSK", camisa = hex("111111"), calcao = hex("FFFFFF"), meiao = hex("FFFFFF"), goleiro = hex("2F80ED"), escudoId = 92764058878263, camisaId = 136570506400705, calcaoId = 81125046720457 },
	{ id = "river", nome = "River Monumental RB", estadio = "Monumental Rojo", sigla = "RIV", camisa = hex("FFFFFF"), calcao = hex("111111"), meiao = hex("FFFFFF"), goleiro = hex("F5D300"), escudoId = 75293372420121, camisaId = 113932242018088, calcaoId = 87678912466513 },
	{ id = "montevideo", nome = "Montevideo", estadio = "Campeón del Siglo", sigla = "MVD", camisa = hex("FFE517"), calcao = hex("111111"), meiao = hex("FFD700"), goleiro = hex("2F80ED"), escudoId = 80270837136550, camisaId = 89069989414317, calcaoId = 86817752157761 },
	{ id = "toluca", nome = "Toluca RGB", estadio = "Nemesio Díez", sigla = "TOL", camisa = hex("ED1C24"), calcao = hex("ED1C24"), meiao = hex("ED1C24"), goleiro = hex("222222"), escudoId = 116998871934386, camisaId = 127394635249150, calcaoId = 90450536537365 },
	{ id = "miami", nome = "Miami Inter", estadio = "Miami Freedom Park", sigla = "MIA", camisa = hex("FFB0C0"), calcao = hex("FFB0C0"), meiao = hex("FFB0C0"), goleiro = hex("111111"), escudoId = 74335700240513, camisaId = 77084070967748, calcaoId = 94879645951980 },
	{ id = "whitecaps", nome = "Whitecaps BC", estadio = "BC Place", sigla = "WBC", camisa = hex("FFFFFF"), calcao = hex("001F5E"), meiao = hex("FFFFFF"), goleiro = hex("F28C28"), escudoId = 121085955314617, camisaId = 117645287320513, calcaoId = 79859020489629 },
	{ id = "santos", nome = "Santos SP", estadio = "Vila Belmiro", sigla = "SAN", camisa = hex("FFFFFF"), calcao = hex("FFFFFF"), meiao = hex("FFFFFF"), goleiro = hex("222222"), escudoId = 115304984826297, camisaId = 139069027856371, calcaoId = 128343988421715 },
	{ id = "barcelona", nome = "Barcelona Camp Nou RBO", estadio = "Camp Nou", sigla = "BAR", camisa = hex("1D3F9E"), calcao = hex("05003B"), meiao = hex("05003B"), goleiro = hex("F5D300"), escudoId = 88474752945424, camisaId = 100965033022995, calcaoId = 120429575331175 },
	{ id = "liverpool", nome = "Liverpool R", estadio = "Anfield", sigla = "LIV", camisa = hex("C8102E"), calcao = hex("C8102E"), meiao = hex("C8102E"), goleiro = hex("1E9E4A"), escudoId = 114661544417304, camisaId = 113089588287837, calcaoId = 133732535469257 },
	{ id = "flamengo", nome = "Flamengo RJ", estadio = "Maracanã", sigla = "FLA", camisa = hex("E30613"), calcao = hex("FFFFFF"), meiao = hex("E30613"), goleiro = hex("F5D300"), escudoId = 103035088041573, camisaId = 94802319254592, calcaoId = 83133081288402 },
	{ id = "boca", nome = "Bombonera RB", estadio = "La Bombonera", sigla = "BOC", camisa = hex("0A2A7A"), calcao = hex("0A2A7A"), meiao = hex("0A2A7A"), goleiro = hex("F28C28"), escudoId = 103492819091896, camisaId = 70752624043054, calcaoId = 87951419282156 },
	{ id = "atlanta", nome = "Atlanta USA", estadio = "Atlanta Stadium", sigla = "ATL", camisa = hex("D8283A"), calcao = hex("111111"), meiao = hex("111111"), goleiro = hex("F5D300"), escudoId = 107099036399065, camisaId = 98065556435628, calcaoId = 80190517099833 },
	{ id = "mirassol", nome = "Mirassol Centro FC", estadio = "Maião", sigla = "MIR", camisa = hex("FFF200"), calcao = hex("FFF200"), meiao = hex("FFF200"), goleiro = hex("222222"), escudoId = 108635734338907, camisaId = 112320845576159, calcaoId = 128029320151657 },
}

C.PorId = {}
for i, t in ipairs(C.Times) do
	t.ordem = i
	C.PorId[t.id] = t
end

---------------------------------------------------------------------
-- modo especial: INTERCONTINENTAL DE CLUBES
---------------------------------------------------------------------
-- times que so aparecem nesse modo (nao entram na liga)
C.TimesInter = {
	{ id = "ahli", nome = "Ahli-Jidá", estadio = "Cidade Esportiva Rei Abdullah", sigla = "AHL", camisa = hex("008456"), calcao = hex("FFFFFF"), meiao = hex("008456"), goleiro = hex("222222"), escudoId = 103919793823774, camisaId = 76231420218950, calcaoId = 115466080914540 },
	{ id = "sundowns", nome = "Sundowns Gauteng", estadio = "Loftus Versfeld", sigla = "SUN", camisa = hex("FFE000"), calcao = hex("1A3FA0"), meiao = hex("FFFFFF"), goleiro = hex("222222"), escudoId = 107314601363440, camisaId = 91513094637239, calcaoId = 72894304616130 },
	{ id = "auckland", nome = "Auckland BB", estadio = "Kiwitea Street", sigla = "AUC", camisa = hex("0C1F5E"), calcao = hex("050505"), meiao = hex("050505"), goleiro = hex("F5D300"), escudoId = 122320287084425, camisaId = 138073395605766, calcaoId = 100978750209921 },
}
for i, t in ipairs(C.TimesInter) do
	t.ordem = 100 + i
	t.soInter = true
	C.PorId[t.id] = t
end

-- os 6 participantes, na ordem da tela
C.INTER_TIMES = { "palmeira", "toluca", "paris", "ahli", "sundowns", "auckland" }
-- forca de cada time nos jogos simulados (0 a 100)
C.INTER_FORCA = { paris = 90, palmeira = 83, toluca = 79, ahli = 79, sundowns = 76, auckland = 62 }
-- chave: quem ganha o jogo 1 enfrenta o Sundowns; o vencedor pega o
-- vencedor do Derby na Challenger; quem ganha a Challenger enfrenta o Paris na final.
C.INTER_CHAVE = {
	{ chave = "j1", nome = "COPA ÁFRICA-ÁSIA-PACÍFICO • 1ª FASE", estadio = "Cidade Esportiva Rei Abdullah • Jidá", a = "ahli", b = "auckland" },
	{ chave = "j2", nome = "COPA ÁFRICA-ÁSIA-PACÍFICO • FINAL", estadio = "Loftus Versfeld • Pretória", a = "@j1", b = "sundowns" },
	{ chave = "j3", nome = "DERBY DAS AMÉRICAS", estadio = "Jassim bin Hamad • Doha", a = "palmeira", b = "toluca" },
	{ chave = "j4", nome = "COPA CHALLENGER", estadio = "Jassim bin Hamad • Doha", a = "@j2", b = "@j3" },
	{ chave = "j5", nome = "FINAL", estadio = "Ahmad bin Ali • Doha", a = "paris", b = "@j4" },
}
C.INTER_PREMIO_CAMPEAO = 500

-- elencos (apelidos). [1] = goleiro, depois 3 zagueiros, 3 meias, 2 atacantes
C.Elencos = {
	palmeira = { "Carlos Migel", "Gomes", "Murillo", "Piquerés", "Andréas", "Marlon Freita", "Ariaz", "V. Roke", "Flako López" },
	toluca = { "Luiz Garcia", "B. Mendaz", "Pereyra", "Galardo", "Marcel Ruis", "Romeiro", "Angullo", "Vegas", "Paulinhô" },
	paris = { "Chevalié", "Marquinho", "Hakimy", "Nuno Mendez", "Vitinho", "João Neve", "Fabiano", "Dembelê", "Kvaro" },
	ahli = { "Mendhy", "Demirol", "Ibanhes", "Hawsawy", "Atangano", "Spertsian", "Abu Shamat", "Tony", "Galenno" },
	sundowns = { "Wiliams", "Mudao", "Ndamani", "Modibah", "Mokoen", "Nuno Santo", "Allendi", "Arthur Salles", "Rayner" },
	auckland = { "Masson", "den Heijen", "Robinsen", "Mourdoukas", "Norman", "Baylis", "Carrey", "Fauld", "Fergusson" },
}

---------------------------------------------------------------------
-- boneco articulado (fisica o tempo todo): poses que os "musculos" buscam.
-- Usado pelo servidor (bots) e pelo cliente (o seu boneco).
---------------------------------------------------------------------
C.VEL_BOT = 16      -- velocidade dos bots (gente anda a 20)
C.PONTE_VEL = 30    -- velocidade de lado na ponte do goleiro

C.POSES = { -- graus (X, Y, Z) somados a pose normal de cada junta
	carrinho = { RightHip = { 22, 0, 0 }, RightKnee = { -4, 0, 0 }, LeftHip = { -28, 0, 0 }, LeftKnee = { -105, 0, 0 },
		RightShoulder = { 0, 0, 75 }, LeftShoulder = { 0, 0, -75 }, Neck = { -35, 0, 0 } },
	goleiro = { RightShoulder = { 75, 0, 12 }, LeftShoulder = { 75, 0, -12 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 35, 0, 0 } },
	lateral = { RightShoulder = { 165, 0, -10 }, LeftShoulder = { 165, 0, 10 }, RightElbow = { 45, 0, 0 }, LeftElbow = { 45, 0, 0 } },
	ponte_alta = { RightShoulder = { 172, 0, 0 }, LeftShoulder = { 172, 0, 0 }, RightElbow = { 6, 0, 0 }, LeftElbow = { 6, 0, 0 },
		RightHip = { 8, 0, 0 }, LeftHip = { -6, 0, 0 }, RightKnee = { -18, 0, 0 }, LeftKnee = { -8, 0, 0 }, Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 } },
	ponte_baixa = { RightShoulder = { 165, 0, 0 }, LeftShoulder = { 165, 0, 0 }, RightElbow = { 4, 0, 0 }, LeftElbow = { 4, 0, 0 },
		RightHip = { 2, 0, 0 }, LeftHip = { -2, 0, 0 }, RightKnee = { -6, 0, 0 }, LeftKnee = { -6, 0, 0 }, Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 } },
	chute = { RightHip = { 80, 0, 0 }, RightKnee = { -8, 0, 0 }, LeftHip = { -12, 0, 0 }, LeftKnee = { -25, 0, 0 },
		RightShoulder = { -35, 0, 20 }, LeftShoulder = { 40, 0, -25 }, Waist = { -10, 0, 0 } },
}

local rad, sin, cos = math.rad, math.sin, math.cos
-- t = tempo (s), vel = velocidade no chao, pose = nome em C.POSES ou nil
function C.alvoJunta(nome, t, vel, pose)
	local p = pose and C.POSES[pose]
	if p and p[nome] then
		local g = p[nome]
		return CFrame.Angles(rad(g[1]), rad(g[2]), rad(g[3]))
	end
	local a = math.clamp(vel / 20, 0, 1)
	local fase = t * (5 + vel * 0.32)
	local s = sin(fase)
	if nome == "RightHip" then
		return CFrame.Angles(s * 0.95 * a, 0, 0)
	elseif nome == "LeftHip" then
		return CFrame.Angles(-s * 0.95 * a, 0, 0)
	elseif nome == "RightKnee" then
		return CFrame.Angles(-(0.08 + a * 1.1 * math.max(0, -cos(fase))), 0, 0)
	elseif nome == "LeftKnee" then
		return CFrame.Angles(-(0.08 + a * 1.1 * math.max(0, cos(fase))), 0, 0)
	elseif nome == "RightShoulder" then
		return CFrame.Angles(-s * 0.85 * a, 0, rad(7))
	elseif nome == "LeftShoulder" then
		return CFrame.Angles(s * 0.85 * a, 0, rad(-7))
	elseif nome == "RightElbow" or nome == "LeftElbow" then
		return CFrame.Angles(0.25 + 0.75 * a, 0, 0)
	elseif nome == "Waist" then
		return CFrame.Angles(-0.2 * a + sin(t * 2) * 0.02, 0, 0)
	elseif nome == "Neck" then
		return CFrame.Angles(0.12 * a, 0, 0)
	end
	return CFrame.new()
end


---------------------------------------------------------------------
-- CORPO DO BONECO (desenhado no cliente, em corrente)
-- A bacia fica no LowerTorso fisico; cada pedaco sai da ponta do anterior
-- e so copia o ANGULO da peca fisica. Assim nada fica solto, nunca.
---------------------------------------------------------------------
C.CABELOS = { Color3.fromRGB(28, 22, 18), Color3.fromRGB(60, 38, 22), Color3.fromRGB(110, 70, 35),
	Color3.fromRGB(190, 140, 60), Color3.fromRGB(15, 15, 15) }
C.OMBRO_X = 0.62 -- ombro colado no tronco
C.QUADRIL_X = 0.3 -- pernas juntas
C.RAIO_CABECA = 0.86

-- medidas tiradas das juntas do Roblox (ja na escala do boneco)
function C.corpoMedidas(model)
	local cima, baixo = {}, {}
	for _, m in ipairs(model:GetDescendants()) do
		if m:IsA("Motor6D") and m.Part0 and m.Part1 and m.Name ~= "Root" and m.Name ~= "RootJoint" then
			cima[m.Part1.Name] = m.C1.Position
			baixo[m.Part0.Name] = baixo[m.Part0.Name] or {}
			baixo[m.Part0.Name][m.Name] = m.C0.Position
		end
	end
	local function b(parte, junta, padrao) return (baixo[parte] and baixo[parte][junta]) or padrao end
	local function c(parte, padrao) return cima[parte] or padrao end
	-- braco e coxa saem reto da junta de cima (sem o desvio lateral da junta do Roblox)
	local function reto(parte, padrao) local v = c(parte, padrao) return Vector3.new(0, v.Y, v.Z) end
	local s = 1.18
	local med = {}
	med.cintura = b("LowerTorso", "Waist", Vector3.new(0, 0.2 * s, 0))
	local cinturaUT = c("UpperTorso", Vector3.new(0, -0.8 * s, 0))
	med.pescoco = b("UpperTorso", "Neck", Vector3.new(0, 0.8 * s, 0)) - cinturaUT
	med.ombroY = b("UpperTorso", "RightShoulder", Vector3.new(0, 0.56 * s, 0)).Y - cinturaUT.Y
	med.quadril = b("LowerTorso", "RightHip", Vector3.new(0, -0.2 * s, 0))
	med.cabeca = Vector3.new(0, 0.22, 0) - c("Head", Vector3.new(0, -0.5 * s, 0))
	for _, l in ipairs({ "Left", "Right" }) do
		med[l .. "Braco"] = b(l .. "UpperArm", l .. "Elbow", Vector3.new(0, -0.33 * s, 0)) - reto(l .. "UpperArm", Vector3.new(0, 0.4 * s, 0))
		med[l .. "Antebraco"] = b(l .. "LowerArm", l .. "Wrist", Vector3.new(0, -0.5 * s, 0)) - c(l .. "LowerArm", Vector3.new(0, 0.2 * s, 0))
		med[l .. "Coxa"] = b(l .. "UpperLeg", l .. "Knee", Vector3.new(0, -0.4 * s, 0)) - reto(l .. "UpperLeg", Vector3.new(0, 0.4 * s, 0))
		med[l .. "Canela"] = b(l .. "LowerLeg", l .. "Ankle", Vector3.new(0, -0.55 * s, 0)) - c(l .. "LowerLeg", Vector3.new(0, 0.4 * s, 0))
		med[l .. "Pe"] = c(l .. "Foot", Vector3.new(0, 0.1 * s, 0))
	end
	return med
end

-- lista de pecas do corpo: { nome, forma ("bola"/"bloco"/"tubo"), tamanho, papel da cor }
function C.corpoPecas(med)
	local R = C.RAIO_CABECA
	local P = {}
	local function add(nome, forma, tam, cor) table.insert(P, { nome = nome, forma = forma, tam = tam, cor = cor }) end
	local function tubo(nome, v, g, cor) add(nome, "tubo", Vector3.new(math.max(0.15, v.Magnitude - 0.34), g, g), cor) end
	add("bacia", "bloco", Vector3.new(0.82, med.cintura.Y - med.quadril.Y + 0.15, 0.44), "calcao")
	add("cintura", "bola", Vector3.new(0.5, 0.5, 0.5), "junta")
	add("tronco", "bloco", Vector3.new(0.9, med.pescoco.Y - 0.24, 0.46), "camisa")
	add("pescoco", "bola", Vector3.new(0.42, 0.42, 0.42), "junta")
	add("cabeca", "bola", Vector3.new(R * 2, R * 2, R * 2), "pele")
	add("cabelo", "bola", Vector3.new(R * 2.08, R * 2.08, R * 2.08), "cabelo")
	for _, sx in ipairs({ -1, 1 }) do
		add("olho" .. sx, "bola", Vector3.new(R * 0.22, R * 0.22, R * 0.22), "preto")
		add("sobrancelha" .. sx, "bloco", Vector3.new(R * 0.3, R * 0.06, R * 0.08), "preto")
	end
	add("boca", "bloco", Vector3.new(R * 0.34, R * 0.07, R * 0.08), "preto")
	for _, l in ipairs({ "Left", "Right" }) do
		add(l .. "ombro", "bola", Vector3.new(0.44, 0.44, 0.44), "junta")
		tubo(l .. "braco", med[l .. "Braco"], 0.24, "camisa")
		add(l .. "cotovelo", "bola", Vector3.new(0.36, 0.36, 0.36), "junta")
		tubo(l .. "antebraco", med[l .. "Antebraco"], 0.2, "pele")
		add(l .. "pulso", "bola", Vector3.new(0.3, 0.3, 0.3), "junta")
		add(l .. "mao", "bola", Vector3.new(0.32, 0.32, 0.32), "pele")
		add(l .. "quadril", "bola", Vector3.new(0.46, 0.46, 0.46), "junta")
		tubo(l .. "coxa", med[l .. "Coxa"], 0.3, "calcao")
		add(l .. "joelho", "bola", Vector3.new(0.42, 0.42, 0.42), "junta")
		tubo(l .. "canela", med[l .. "Canela"], 0.24, "meiao")
		add(l .. "tornozelo", "bola", Vector3.new(0.34, 0.34, 0.34), "junta")
		add(l .. "chuteira", "bloco", Vector3.new(0.36, 0.3, 0.88), "chuteira")
	end
	return P
end

local function tuboCF(a, b)
	local d = b - a
	local meio = (a + b) / 2
	if d.Magnitude < 1e-3 then return CFrame.new(meio) end
	local u = d.Unit
	local up = math.abs(u.Z) > 0.95 and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 1)
	-- cilindro do Roblox fica no eixo X
	return CFrame.lookAt(meio, meio + d, up) * CFrame.Angles(0, math.rad(90), 0)
end

-- onde fica cada peca agora. cf[nome da peca fisica] = CFrame da peca fisica.
-- devolve um CFrame por peca, na mesma ordem de C.corpoPecas
function C.corpoPose(med, cf)
	local R = C.RAIO_CABECA
	local out = {}
	local function put(x) table.insert(out, x) end
	local lt = cf.LowerTorso
	local function rot(n) return (cf[n] or lt).Rotation end
	local cintura = (lt * CFrame.new(0, med.cintura.Y, med.cintura.Z)).Position
	local quadrilY = med.quadril.Y
	put(lt * CFrame.new(0, (med.cintura.Y + quadrilY) / 2 - 0.12, 0)) -- bacia
	put(CFrame.new(cintura)) -- cintura
	local U = CFrame.new(cintura) * rot("UpperTorso")
	put(U * CFrame.new(0, med.pescoco.Y / 2, 0)) -- tronco
	local pesc = (U * CFrame.new(0, med.pescoco.Y, 0)).Position
	put(CFrame.new(pesc)) -- pescoco
	local H = CFrame.new(pesc) * rot("Head") * CFrame.new(med.cabeca)
	put(H) -- cabeca
	put(H * CFrame.new(0, R * 0.12, R * 0.08)) -- cabelo
	local function naCasca(x, y)
		local z = -math.sqrt(math.max(0, 1 - x * x - y * y)) * R
		local p = Vector3.new(x * R, y * R, z)
		return H * CFrame.lookAt(p, p * 2)
	end
	for _, sx in ipairs({ -1, 1 }) do
		put(naCasca(sx * 0.3, 0.02) * CFrame.new(0, 0, R * 0.06)) -- olho
		put(naCasca(sx * 0.3, 0.27) * CFrame.Angles(0, 0, math.rad(-sx * 6))) -- sobrancelha
	end
	put(naCasca(0, -0.38)) -- boca
	for _, l in ipairs({ "Left", "Right" }) do
		local sx = l == "Left" and -1 or 1
		local ombro = (U * CFrame.new(sx * C.OMBRO_X, med.ombroY, 0)).Position
		put(CFrame.new(ombro))
		local cot = ombro + rot(l .. "UpperArm"):VectorToWorldSpace(med[l .. "Braco"])
		put(tuboCF(ombro, cot))
		put(CFrame.new(cot))
		local pul = cot + rot(l .. "LowerArm"):VectorToWorldSpace(med[l .. "Antebraco"])
		put(tuboCF(cot, pul))
		put(CFrame.new(pul))
		put(CFrame.new(pul + rot(l .. "Hand"):VectorToWorldSpace(Vector3.new(0, -0.3, 0))))
		local quad = (lt * CFrame.new(sx * C.QUADRIL_X, quadrilY, med.quadril.Z)).Position
		put(CFrame.new(quad))
		local joe = quad + rot(l .. "UpperLeg"):VectorToWorldSpace(med[l .. "Coxa"])
		put(tuboCF(quad, joe))
		put(CFrame.new(joe))
		local tor = joe + rot(l .. "LowerLeg"):VectorToWorldSpace(med[l .. "Canela"])
		put(tuboCF(joe, tor))
		put(CFrame.new(tor))
		put(CFrame.new(tor) * rot(l .. "Foot") * CFrame.new(Vector3.new(0, -0.02, -0.2) - med[l .. "Pe"]))
	end
	return out
end

return C
