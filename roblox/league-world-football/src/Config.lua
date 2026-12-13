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
	{ id = "city", nome = "City England", sigla = "CIT", camisa = hex("98C6EB"), calcao = hex("FFFFFF"), meiao = hex("1C214F"), goleiro = hex("F28C28"), escudoId = 77801364696087, camisaId = 134362843627474, calcaoId = 119639052950268 },
	{ id = "palmeira", nome = "Palmeira de São Paulo", sigla = "PAL", camisa = hex("035F30"), calcao = hex("FFFFFF"), meiao = hex("035F30"), goleiro = hex("222222"), escudoId = 139250974511211, camisaId = 123021536683011, calcaoId = 104695164106204 },
	{ id = "paris", nome = "Paris Saint", sigla = "PAR", camisa = hex("1A2B8C"), calcao = hex("1A2B8C"), meiao = hex("1A2B8C"), goleiro = hex("F5D300"), escudoId = 83412447958300, camisaId = 81963226592760, calcaoId = 104598215594770 },
	{ id = "madrid", nome = "Madrid Bernabéu", sigla = "MAD", camisa = hex("FFFFFF"), calcao = hex("FFFFFF"), meiao = hex("FFFFFF"), goleiro = hex("7A2BBF"), escudoId = 132652548994754, camisaId = 80520097255325, calcaoId = 95807661340918 },
	{ id = "inter", nome = "Inter", sigla = "INT", camisa = hex("0A5BC4"), calcao = hex("111111"), meiao = hex("111111"), goleiro = hex("E8E8E8"), escudoId = 129952856317078, camisaId = 112084406794466, calcaoId = 91117865778615 },
	{ id = "bayern", nome = "Bayern Arena", sigla = "BAY", camisa = hex("DC052D"), calcao = hex("DC052D"), meiao = hex("DC052D"), goleiro = hex("1E9E4A"), escudoId = 90164796472959, camisaId = 96008156796623, calcaoId = 137091076206996 },
	{ id = "ajax", nome = "Johan Ajax", sigla = "AJX", camisa = hex("FFFFFF"), calcao = hex("FFFFFF"), meiao = hex("FFFFFF"), goleiro = hex("222222"), escudoId = 96625099363880, camisaId = 130426551524826, calcaoId = 112244831539761 },
	{ id = "lask", nome = "LASK Black", sigla = "LSK", camisa = hex("111111"), calcao = hex("FFFFFF"), meiao = hex("FFFFFF"), goleiro = hex("2F80ED"), escudoId = 92764058878263, camisaId = 136570506400705, calcaoId = 81125046720457 },
	{ id = "river", nome = "River Monumental RB", sigla = "RIV", camisa = hex("FFFFFF"), calcao = hex("111111"), meiao = hex("FFFFFF"), goleiro = hex("F5D300"), escudoId = 75293372420121, camisaId = 113932242018088, calcaoId = 87678912466513 },
	{ id = "montevideo", nome = "Montevideo", sigla = "MVD", camisa = hex("FFE517"), calcao = hex("111111"), meiao = hex("FFD700"), goleiro = hex("2F80ED"), escudoId = 80270837136550, camisaId = 89069989414317, calcaoId = 86817752157761 },
	{ id = "toluca", nome = "Toluca RGB", sigla = "TOL", camisa = hex("ED1C24"), calcao = hex("ED1C24"), meiao = hex("ED1C24"), goleiro = hex("222222"), escudoId = 116998871934386, camisaId = 127394635249150, calcaoId = 90450536537365 },
	{ id = "miami", nome = "Miami Inter", sigla = "MIA", camisa = hex("FFB0C0"), calcao = hex("FFB0C0"), meiao = hex("FFB0C0"), goleiro = hex("111111"), escudoId = 74335700240513, camisaId = 77084070967748, calcaoId = 94879645951980 },
	{ id = "whitecaps", nome = "Whitecaps BC", sigla = "WBC", camisa = hex("FFFFFF"), calcao = hex("001F5E"), meiao = hex("FFFFFF"), goleiro = hex("F28C28"), escudoId = 121085955314617, camisaId = 117645287320513, calcaoId = 79859020489629 },
	{ id = "santos", nome = "Santos SP", sigla = "SAN", camisa = hex("FFFFFF"), calcao = hex("FFFFFF"), meiao = hex("FFFFFF"), goleiro = hex("222222"), escudoId = 115304984826297, camisaId = 139069027856371, calcaoId = 128343988421715 },
	{ id = "barcelona", nome = "Barcelona Camp Nou RBO", sigla = "BAR", camisa = hex("1D3F9E"), calcao = hex("05003B"), meiao = hex("05003B"), goleiro = hex("F5D300"), escudoId = 88474752945424, camisaId = 100965033022995, calcaoId = 120429575331175 },
	{ id = "liverpool", nome = "Liverpool R", sigla = "LIV", camisa = hex("C8102E"), calcao = hex("C8102E"), meiao = hex("C8102E"), goleiro = hex("1E9E4A"), escudoId = 114661544417304, camisaId = 113089588287837, calcaoId = 133732535469257 },
	{ id = "flamengo", nome = "Flamengo RJ", sigla = "FLA", camisa = hex("E30613"), calcao = hex("FFFFFF"), meiao = hex("E30613"), goleiro = hex("F5D300"), escudoId = 103035088041573, camisaId = 94802319254592, calcaoId = 83133081288402 },
	{ id = "boca", nome = "Bombonera RB", sigla = "BOC", camisa = hex("0A2A7A"), calcao = hex("0A2A7A"), meiao = hex("0A2A7A"), goleiro = hex("F28C28"), escudoId = 103492819091896, camisaId = 70752624043054, calcaoId = 87951419282156 },
	{ id = "atlanta", nome = "Atlanta USA", sigla = "ATL", camisa = hex("D8283A"), calcao = hex("111111"), meiao = hex("111111"), goleiro = hex("F5D300"), escudoId = 107099036399065, camisaId = 98065556435628, calcaoId = 80190517099833 },
	{ id = "mirassol", nome = "Mirassol Centro FC", sigla = "MIR", camisa = hex("FFF200"), calcao = hex("FFF200"), meiao = hex("FFF200"), goleiro = hex("222222"), escudoId = 108635734338907, camisaId = 112320845576159, calcaoId = 128029320151657 },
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
	{ id = "ahli", nome = "Ahli-Jidá", sigla = "AHL", camisa = hex("008456"), calcao = hex("FFFFFF"), meiao = hex("008456"), goleiro = hex("222222"), escudoId = 103919793823774, camisaId = 76231420218950, calcaoId = 115466080914540 },
	{ id = "sundowns", nome = "Sundowns Gauteng", sigla = "SUN", camisa = hex("FFE000"), calcao = hex("1A3FA0"), meiao = hex("FFFFFF"), goleiro = hex("222222"), escudoId = 107314601363440, camisaId = 91513094637239, calcaoId = 72894304616130 },
	{ id = "auckland", nome = "Auckland BB", sigla = "AUC", camisa = hex("0C1F5E"), calcao = hex("050505"), meiao = hex("050505"), goleiro = hex("F5D300"), escudoId = 122320287084425, camisaId = 138073395605766, calcaoId = 100978750209921 },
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
	{ chave = "j1", nome = "COPA ÁFRICA-ÁSIA-PACÍFICO • 1ª FASE", a = "ahli", b = "auckland" },
	{ chave = "j2", nome = "COPA ÁFRICA-ÁSIA-PACÍFICO • FINAL", a = "@j1", b = "sundowns" },
	{ chave = "j3", nome = "DERBY DAS AMÉRICAS", a = "palmeira", b = "toluca" },
	{ chave = "j4", nome = "COPA CHALLENGER", a = "@j2", b = "@j3" },
	{ chave = "j5", nome = "FINAL", a = "paris", b = "@j4" },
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
C.POSES = { -- graus (X, Y, Z) somados a pose normal de cada junta
	carrinho = { RightHip = { 22, 0, 0 }, RightKnee = { -4, 0, 0 }, LeftHip = { -28, 0, 0 }, LeftKnee = { -105, 0, 0 },
		RightShoulder = { 0, 0, 75 }, LeftShoulder = { 0, 0, -75 }, Neck = { -35, 0, 0 } },
	goleiro = { RightShoulder = { 75, 0, 12 }, LeftShoulder = { 75, 0, -12 }, RightElbow = { 35, 0, 0 }, LeftElbow = { 35, 0, 0 } },
	lateral = { RightShoulder = { 165, 0, -10 }, LeftShoulder = { 165, 0, 10 }, RightElbow = { 45, 0, 0 }, LeftElbow = { 45, 0, 0 } },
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

return C
