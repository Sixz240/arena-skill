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
	{ id = "city", nome = "City England", sigla = "CIT", camisa = hex("98C6EB"), calcao = hex("FFFFFF"), meiao = hex("1C214F"), goleiro = hex("F28C28"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "palmeira", nome = "Palmeira de São Paulo", sigla = "PAL", camisa = hex("035F30"), calcao = hex("FFFFFF"), meiao = hex("035F30"), goleiro = hex("222222"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "paris", nome = "Paris Saint", sigla = "PAR", camisa = hex("1A2B8C"), calcao = hex("1A2B8C"), meiao = hex("1A2B8C"), goleiro = hex("F5D300"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "madrid", nome = "Madrid Bernabéu", sigla = "MAD", camisa = hex("FFFFFF"), calcao = hex("FFFFFF"), meiao = hex("FFFFFF"), goleiro = hex("7A2BBF"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "inter", nome = "Inter", sigla = "INT", camisa = hex("0A5BC4"), calcao = hex("111111"), meiao = hex("111111"), goleiro = hex("E8E8E8"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "bayern", nome = "Bayern Arena", sigla = "BAY", camisa = hex("DC052D"), calcao = hex("DC052D"), meiao = hex("DC052D"), goleiro = hex("1E9E4A"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "ajax", nome = "Johan Ajax", sigla = "AJX", camisa = hex("FFFFFF"), calcao = hex("FFFFFF"), meiao = hex("FFFFFF"), goleiro = hex("222222"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "lask", nome = "LASK Black", sigla = "LSK", camisa = hex("111111"), calcao = hex("FFFFFF"), meiao = hex("FFFFFF"), goleiro = hex("2F80ED"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "river", nome = "River Monumental RB", sigla = "RIV", camisa = hex("FFFFFF"), calcao = hex("111111"), meiao = hex("FFFFFF"), goleiro = hex("F5D300"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "montevideo", nome = "Montevideo", sigla = "MVD", camisa = hex("FFE517"), calcao = hex("111111"), meiao = hex("FFD700"), goleiro = hex("2F80ED"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "toluca", nome = "Toluca RGB", sigla = "TOL", camisa = hex("ED1C24"), calcao = hex("ED1C24"), meiao = hex("ED1C24"), goleiro = hex("222222"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "miami", nome = "Miami Inter", sigla = "MIA", camisa = hex("FFB0C0"), calcao = hex("FFB0C0"), meiao = hex("FFB0C0"), goleiro = hex("111111"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "whitecaps", nome = "Whitecaps BC", sigla = "WBC", camisa = hex("FFFFFF"), calcao = hex("001F5E"), meiao = hex("FFFFFF"), goleiro = hex("F28C28"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "santos", nome = "Santos SP", sigla = "SAN", camisa = hex("FFFFFF"), calcao = hex("FFFFFF"), meiao = hex("FFFFFF"), goleiro = hex("222222"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "barcelona", nome = "Barcelona Camp Nou RBO", sigla = "BAR", camisa = hex("1D3F9E"), calcao = hex("05003B"), meiao = hex("05003B"), goleiro = hex("F5D300"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "liverpool", nome = "Liverpool R", sigla = "LIV", camisa = hex("C8102E"), calcao = hex("C8102E"), meiao = hex("C8102E"), goleiro = hex("1E9E4A"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "flamengo", nome = "Flamengo RJ", sigla = "FLA", camisa = hex("E30613"), calcao = hex("FFFFFF"), meiao = hex("E30613"), goleiro = hex("F5D300"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "boca", nome = "Bombonera RB", sigla = "BOC", camisa = hex("0A2A7A"), calcao = hex("0A2A7A"), meiao = hex("0A2A7A"), goleiro = hex("F28C28"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "atlanta", nome = "Atlanta USA", sigla = "ATL", camisa = hex("D8283A"), calcao = hex("111111"), meiao = hex("111111"), goleiro = hex("F5D300"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "mirassol", nome = "Mirassol Centro FC", sigla = "MIR", camisa = hex("FFF200"), calcao = hex("FFF200"), meiao = hex("FFF200"), goleiro = hex("222222"), escudoId = 0, camisaId = 0, calcaoId = 0 },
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
	{ id = "ahli", nome = "Ahli-Jidá", sigla = "AHL", camisa = hex("008456"), calcao = hex("FFFFFF"), meiao = hex("008456"), goleiro = hex("222222"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "sundowns", nome = "Sundowns Gauteng", sigla = "SUN", camisa = hex("FFE000"), calcao = hex("1A3FA0"), meiao = hex("FFFFFF"), goleiro = hex("222222"), escudoId = 0, camisaId = 0, calcaoId = 0 },
	{ id = "auckland", nome = "Auckland BB", sigla = "AUC", camisa = hex("0C1F5E"), calcao = hex("050505"), meiao = hex("050505"), goleiro = hex("F5D300"), escudoId = 0, camisaId = 0, calcaoId = 0 },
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

return C
