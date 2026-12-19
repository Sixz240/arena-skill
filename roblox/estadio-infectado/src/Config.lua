-- ESTÁDIO INFECTADO • configuracao (compartilhada entre servidor e cliente)
local C = {}

C.NOME = "Estádio Infectado"

-- rodada
C.TEMPO_RODADA = 600       -- 10 minutos
C.INTERVALO = 20           -- espera no saguao entre rodadas
C.MIN_JOGADORES = 1        -- da pra jogar sozinho (contra os torcedores bots)

-- torcedores (bots)
C.N_TORCEDORES = 26
C.FRACAO_INFECTADOS = 0.7  -- a maioria ja comeca infectada
C.RAIO_VISAO = 85          -- infectado bot enxerga sobreviventes ate aqui
C.MAX_INFECTADOS_BOT = 40

-- velocidades
C.VEL_SOBREVIVENTE = 16
C.VEL_CORRIDA = 24
C.VEL_INFECTADO_JOGADOR = 18
C.VEL_INFECTADO_BOT = 13
C.VEL_TORCEDOR = 11
C.STAMINA_SEG = 6          -- segundos de corrida com a barra cheia
C.STAMINA_RECARGA = 0.12   -- por segundo (fracao da barra)

-- sobrevivencia
C.FOME_POR_SEG = 0.28      -- 100 de fome dura uns 6 minutos
C.DANO_FOME = 3            -- dano por segundo com a fome zerada
C.RAIO_CONTAGIO = 4        -- encostou (multiplicado pelo tamanho do infectado)

-- gosma roxa e verde
C.GOSMA_ESPALHA_SEG = 40
C.GOSMA_MAX = 26
C.COR_GOSMA_ROXA = Color3.fromRGB(150, 40, 230)
C.COR_GOSMA_VERDE = Color3.fromRGB(60, 235, 90)

-- poderes do infectado (jogador)
C.RECARGA_DUPLICAR = 40
C.MAX_CLONES = 3
C.RECARGA_CRESCER = 35
C.TEMPO_GIGANTE = 12
C.ESCALA_GIGANTE = 2.2

-- sala de som e resgate
C.TEMPO_VINHETA = 25       -- os infectados correm pro campo atras do som
C.RECARGA_VINHETA = 60
C.TEMPO_HINO_ATRAI = 20    -- o hino e alto: os infectados vao pra sala de som!
C.ATRASO_RESGATE = 90      -- helicoptero chega depois de tocar o hino
C.RESGATE_PARADO = 30      -- tempo que o helicoptero espera no campo
C.RAIO_RESGATE = 18

-- itens (pegos encostando; use clicando com o item na mao)
C.ITENS = {
	cachorro = { nome = "Cachorro-quente", tipo = "comida", valor = 35, cor = Color3.fromRGB(205, 120, 60), tam = Vector3.new(2.2, 0.8, 0.9) },
	pipoca = { nome = "Pipoca", tipo = "comida", valor = 20, cor = Color3.fromRGB(250, 235, 170), tam = Vector3.new(1.2, 1.6, 1.2) },
	refri = { nome = "Refrigerante", tipo = "comida", valor = 15, cor = Color3.fromRGB(200, 30, 40), tam = Vector3.new(0.7, 1.4, 0.7) },
	barra = { nome = "Barra de cereal", tipo = "comida", valor = 25, cor = Color3.fromRGB(150, 100, 50), tam = Vector3.new(1.6, 0.3, 0.6) },
	agua = { nome = "Garrafa de água", tipo = "comida", valor = 10, cor = Color3.fromRGB(120, 190, 255), tam = Vector3.new(0.7, 1.6, 0.7) },
	kit = { nome = "Kit médico", tipo = "cura", valor = 50, cor = Color3.fromRGB(240, 240, 240), tam = Vector3.new(1.6, 1, 1.2) },
	energetico = { nome = "Energético", tipo = "energia", valor = 5, cor = Color3.fromRGB(40, 200, 255), tam = Vector3.new(0.6, 1.3, 0.6) },
	lanterna = { nome = "Lanterna", tipo = "lanterna", cor = Color3.fromRGB(40, 40, 44), tam = Vector3.new(0.6, 0.6, 1.8) },
	extintor = { nome = "Extintor", tipo = "extintor", usos = 6, cor = Color3.fromRGB(200, 20, 20), tam = Vector3.new(0.9, 2.2, 0.9) },
}
C.SORTEIO_ITENS = {
	ItemLanchonete = { "cachorro", "cachorro", "pipoca", "refri", "refri", "agua" },
	ItemEnfermaria = { "kit", "kit", "energetico", "agua" },
	ItemLivre = { "barra", "agua", "pipoca", "lanterna", "lanterna", "extintor", "extintor", "energetico", "refri", "kit" },
}

-- sons: coloque aqui o numero (ID) de um audio da Creator Store (0 = sem som)
C.SONS = {
	vinheta = 0,
	hino = 0,
	gerador = 0,
	helicoptero = 0,
	infectado = 0,
	ambiente = 0,
}

return C
