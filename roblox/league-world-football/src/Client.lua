-- League World Football - cliente (telas, controles e camera)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local C = require(ReplicatedStorage:WaitForChild("LWFConfig"))
local remote = ReplicatedStorage:WaitForChild("LWFRemote")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

---------------------------------------------------------------------
-- cores e helpers de interface
---------------------------------------------------------------------
local COR = {
	fundo = Color3.fromRGB(12, 19, 31),
	painel = Color3.fromRGB(20, 31, 49),
	painel2 = Color3.fromRGB(28, 43, 66),
	ouro = Color3.fromRGB(242, 183, 5),
	ciano = Color3.fromRGB(64, 196, 255),
	verde = Color3.fromRGB(70, 210, 120),
	texto = Color3.fromRGB(255, 255, 255),
	apagado = Color3.fromRGB(150, 165, 185),
	vermelho = Color3.fromRGB(230, 70, 70),
}

local function mk(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	if pai then o.Parent = pai end
	return o
end

local function canto(o, r)
	mk("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o)
	return o
end

local function borda(o, cor, esp)
	mk("UIStroke", { Color = cor or COR.ouro, Thickness = esp or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	return o
end

local function texto(props, pai)
	local base = {
		BackgroundTransparency = 1,
		TextColor3 = COR.texto,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		Text = "",
	}
	for k, v in pairs(props or {}) do
		if k ~= "Max" then base[k] = v end
	end
	local t = mk("TextLabel", base, pai)
	mk("UITextSizeConstraint", { MaxTextSize = props and props.Max or 28 }, t)
	return t
end

local function botao(props, pai, aoClicar)
	local base = {
		BackgroundColor3 = COR.ouro,
		TextColor3 = COR.fundo,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		AutoButtonColor = true,
		Text = "",
	}
	for k, v in pairs(props or {}) do
		if k ~= "Max" then base[k] = v end
	end
	local b = mk("TextButton", base, pai)
	canto(b, 8)
	mk("UITextSizeConstraint", { MaxTextSize = props and props.Max or 22 }, b)
	mk("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
	if aoClicar then b.Activated:Connect(aoClicar) end
	return b
end

local function contraste(c)
	local l = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
	return l > 0.6 and Color3.fromRGB(15, 20, 30) or Color3.fromRGB(255, 255, 255)
end

local function escudo(time, tamanho, pai)
	local holder = mk("Frame", { Size = UDim2.fromOffset(tamanho, tamanho), BackgroundTransparency = 1 }, pai)
	local idEscudo = ReplicatedStorage:GetAttribute("escudo_" .. time.id) or time.escudoId or 0
	if idEscudo > 0 then
		mk("ImageLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			Image = "rbxassetid://" .. idEscudo, ScaleType = Enum.ScaleType.Fit,
		}, holder)
	else
		local c = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = time.camisa }, holder)
		canto(c, tamanho)
		borda(c, time.calcao, 3)
		texto({ Size = UDim2.fromScale(0.8, 0.4), Position = UDim2.fromScale(0.1, 0.3), Text = time.sigla,
			Font = Enum.Font.GothamBlack, TextColor3 = contraste(time.camisa), Max = 40 }, c)
	end
	return holder
end

---------------------------------------------------------------------
-- tela base (escala para caber em celular e PC)
---------------------------------------------------------------------
local gui = mk("ScreenGui", { Name = "LWF", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))

local palco = mk("Frame", { Name = "Palco", Size = UDim2.fromOffset(1000, 560), AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 }, gui)
local escala = mk("UIScale", { Scale = 1 }, palco)

-- etiqueta de versao (para saber qual arquivo esta rodando)
mk("TextLabel", { Name = "Versao", Size = UDim2.fromOffset(220, 18), Position = UDim2.new(1, -228, 0, 4),
	BackgroundTransparency = 1, Text = "LWF versao 36 (ponte do goleiro, bots mais justos)", TextColor3 = Color3.new(1, 1, 1),
	TextStrokeTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.GothamBold, TextSize = 14 }, gui)

local function ajustarEscala()
	local v = camera.ViewportSize
	escala.Scale = math.min(v.X / 1000, v.Y / 560)
end
ajustarEscala()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustarEscala)

-- moedas (canto inferior esquerdo)
local caixaMoedas = mk("Frame", { Size = UDim2.fromOffset(170, 44), Position = UDim2.new(0, 14, 1, -60),
	BackgroundColor3 = COR.fundo, BackgroundTransparency = 0.15 }, gui)
canto(caixaMoedas, 10)
local bolinha = mk("Frame", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = COR.ouro }, caixaMoedas)
canto(bolinha, 14)
local txtMoedas = texto({ Size = UDim2.new(1, -48, 1, -10), Position = UDim2.fromOffset(44, 5), Text = "0",
	TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, Max = 26 }, caixaMoedas)

-- botoes do lobby (canto superior esquerdo, abaixo dos botoes do Roblox)
local barraLobby = mk("Frame", { Size = UDim2.fromOffset(400, 46), Position = UDim2.fromOffset(14, 64), BackgroundTransparency = 1 }, gui)
mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, barraLobby)

local abrirClube, abrirTimes, abrirMenu -- definidos abaixo
botao({ Size = UDim2.fromOffset(120, 44), Text = "MENU", BackgroundColor3 = COR.verde }, barraLobby, function() abrirMenu() end)
botao({ Size = UDim2.fromOffset(120, 44), Text = "CLUBE" }, barraLobby, function() abrirClube() end)
botao({ Size = UDim2.fromOffset(120, 44), Text = "TIMES", BackgroundColor3 = COR.ciano }, barraLobby, function() abrirTimes() end)

-- mensagem central
local msgCentro = texto({ Size = UDim2.new(0.8, 0, 0, 120), Position = UDim2.fromScale(0.1, 0.28), Text = "",
	Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.2, Max = 64, ZIndex = 20 }, gui)
local msgToken = 0
local function mostrarMsg(t, seg)
	msgToken = msgToken + 1
	local meu = msgToken
	msgCentro.Text = t
	msgCentro.TextTransparency = 0
	msgCentro.TextStrokeTransparency = 0.2
	task.delay(seg or 3, function()
		if msgToken == meu then
			TweenService:Create(msgCentro, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

---------------------------------------------------------------------
-- estado vindo do servidor
---------------------------------------------------------------------
local estado = nil
local emPartida = false
local meuLado = 1
local souGoleiro = false
local possuoBola = false
local placar = nil

---------------------------------------------------------------------
-- tela: escolher time (com contagem de jogadores de cada time)
---------------------------------------------------------------------
local telaTimes = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = COR.fundo, BackgroundTransparency = 0.05, Visible = false }, palco)
canto(telaTimes, 14)
borda(telaTimes, COR.ouro, 2)
texto({ Size = UDim2.new(1, -40, 0, 40), Position = UDim2.fromOffset(20, 14), Text = "ESCOLHA SEU TIME",
	Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Max = 34 }, telaTimes)
texto({ Size = UDim2.new(1, -40, 0, 20), Position = UDim2.fromOffset(20, 54), Text = "Você entra no clube do time e joga as partidas de clubes 9 x 9 com ele.",
	TextColor3 = COR.apagado, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, Max = 18 }, telaTimes)
local fecharTimes = botao({ Size = UDim2.fromOffset(110, 40), Position = UDim2.new(1, -130, 0, 16), Text = "VOLTAR", BackgroundColor3 = COR.texto }, telaTimes)
fecharTimes.Activated:Connect(function() telaTimes.Visible = false end)

local listaTimes = mk("ScrollingFrame", { Size = UDim2.new(1, -40, 1, -100), Position = UDim2.fromOffset(20, 86),
	BackgroundTransparency = 1, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, telaTimes)
mk("UIGridLayout", { CellSize = UDim2.fromOffset(180, 212), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, listaTimes)

local cartoes = {}
for _, t in ipairs(C.Times) do
	local card = mk("Frame", { BackgroundColor3 = COR.painel, LayoutOrder = t.ordem }, listaTimes)
	canto(card, 10)
	local faixa = mk("Frame", { Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = t.camisa, BorderSizePixel = 0 }, card)
	canto(faixa, 3)
	local e = escudo(t, 76, card)
	e.Position = UDim2.new(0.5, -38, 0, 16)
	texto({ Size = UDim2.new(1, -12, 0, 34), Position = UDim2.fromOffset(6, 96), Text = t.nome, Font = Enum.Font.GothamBlack, Max = 17 }, card)
	local membros = texto({ Size = UDim2.new(1, -12, 0, 18), Position = UDim2.fromOffset(6, 132), Text = "0 membros", TextColor3 = COR.ouro, Max = 15 }, card)
	local online = texto({ Size = UDim2.new(1, -12, 0, 16), Position = UDim2.fromOffset(6, 150), Text = "0 online agora", TextColor3 = COR.apagado, Font = Enum.Font.Gotham, Max = 13 }, card)
	local b = botao({ Size = UDim2.new(1, -24, 0, 32), Position = UDim2.new(0, 12, 1, -42), Text = "ENTRAR" }, card)
	b.Activated:Connect(function()
		if estado and estado.club == t.id then
			telaTimes.Visible = false
			abrirClube()
			return
		end
		remote:FireServer("escolherTime", t.id)
		telaTimes.Visible = false
		task.delay(0.4, function() abrirClube() end)
	end)
	cartoes[t.id] = { membros = membros, online = online, botao = b }
end

local function atualizarTimes()
	if not estado then return end
	for _, info in ipairs(estado.times) do
		local c = cartoes[info.id]
		if c then
			c.membros.Text = info.membros .. (info.membros == 1 and " membro" or " membros")
			c.online.Text = info.online .. " online agora"
			if estado.club == info.id then
				c.botao.Text = "SEU TIME"
				c.botao.BackgroundColor3 = COR.verde
			else
				c.botao.Text = estado.club and "TROCAR" or "ENTRAR"
				c.botao.BackgroundColor3 = COR.ouro
			end
		end
	end
end

abrirTimes = function()
	if emPartida then return end
	telaTimes.Visible = true
	atualizarTimes()
end

---------------------------------------------------------------------
-- tela: seu clube
---------------------------------------------------------------------
local telaClube = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, palco)

local topo = mk("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = COR.fundo }, telaClube)
canto(topo, 10)
texto({ Size = UDim2.fromOffset(220, 30), Position = UDim2.fromOffset(18, 11), Text = "SEU CLUBE", Font = Enum.Font.GothamBlack,
	TextXAlignment = Enum.TextXAlignment.Left, Max = 28 }, topo)
local tagTemp = mk("Frame", { Size = UDim2.fromOffset(140, 32), Position = UDim2.fromOffset(420, 10), BackgroundColor3 = COR.ouro }, topo)
canto(tagTemp, 6)
local txtTagTemp = texto({ Size = UDim2.new(1, -10, 1, -8), Position = UDim2.fromOffset(5, 4), Text = "TEMPORADA 1", TextColor3 = COR.fundo, Font = Enum.Font.GothamBlack, Max = 18 }, tagTemp)
local btnVoltar = botao({ Size = UDim2.fromOffset(120, 36), Position = UDim2.new(1, -136, 0, 8), Text = "VOLTAR", BackgroundColor3 = COR.texto }, topo)
btnVoltar.Activated:Connect(function() telaClube.Visible = false end)

-- painel esquerdo
local esq = mk("Frame", { Size = UDim2.new(0.56, -8, 1, -64), Position = UDim2.fromOffset(0, 64), BackgroundColor3 = COR.painel }, telaClube)
canto(esq, 10)
borda(esq, COR.painel2, 2)
local escudoHolder = mk("Frame", { Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(16, 14), BackgroundTransparency = 1 }, esq)
local faixaNome = mk("Frame", { Size = UDim2.new(1, -230, 0, 44), Position = UDim2.fromOffset(112, 16), BackgroundColor3 = COR.ouro }, esq)
canto(faixaNome, 6)
local txtNomeClube = texto({ Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), Text = "", Font = Enum.Font.GothamBlack,
	TextXAlignment = Enum.TextXAlignment.Left, Max = 26 }, faixaNome)
local txtMembros = texto({ Size = UDim2.new(1, -230, 0, 18), Position = UDim2.fromOffset(112, 66), Text = "", TextColor3 = COR.apagado,
	TextXAlignment = Enum.TextXAlignment.Left, Max = 16 }, esq)
local txtCampanha = texto({ Size = UDim2.new(1, -230, 0, 18), Position = UDim2.fromOffset(112, 86), Text = "", TextColor3 = COR.apagado,
	TextXAlignment = Enum.TextXAlignment.Left, Max = 16 }, esq)
local btnSair = botao({ Size = UDim2.fromOffset(100, 34), Position = UDim2.new(1, -112, 0, 16), Text = "SAIR", BackgroundColor3 = COR.texto }, esq)
local btnTrocar = botao({ Size = UDim2.fromOffset(100, 30), Position = UDim2.new(1, -112, 0, 58), Text = "TIMES", BackgroundColor3 = COR.ciano, Max = 16 }, esq)
btnTrocar.Activated:Connect(function() telaClube.Visible = false abrirTimes() end)

local function cartaoAba(y, titulo)
	local f = mk("Frame", { Size = UDim2.new(1, -28, 0, 112), Position = UDim2.fromOffset(14, y), BackgroundColor3 = COR.painel2 }, esq)
	canto(f, 8)
	borda(f, Color3.fromRGB(60, 80, 110), 2)
	local tag = mk("Frame", { Size = UDim2.fromOffset(170, 34), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = COR.texto }, f)
	canto(tag, 4)
	texto({ Size = UDim2.new(1, -12, 1, -8), Position = UDim2.fromOffset(6, 4), Text = titulo, TextColor3 = COR.fundo, Font = Enum.Font.GothamBlack, Max = 22 }, tag)
	return f
end

local abaMembros = cartaoAba(116, "MEMBROS")
local txtMembrosOnline = texto({ Size = UDim2.new(1, -200, 1, -20), Position = UDim2.fromOffset(190, 10), Text = "", Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Max = 15 }, abaMembros)
local txtMembrosQtd = texto({ Size = UDim2.fromOffset(170, 26), Position = UDim2.fromOffset(10, 52), Text = "", TextColor3 = COR.ouro,
	TextXAlignment = Enum.TextXAlignment.Left, Max = 18 }, abaMembros)

local abaUniforme = cartaoAba(236, "UNIFORMES")
local kitHolder = mk("Frame", { Size = UDim2.new(1, -200, 1, -20), Position = UDim2.fromOffset(190, 10), BackgroundTransparency = 1 }, abaUniforme)

local abaCofre = cartaoAba(356, "COFRE")
local txtCofre = texto({ Size = UDim2.fromOffset(200, 34), Position = UDim2.fromOffset(10, 56), Text = "0", TextColor3 = COR.ouro,
	TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, Max = 28 }, abaCofre)
texto({ Size = UDim2.new(1, -230, 1, -20), Position = UDim2.fromOffset(220, 10), Text = "Cada vitória do clube coloca " .. C.COFRE_VITORIA .. " moedas no cofre.",
	TextColor3 = COR.apagado, Font = Enum.Font.Gotham, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Max = 15 }, abaCofre)

-- painel direito: elenco 9 x 9
local dir = mk("Frame", { Size = UDim2.new(0.44, -8, 1, -64), Position = UDim2.new(0.56, 8, 0, 64), BackgroundColor3 = COR.painel }, telaClube)
canto(dir, 10)
borda(dir, COR.painel2, 2)
local tagPartida = mk("Frame", { Size = UDim2.fromOffset(250, 34), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = COR.texto }, dir)
canto(tagPartida, 4)
texto({ Size = UDim2.new(1, -12, 1, -8), Position = UDim2.fromOffset(6, 4), Text = "PARTIDA DE CLUBES 9 X 9", TextColor3 = COR.fundo, Font = Enum.Font.GothamBlack, Max = 20 }, tagPartida)
local txtFila = texto({ Size = UDim2.new(1, -280, 0, 24), Position = UDim2.fromOffset(272, 17), Text = "", TextColor3 = COR.verde,
	TextXAlignment = Enum.TextXAlignment.Left, Max = 15 }, dir)
texto({ Size = UDim2.new(1, -24, 0, 16), Position = UDim2.fromOffset(12, 52), Text = "UM GOLEIRO, 90 MINUTOS, BOTS COMPLETAM AS VAGAS",
	TextColor3 = COR.apagado, TextXAlignment = Enum.TextXAlignment.Left, Max = 13 }, dir)
local txtElenco = texto({ Size = UDim2.new(1, -24, 0, 32), Position = UDim2.fromOffset(12, 74), Text = "ELENCO 0 DE 9", TextColor3 = COR.ouro,
	Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Max = 28 }, dir)
local txtAviso = texto({ Size = UDim2.new(1, -24, 0, 40), Position = UDim2.fromOffset(12, 108), Text = "", TextColor3 = COR.texto, Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Max = 14 }, dir)

local slotsFrame = mk("Frame", { Size = UDim2.new(1, -24, 0, 170), Position = UDim2.fromOffset(12, 152), BackgroundTransparency = 1 }, dir)
local slots = {}
for i = 0, 8 do
	local linhaN = i <= 4 and 0 or 1
	local col = i <= 4 and i or (i - 4)
	local f = mk("Frame", { Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(col * 76, linhaN * 86), BackgroundColor3 = COR.painel2 }, slotsFrame)
	canto(f, 6)
	local st = mk("UIStroke", { Color = i == 0 and COR.ouro or Color3.fromRGB(200, 210, 225), Thickness = 2 }, f)
	local img = mk("ImageLabel", { Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3), BackgroundTransparency = 1, Image = "" }, f)
	local bot = texto({ Size = UDim2.new(1, -10, 0, 22), Position = UDim2.new(0, 5, 0.5, -11), Text = "", TextColor3 = COR.apagado, Font = Enum.Font.GothamBlack, Max = 16 }, f)
	local nome = texto({ Size = UDim2.new(1, 10, 0, 14), Position = UDim2.new(0, -5, 1, 2), Text = i == 0 and "GOLEIRO" or "JOGADOR",
		TextColor3 = COR.apagado, Max = 11 }, f)
	slots[i] = { frame = f, img = img, bot = bot, nome = nome, stroke = st }
end

local btnGoleiro = botao({ Size = UDim2.new(0.5, -18, 0, 40), Position = UDim2.new(0, 12, 1, -112), Text = "ENTRAR COMO GOLEIRO", BackgroundColor3 = COR.texto, Max = 15 }, dir)
local btnLinha = botao({ Size = UDim2.new(0.5, -18, 0, 40), Position = UDim2.new(0.5, 6, 1, -112), Text = "ENTRAR NA LINHA", BackgroundColor3 = COR.texto, Max = 15 }, dir)
local btnSairElenco = botao({ Size = UDim2.new(1, -24, 0, 40), Position = UDim2.new(0, 12, 1, -112), Text = "SAIR DO ELENCO", BackgroundColor3 = COR.texto, Max = 16, Visible = false }, dir)
local btnBuscar = botao({ Size = UDim2.new(1, 0, 0, 58), Position = UDim2.new(0, 0, 1, -58), Text = "▶  BUSCAR PARTIDA", BackgroundColor3 = COR.verde, Max = 24 }, dir)

btnGoleiro.Activated:Connect(function() remote:FireServer("entrarElenco", "gk") end)
btnLinha.Activated:Connect(function() remote:FireServer("entrarElenco", "linha") end)
btnSairElenco.Activated:Connect(function() remote:FireServer("sairElenco") end)
btnSair.Activated:Connect(function()
	remote:FireServer("sairClube")
	telaClube.Visible = false
	task.delay(0.3, function() abrirTimes() end)
end)
btnBuscar.Activated:Connect(function()
	if not estado or not estado.clube then return end
	if estado.clube.buscando then
		remote:FireServer("cancelar")
	else
		remote:FireServer("buscar")
	end
end)

local thumbsCache = {}
local function thumb(userId)
	if thumbsCache[userId] then return thumbsCache[userId] end
	local ok, url = pcall(function()
		return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
	end)
	if ok then thumbsCache[userId] = url return url end
	return ""
end

local function desenharKit(time)
	for _, ch in ipairs(kitHolder:GetChildren()) do ch:Destroy() end
	local function bloco(x, w, h, cor, rot)
		local b = mk("Frame", { Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, 82 - h), BackgroundColor3 = cor }, kitHolder)
		canto(b, 4)
		borda(b, Color3.fromRGB(0, 0, 0), 1)
		texto({ Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, 2), Text = rot, TextColor3 = COR.apagado, Max = 11 }, b)
		return b
	end
	local cam = bloco(0, 60, 66, time.camisa, "CAMISA")
	local e = escudo(time, 20, cam)
	e.Position = UDim2.fromOffset(34, 8)
	bloco(72, 50, 40, time.calcao, "CALÇÃO")
	bloco(134, 30, 52, time.meiao, "MEIÃO")
	bloco(176, 60, 66, time.goleiro, "GOLEIRO")
end

local ultimoKit = nil
local function atualizarClube()
	if not estado then return end
	local cl = estado.clube
	if not cl then return end
	local time = C.PorId[cl.id]
	if ultimoKit ~= cl.id then
		ultimoKit = cl.id
		for _, ch in ipairs(escudoHolder:GetChildren()) do ch:Destroy() end
		escudo(time, 84, escudoHolder)
		desenharKit(time)
		faixaNome.BackgroundColor3 = time.camisa
		txtNomeClube.TextColor3 = contraste(time.camisa)
	end
	txtNomeClube.Text = string.upper(time.nome)
	txtMembros.Text = string.format("%d MEMBROS, %d ONLINE", cl.membros, cl.online)
	txtCampanha.Text = string.format("V %d, E %d, D %d   •   TÍTULOS %d", cl.v, cl.e, cl.d, cl.titulos or 0)
	txtMembrosQtd.Text = string.format("%d, %d ONLINE", cl.membros, cl.online)
	txtMembrosOnline.Text = table.concat(cl.membrosOnline or {}, "\n")
	txtCofre.Text = tostring(cl.cofre) .. " moedas"
	txtFila.Text = "● " .. cl.fila .. (cl.fila == 1 and " CLUBE NA FILA" or " CLUBES NA FILA")

	local el = cl.elenco
	local nLinha = #el.linha
	local temGk = el.gk ~= nil
	local humanos = nLinha + (temGk and 1 or 0)
	txtElenco.Text = "ELENCO " .. humanos .. " DE 9"

	local souGk = temGk and el.gk.userId == player.UserId
	local souLinha = false
	for _, p in ipairs(el.linha) do
		if p.userId == player.UserId then souLinha = true end
	end
	local estou = souGk or souLinha

	-- aviso no estilo pedido: quantos faltam / goleiro bot / vagas de bot
	local linhas = {}
	if nLinha < C.MIN_LINHA then
		local falta = C.MIN_LINHA - nLinha
		table.insert(linhas, string.format("MAIS %d %s NA LINHA PARA BUSCAR PARTIDA (MÍNIMO %d).", falta, falta == 1 and "MEMBRO" or "MEMBROS", C.MIN_LINHA))
	else
		table.insert(linhas, "PRONTO PARA BUSCAR PARTIDA!")
	end
	local bots = 9 - humanos
	if not temGk then
		table.insert(linhas, "GOLEIRO BOT NO GOL. " .. bots .. (bots == 1 and " VAGA SERÁ BOT." or " VAGAS SERÃO BOTS."))
	elseif bots > 0 then
		table.insert(linhas, bots .. (bots == 1 and " VAGA SERÁ BOT." or " VAGAS SERÃO BOTS."))
	else
		table.insert(linhas, "TIME COMPLETO, SEM BOTS.")
	end
	txtAviso.Text = table.concat(linhas, "\n")

	-- vagas
	local function preencher(s, p, papel)
		if p then
			s.img.Image = thumb(p.userId)
			s.bot.Text = ""
			s.nome.Text = p.nome
			s.nome.TextColor3 = COR.texto
		else
			s.img.Image = ""
			s.bot.Text = "BOT"
			s.nome.Text = papel
			s.nome.TextColor3 = COR.apagado
		end
	end
	preencher(slots[0], el.gk, "GOLEIRO")
	for i = 1, 8 do
		preencher(slots[i], el.linha[i], "JOGADOR")
	end

	-- botoes
	btnGoleiro.Visible = not estou
	btnLinha.Visible = not estou
	btnSairElenco.Visible = estou
	btnGoleiro.AutoButtonColor = not temGk
	btnGoleiro.BackgroundTransparency = temGk and 0.6 or 0
	btnLinha.BackgroundTransparency = nLinha >= C.MAX_LINHA and 0.6 or 0
	if cl.emPartida then
		btnBuscar.Text = "PARTIDA EM ANDAMENTO"
		btnBuscar.BackgroundColor3 = COR.apagado
	elseif cl.buscando then
		btnBuscar.Text = cl.partidaRolando and "NA FILA (AGUARDANDO O CAMPO)" or "BUSCANDO...  (TOQUE PARA CANCELAR)"
		btnBuscar.BackgroundColor3 = COR.ouro
	elseif nLinha >= C.MIN_LINHA and estou then
		btnBuscar.Text = "▶  BUSCAR PARTIDA"
		btnBuscar.BackgroundColor3 = COR.verde
	else
		btnBuscar.Text = estou and "AGUARDANDO JOGADORES" or "ENTRE NO ELENCO"
		btnBuscar.BackgroundColor3 = COR.apagado
	end
end

abrirClube = function()
	if emPartida then return end
	if not estado or not estado.club then
		abrirTimes()
		return
	end
	telaTimes.Visible = false
	telaClube.Visible = true
	atualizarClube()
end


---------------------------------------------------------------------
-- relogio da temporada
---------------------------------------------------------------------
local fimRecebido, fimEm = 0, 0
local function textoFimTemporada()
	local resta = math.max(0, fimEm - (os.clock() - fimRecebido))
	local dias = math.floor(resta / 86400)
	local horas = math.floor((resta % 86400) / 3600)
	local mins = math.floor((resta % 3600) / 60)
	if dias > 0 then return string.format("TERMINA EM %d D %d H", dias, horas) end
	if horas > 0 then return string.format("TERMINA EM %d H %d MIN", horas, mins) end
	return string.format("TERMINA EM %d MIN", mins)
end

---------------------------------------------------------------------
-- tela: menu principal
---------------------------------------------------------------------
local telaMenu = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = COR.fundo, BackgroundTransparency = 0.05, Visible = false }, palco)
canto(telaMenu, 14)
borda(telaMenu, COR.ouro, 2)
texto({ Size = UDim2.new(1, -60, 0, 70), Position = UDim2.fromOffset(30, 40), Text = "LEAGUE WORLD FOOTBALL", TextColor3 = COR.ouro,
	Font = Enum.Font.GothamBlack, Max = 60 }, telaMenu)
local txtMenuTemp = texto({ Size = UDim2.new(1, -60, 0, 26), Position = UDim2.fromOffset(30, 112), Text = "TEMPORADA 1",
	TextColor3 = COR.apagado, Max = 22 }, telaMenu)
local txtMenuClube = texto({ Size = UDim2.new(1, -60, 0, 24), Position = UDim2.fromOffset(30, 140), Text = "",
	TextColor3 = COR.texto, Font = Enum.Font.Gotham, Max = 20 }, telaMenu)

local function botaoMenu(y, titulo, sub, cor, acao)
	local b = botao({ Size = UDim2.fromOffset(460, 70), Position = UDim2.new(0.5, -230, 0, y), Text = "", BackgroundColor3 = cor }, telaMenu, acao)
	texto({ Size = UDim2.new(1, -30, 0, 34), Position = UDim2.fromOffset(15, 7), Text = titulo, TextColor3 = COR.fundo, Font = Enum.Font.GothamBlack, Max = 30 }, b)
	texto({ Size = UDim2.new(1, -30, 0, 18), Position = UDim2.fromOffset(15, 44), Text = sub, TextColor3 = COR.fundo, Font = Enum.Font.GothamBold, Max = 15 }, b)
	return b
end

local abrirLiga, abrirInter, telaInter -- definidos abaixo
botaoMenu(174, "▶  JOGAR", "LIGA, TABELA E BUSCAR PARTIDA", COR.verde, function() abrirLiga() end)
botaoMenu(252, "🏆  INTERCONTINENTAL DE CLUBES", "MODO ESPECIAL: 6 CAMPEÕES, MATA-MATA", COR.ouro, function() abrirInter() end)
botaoMenu(330, "CLUBE", "ELENCO 9 X 9, MEMBROS, UNIFORMES E COFRE", COR.texto, function() telaMenu.Visible = false abrirClube() end)
botaoMenu(408, "TIMES", "ESCOLHER OU TROCAR DE TIME", COR.ciano, function() telaMenu.Visible = false abrirTimes() end)
local btnFecharMenu = botao({ Size = UDim2.fromOffset(200, 40), Position = UDim2.new(0.5, -100, 1, -64), Text = "ANDAR NO LOBBY", BackgroundColor3 = COR.texto }, telaMenu)
btnFecharMenu.Activated:Connect(function() telaMenu.Visible = false end)

---------------------------------------------------------------------
-- tela: liga (tabela com os 20 times)
---------------------------------------------------------------------
local telaLiga = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, palco)
local topoLiga = mk("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = COR.fundo }, telaLiga)
canto(topoLiga, 10)
texto({ Size = UDim2.fromOffset(120, 30), Position = UDim2.fromOffset(18, 11), Text = "LIGA", Font = Enum.Font.GothamBlack,
	TextXAlignment = Enum.TextXAlignment.Left, Max = 28 }, topoLiga)
local tagLiga = mk("Frame", { Size = UDim2.fromOffset(150, 32), Position = UDim2.fromOffset(130, 10), BackgroundColor3 = COR.ouro }, topoLiga)
canto(tagLiga, 6)
local txtTagLiga = texto({ Size = UDim2.new(1, -10, 1, -8), Position = UDim2.fromOffset(5, 4), Text = "TEMPORADA 1", TextColor3 = COR.fundo, Font = Enum.Font.GothamBlack, Max = 18 }, tagLiga)
local txtFimLiga = texto({ Size = UDim2.fromOffset(300, 28), Position = UDim2.fromOffset(296, 12), Text = "", TextXAlignment = Enum.TextXAlignment.Left, Max = 20 }, topoLiga)
local btnVoltarLiga = botao({ Size = UDim2.fromOffset(120, 36), Position = UDim2.new(1, -136, 0, 8), Text = "VOLTAR", BackgroundColor3 = COR.texto }, topoLiga)
btnVoltarLiga.Activated:Connect(function() telaLiga.Visible = false abrirMenu() end)

local tabelaF = mk("Frame", { Size = UDim2.new(0.66, -8, 1, -64), Position = UDim2.fromOffset(0, 64), BackgroundColor3 = COR.painel }, telaLiga)
canto(tabelaF, 10)
borda(tabelaF, COR.painel2, 2)
local COLS = { { "#", 30 }, { "", 34 }, { "TIME", 230 }, { "P", 44 }, { "J", 38 }, { "V", 38 }, { "E", 38 }, { "D", 38 }, { "GP", 40 }, { "GC", 40 }, { "SG", 44 } }
local function linhaTabela(pai, y, h, cor)
	local f = mk("Frame", { Size = UDim2.new(1, -16, 0, h), Position = UDim2.fromOffset(8, y), BackgroundColor3 = cor or COR.painel2, BackgroundTransparency = cor and 0 or 1 }, pai)
	canto(f, 5)
	local cels = {}
	local x = 6
	for i, c in ipairs(COLS) do
		local t = texto({ Size = UDim2.fromOffset(c[2], h - 8), Position = UDim2.fromOffset(x, 4), Text = c[1],
			TextXAlignment = i == 3 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center, Max = 16 }, f)
		cels[i] = t
		x = x + c[2] + 2
	end
	return f, cels
end
local _, cab = linhaTabela(tabelaF, 8, 28)
for _, c in ipairs(cab) do c.TextColor3 = COR.apagado end
cab[4].TextColor3 = COR.ouro

local rolagem = mk("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -44), Position = UDim2.fromOffset(0, 40), BackgroundTransparency = 1,
	ScrollBarThickness = 6, CanvasSize = UDim2.fromOffset(0, #C.Times * 32 + 8) }, tabelaF)
local linhasLiga = {}
for i = 1, #C.Times do
	local f, cels = linhaTabela(rolagem, (i - 1) * 32 + 2, 30, i % 2 == 0 and COR.painel2 or COR.painel)
	local st = mk("UIStroke", { Color = COR.ouro, Thickness = 2, Enabled = false }, f)
	local escudoSlot = mk("Frame", { Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(6 + 30 + 2 + 5, 3), BackgroundTransparency = 1 }, f)
	cels[2].Text = ""
	linhasLiga[i] = { frame = f, cels = cels, stroke = st, escudo = escudoSlot, id = nil }
end

-- painel lateral da liga
local ladoLiga = mk("Frame", { Size = UDim2.new(0.34, -8, 1, -64), Position = UDim2.new(0.66, 8, 0, 64), BackgroundColor3 = COR.painel }, telaLiga)
canto(ladoLiga, 10)
borda(ladoLiga, COR.painel2, 2)
local tagSeu = mk("Frame", { Size = UDim2.fromOffset(150, 30), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = COR.texto }, ladoLiga)
canto(tagSeu, 4)
texto({ Size = UDim2.new(1, -12, 1, -8), Position = UDim2.fromOffset(6, 4), Text = "SEU CLUBE", TextColor3 = COR.fundo, Font = Enum.Font.GothamBlack, Max = 18 }, tagSeu)
local escudoLiga = mk("Frame", { Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(12, 52), BackgroundTransparency = 1 }, ladoLiga)
local txtLigaNome = texto({ Size = UDim2.new(1, -100, 0, 40), Position = UDim2.fromOffset(90, 54), Text = "", Font = Enum.Font.GothamBlack,
	TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Max = 18 }, ladoLiga)
local txtLigaPos = texto({ Size = UDim2.new(1, -100, 0, 24), Position = UDim2.fromOffset(90, 96), Text = "", TextColor3 = COR.ouro,
	TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, Max = 20 }, ladoLiga)
texto({ Size = UDim2.new(1, -24, 0, 56), Position = UDim2.fromOffset(12, 134), Text = "VITÓRIA = 3 PONTOS\nEMPATE = 1 PONTO\nDERROTA = 0 PONTOS",
	TextColor3 = COR.apagado, TextXAlignment = Enum.TextXAlignment.Left, Max = 15 }, ladoLiga)
local txtLigaCampeao = texto({ Size = UDim2.new(1, -24, 0, 36), Position = UDim2.fromOffset(12, 194), Text = "", TextColor3 = COR.texto,
	Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Max = 14 }, ladoLiga)
local txtLigaStatus = texto({ Size = UDim2.new(1, -24, 0, 36), Position = UDim2.fromOffset(12, 234), Text = "", TextColor3 = COR.verde,
	Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Max = 14 }, ladoLiga)
local btnLigaElenco = botao({ Size = UDim2.new(1, -24, 0, 40), Position = UDim2.new(0, 12, 1, -112), Text = "ELENCO DO CLUBE", BackgroundColor3 = COR.texto, Max = 16 }, ladoLiga)
btnLigaElenco.Activated:Connect(function() telaLiga.Visible = false abrirClube() end)
local btnLigaBuscar = botao({ Size = UDim2.new(1, 0, 0, 58), Position = UDim2.new(0, 0, 1, -58), Text = "▶  BUSCAR PARTIDA", BackgroundColor3 = COR.verde, Max = 22 }, ladoLiga)
btnLigaBuscar.Activated:Connect(function()
	if not estado or not estado.clube then abrirTimes() return end
	local cl = estado.clube
	local estou = (cl.elenco.gk and cl.elenco.gk.userId == player.UserId)
	for _, p in ipairs(cl.elenco.linha) do
		if p.userId == player.UserId then estou = true end
	end
	if not estou or #cl.elenco.linha < C.MIN_LINHA then
		telaLiga.Visible = false
		abrirClube()
	elseif cl.buscando then
		remote:FireServer("cancelar")
	else
		remote:FireServer("buscar")
	end
end)

local escudoLigaId = nil
local function atualizarLiga()
	if not estado or not estado.liga then return end
	local meu = estado.club
	for i, row in ipairs(estado.liga) do
		local L = linhasLiga[i]
		if L then
			local t = C.PorId[row.id]
			local c = L.cels
			c[1].Text = tostring(i)
			c[3].Text = t.nome
			c[4].Text = tostring(row.p)
			c[5].Text = tostring(row.j)
			c[6].Text = tostring(row.v)
			c[7].Text = tostring(row.e)
			c[8].Text = tostring(row.d)
			c[9].Text = tostring(row.gp)
			c[10].Text = tostring(row.gc)
			local sg = row.gp - row.gc
			c[11].Text = (sg > 0 and "+" or "") .. sg
			c[4].Font = Enum.Font.GothamBlack
			c[4].TextColor3 = COR.ouro
			L.stroke.Enabled = (row.id == meu)
			if L.id ~= row.id then
				L.id = row.id
				for _, ch in ipairs(L.escudo:GetChildren()) do ch:Destroy() end
				escudo(t, 24, L.escudo)
			end
			if row.id == meu then
				txtLigaPos.Text = i .. "º LUGAR  •  " .. row.p .. (row.p == 1 and " PONTO" or " PONTOS")
			end
		end
	end
	local temp = estado.temporada
	if temp then
		txtTagLiga.Text = "TEMPORADA " .. temp.numero
		local campeao = temp.ultimoCampeao and C.PorId[temp.ultimoCampeao]
		txtLigaCampeao.Text = campeao and ("ÚLTIMO CAMPEÃO: " .. string.upper(campeao.nome)) or "O 1º LUGAR NO FIM DA TEMPORADA GANHA O TÍTULO E " .. C.PREMIO_CAMPEAO .. " MOEDAS NO COFRE."
	end
	if meu then
		local t = C.PorId[meu]
		txtLigaNome.Text = string.upper(t.nome)
		if escudoLigaId ~= meu then
			escudoLigaId = meu
			for _, ch in ipairs(escudoLiga:GetChildren()) do ch:Destroy() end
			escudo(t, 70, escudoLiga)
		end
		local cl = estado.clube
		if cl then
			local n = #cl.elenco.linha + (cl.elenco.gk and 1 or 0)
			if cl.emPartida then
				txtLigaStatus.Text = "SEU CLUBE ESTÁ JOGANDO AGORA."
				btnLigaBuscar.Text = "PARTIDA EM ANDAMENTO"
				btnLigaBuscar.BackgroundColor3 = COR.apagado
			elseif cl.buscando then
				txtLigaStatus.Text = "BUSCANDO ADVERSÁRIO... ELENCO " .. n .. " DE 9"
				btnLigaBuscar.Text = "CANCELAR BUSCA"
				btnLigaBuscar.BackgroundColor3 = COR.ouro
			elseif #cl.elenco.linha >= C.MIN_LINHA then
				txtLigaStatus.Text = "ELENCO " .. n .. " DE 9  •  PRONTO PARA JOGAR"
				btnLigaBuscar.Text = "▶  BUSCAR PARTIDA"
				btnLigaBuscar.BackgroundColor3 = COR.verde
			else
				txtLigaStatus.Text = "ELENCO " .. n .. " DE 9  •  PRECISA DE " .. C.MIN_LINHA .. " NA LINHA"
				btnLigaBuscar.Text = "MONTAR ELENCO"
				btnLigaBuscar.BackgroundColor3 = COR.texto
			end
		end
	else
		txtLigaNome.Text = "SEM CLUBE"
		txtLigaPos.Text = ""
		txtLigaStatus.Text = "ESCOLHA UM TIME PARA JOGAR A LIGA."
		btnLigaBuscar.Text = "ESCOLHER TIME"
		btnLigaBuscar.BackgroundColor3 = COR.ciano
	end
end

abrirLiga = function()
	if emPartida then return end
	telaMenu.Visible = false
	telaClube.Visible = false
	telaTimes.Visible = false
	telaLiga.Visible = true
	atualizarLiga()
end

local function atualizarMenu()
	if not estado then return end
	if estado.temporada then
		txtMenuTemp.Text = "TEMPORADA " .. estado.temporada.numero .. "   •   " .. textoFimTemporada()
	end
	if estado.club then
		local t = C.PorId[estado.club]
		local pos = "-"
		for i, row in ipairs(estado.liga or {}) do
			if row.id == estado.club then pos = i .. "º lugar, " .. row.p .. " pontos" end
		end
		txtMenuClube.Text = "Seu clube: " .. t.nome .. "  (" .. pos .. ")"
	else
		txtMenuClube.Text = "Você ainda não tem clube. Toque em TIMES para escolher."
	end
end

abrirMenu = function()
	if emPartida then return end
	if telaInter then telaInter.Visible = false end
	telaClube.Visible = false
	telaTimes.Visible = false
	telaLiga.Visible = false
	telaMenu.Visible = true
	atualizarMenu()
end

task.spawn(function()
	while true do
		task.wait(1)
		if telaLiga.Visible then txtFimLiga.Text = textoFimTemporada() end
		if telaMenu.Visible then atualizarMenu() end
	end
end)


---------------------------------------------------------------------
-- tela: INTERCONTINENTAL DE CLUBES
---------------------------------------------------------------------
local interEstado = nil
telaInter = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, palco)
local topoInter = mk("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = COR.fundo }, telaInter)
canto(topoInter, 10)
borda(topoInter, COR.ouro, 2)
texto({ Size = UDim2.fromOffset(560, 30), Position = UDim2.fromOffset(18, 11), Text = "🏆 INTERCONTINENTAL DE CLUBES", TextColor3 = COR.ouro,
	Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Max = 26 }, topoInter)
local btnVoltarInter = botao({ Size = UDim2.fromOffset(120, 36), Position = UDim2.new(1, -136, 0, 8), Text = "VOLTAR", BackgroundColor3 = COR.texto }, topoInter)
btnVoltarInter.Activated:Connect(function() telaInter.Visible = false abrirMenu() end)

-- escolha do time
local escolhaInter = mk("Frame", { Size = UDim2.new(1, 0, 1, -64), Position = UDim2.fromOffset(0, 64), BackgroundColor3 = COR.painel }, telaInter)
canto(escolhaInter, 10)
texto({ Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 10), Text = "ESCOLHA O SEU TIME. VOCÊ JOGA COM QUEM ESTÁ COM A BOLA.",
	Max = 18 }, escolhaInter)
for i, id in ipairs(C.INTER_TIMES) do
	local t = C.PorId[id]
	local col, lin = (i - 1) % 3, math.floor((i - 1) / 3)
	local card = botao({ Size = UDim2.fromOffset(300, 200), Position = UDim2.fromOffset(28 + col * 318, 46 + lin * 216), Text = "",
		BackgroundColor3 = COR.painel2 }, escolhaInter, function()
		remote:FireServer("interEscolher", id)
	end)
	local slot = mk("Frame", { Size = UDim2.fromOffset(110, 110), Position = UDim2.new(0.5, -55, 0, 12), BackgroundTransparency = 1 }, card)
	escudo(t, 110, slot)
	local faixa = mk("Frame", { Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 130), BackgroundColor3 = t.camisa }, card)
	canto(faixa, 6)
	texto({ Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), Text = string.upper(t.nome), TextColor3 = contraste(t.camisa),
		Font = Enum.Font.GothamBlack, Max = 18 }, faixa)
	texto({ Size = UDim2.new(1, -10, 0, 18), Position = UDim2.fromOffset(5, 172), Text = "FORÇA " .. (C.INTER_FORCA[id] or 75),
		TextColor3 = COR.apagado, Max = 14 }, card)
end

-- chave
local chaveInter = mk("Frame", { Size = UDim2.new(1, 0, 1, -64), Position = UDim2.fromOffset(0, 64), BackgroundTransparency = 1, Visible = false }, telaInter)
local listaJogos = mk("Frame", { Size = UDim2.new(0.66, -8, 1, 0), BackgroundColor3 = COR.painel }, chaveInter)
canto(listaJogos, 10)
local linhasInter = {}
for i = 1, #C.INTER_CHAVE do
	local f = mk("Frame", { Size = UDim2.new(1, -20, 0, 82), Position = UDim2.fromOffset(10, 10 + (i - 1) * 94), BackgroundColor3 = COR.painel2 }, listaJogos)
	canto(f, 8)
	local st = mk("UIStroke", { Color = COR.ouro, Thickness = 3, Enabled = false }, f)
	local fase = texto({ Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(10, 4), Text = "", TextColor3 = COR.ouro, Max = 14 }, f)
	local escA = mk("Frame", { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(12, 28), BackgroundTransparency = 1 }, f)
	local escB = mk("Frame", { Size = UDim2.fromOffset(44, 44), Position = UDim2.new(1, -56, 0, 28), BackgroundTransparency = 1 }, f)
	local nA = texto({ Size = UDim2.new(0.5, -110, 0, 30), Position = UDim2.fromOffset(62, 34), Text = "", TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, Max = 17 }, f)
	local nB = texto({ Size = UDim2.new(0.5, -110, 0, 30), Position = UDim2.new(0.5, 48, 0, 34), Text = "", TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.GothamBlack, Max = 17 }, f)
	local pl = texto({ Size = UDim2.fromOffset(96, 34), Position = UDim2.new(0.5, -48, 0, 26), Text = "", TextColor3 = COR.ouro, Font = Enum.Font.GothamBlack, Max = 26 }, f)
	local pen = texto({ Size = UDim2.fromOffset(120, 14), Position = UDim2.new(0.5, -60, 0, 62), Text = "", TextColor3 = COR.apagado, Max = 12 }, f)
	linhasInter[i] = { stroke = st, fase = fase, escA = escA, escB = escB, nA = nA, nB = nB, pl = pl, pen = pen }
end

local ladoInter = mk("Frame", { Size = UDim2.new(0.34, -8, 1, 0), Position = UDim2.new(0.66, 8, 0, 0), BackgroundColor3 = COR.painel }, chaveInter)
canto(ladoInter, 10)
local escMeuInter = mk("Frame", { Size = UDim2.fromOffset(110, 110), Position = UDim2.new(0.5, -55, 0, 14), BackgroundTransparency = 1 }, ladoInter)
local txtMeuInter = texto({ Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 130), Text = "", Font = Enum.Font.GothamBlack, Max = 20 }, ladoInter)
local txtStatusInter = texto({ Size = UDim2.new(1, -20, 0, 70), Position = UDim2.fromOffset(10, 160), Text = "", TextColor3 = COR.ouro,
	Font = Enum.Font.GothamBlack, TextWrapped = true, Max = 18 }, ladoInter)
texto({ Size = UDim2.new(1, -20, 0, 90), Position = UDim2.fromOffset(10, 234), TextWrapped = true, TextColor3 = COR.apagado, Font = Enum.Font.Gotham, Max = 13,
	Text = "Você controla o jogador com a seta ▼.\nPassou a bola? Você vira quem recebeu.\nSem a bola: TROCAR [C] pega o jogador mais perto dela.\nEmpate no mata-mata vai para os pênaltis." }, ladoInter)
local btnInterJogar = botao({ Size = UDim2.new(1, 0, 0, 58), Position = UDim2.new(0, 0, 1, -58), Text = "▶  JOGAR", BackgroundColor3 = COR.verde, Max = 22 }, ladoInter)
local btnInterNovo = botao({ Size = UDim2.new(1, -24, 0, 36), Position = UDim2.new(0, 12, 1, -104), Text = "TROCAR DE TIME / RECOMEÇAR", BackgroundColor3 = COR.texto, Max = 14 }, ladoInter)
btnInterNovo.Activated:Connect(function() remote:FireServer("interSair") end)

local function limpar(f) for _, c in ipairs(f:GetChildren()) do if not c:IsA("UIStroke") then c:Destroy() end end end

local function atualizarInter()
	local e = interEstado
	escolhaInter.Visible = (e == nil)
	chaveInter.Visible = (e ~= nil)
	if not e then return end
	local meu = C.PorId[e.meu]
	limpar(escMeuInter)
	escudo(meu, 110, escMeuInter)
	txtMeuInter.Text = string.upper(meu.nome)
	for i, j in ipairs(e.jogos) do
		local L = linhasInter[i]
		local def = C.INTER_CHAVE[i]
		L.fase.Text = j.nome .. ((def and def.estadio) and ("  •  🏟️ " .. string.upper(def.estadio)) or "")
		L.stroke.Enabled = j.proximo
		limpar(L.escA) limpar(L.escB)
		local ta, tb = j.a and C.PorId[j.a], j.b and C.PorId[j.b]
		if ta then escudo(ta, 44, L.escA) end
		if tb then escudo(tb, 44, L.escB) end
		L.nA.Text = ta and ta.nome or "A DEFINIR"
		L.nB.Text = tb and tb.nome or "A DEFINIR"
		L.nA.TextColor3 = (j.a == e.meu) and COR.verde or COR.texto
		L.nB.TextColor3 = (j.b == e.meu) and COR.verde or COR.texto
		L.pl.Text = j.ga and (j.ga .. " x " .. j.gb) or "x"
		L.pen.Text = j.pa and ("pênaltis " .. j.pa .. " x " .. j.pb) or ""
	end
	if e.fim then
		local c = e.campeao and C.PorId[e.campeao]
		if e.campeao == e.meu then
			txtStatusInter.Text = "🏆 CAMPEÃO DO INTERCONTINENTAL DE CLUBES! +" .. C.INTER_PREMIO_CAMPEAO .. " MOEDAS"
		else
			txtStatusInter.Text = (e.eliminado and "ELIMINADO.\n" or "") .. "CAMPEÃO: " .. (c and string.upper(c.nome) or "-")
		end
		btnInterJogar.Text = "NOVO TORNEIO"
		btnInterJogar.BackgroundColor3 = COR.ouro
	else
		local prox
		for _, j in ipairs(e.jogos) do if j.proximo then prox = j end end
		if prox then
			local adv = (prox.a == e.meu) and prox.b or prox.a
			txtStatusInter.Text = "PRÓXIMO: " .. prox.nome .. "\nCONTRA " .. string.upper(C.PorId[adv].nome)
		end
		btnInterJogar.Text = e.campoLivre and "▶  JOGAR" or "▶  JOGAR (CAMPO OCUPADO)"
		btnInterJogar.BackgroundColor3 = COR.verde
	end
end

btnInterJogar.Activated:Connect(function()
	if interEstado and interEstado.fim then
		remote:FireServer("interSair")
	else
		remote:FireServer("interJogar")
	end
end)

abrirInter = function()
	if emPartida then return end
	telaMenu.Visible = false
	telaClube.Visible = false
	telaTimes.Visible = false
	telaLiga.Visible = false
	telaInter.Visible = true
	atualizarInter()
	remote:FireServer("interVer")
end

---------------------------------------------------------------------
-- HUD da partida
---------------------------------------------------------------------
local hud = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, gui)

local placarF = mk("Frame", { Size = UDim2.fromOffset(330, 40), Position = UDim2.new(0.5, -165, 0, 10), BackgroundTransparency = 1 }, hud)
local caixaA = mk("Frame", { Size = UDim2.fromOffset(110, 34), Position = UDim2.fromOffset(0, 3), BackgroundColor3 = COR.ciano }, placarF)
canto(caixaA, 4)
local txtA = texto({ Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), Text = "", Font = Enum.Font.GothamBlack, Max = 20 }, caixaA)
local golsA = mk("Frame", { Size = UDim2.fromOffset(46, 40), Position = UDim2.fromOffset(117, 0), BackgroundColor3 = COR.texto }, placarF)
canto(golsA, 4)
local txtGA = texto({ Size = UDim2.new(1, 0, 1, -4), Position = UDim2.fromOffset(0, 2), Text = "0", TextColor3 = COR.fundo, Font = Enum.Font.GothamBlack, Max = 30 }, golsA)
local golsB = mk("Frame", { Size = UDim2.fromOffset(46, 40), Position = UDim2.fromOffset(167, 0), BackgroundColor3 = COR.texto }, placarF)
canto(golsB, 4)
local txtGB = texto({ Size = UDim2.new(1, 0, 1, -4), Position = UDim2.fromOffset(0, 2), Text = "0", TextColor3 = COR.fundo, Font = Enum.Font.GothamBlack, Max = 30 }, golsB)
local caixaB = mk("Frame", { Size = UDim2.fromOffset(110, 34), Position = UDim2.fromOffset(220, 3), BackgroundColor3 = COR.vermelho }, placarF)
canto(caixaB, 4)
local txtB = texto({ Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), Text = "", Font = Enum.Font.GothamBlack, Max = 20 }, caixaB)
local minutoF = mk("Frame", { Size = UDim2.fromOffset(60, 22), Position = UDim2.new(0.5, -30, 0, 52), BackgroundColor3 = COR.fundo, BackgroundTransparency = 0.2 }, hud)
canto(minutoF, 4)
local txtMin = texto({ Size = UDim2.new(1, 0, 1, -4), Position = UDim2.fromOffset(0, 2), Text = "0'", Max = 16 }, minutoF)
local txtEstadio = texto({ Size = UDim2.fromOffset(360, 18), Position = UDim2.new(0.5, -180, 0, 78), Text = "", TextColor3 = COR.ouro, Max = 14 }, hud)
mk("UIStroke", { Thickness = 1.5, Color = Color3.new(0, 0, 0) }, txtEstadio)

local function atualizarPlacar()
	if not placar then return end
	local ta, tb = C.PorId[placar.a], C.PorId[placar.b]
	txtA.Text = placar.siglaA
	txtB.Text = placar.siglaB
	caixaA.BackgroundColor3 = ta.camisa
	caixaB.BackgroundColor3 = tb.camisa
	txtA.TextColor3 = contraste(ta.camisa)
	txtB.TextColor3 = contraste(tb.camisa)
	txtGA.Text = tostring(placar.ga)
	txtGB.Text = tostring(placar.gb)
	txtMin.Text = placar.minuto .. "'"
	txtEstadio.Text = (placar.estadio and placar.estadio ~= "") and ("🏟️ " .. string.upper(placar.estadio)) or ""
end

-- botoes de acao (lado direito)
local acoesF = mk("Frame", { Size = UDim2.fromOffset(300, 300), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -130, 1, -24), BackgroundTransparency = 1 }, hud)
local escalaAcoes = mk("UIScale", { Scale = 1 }, acoesF)
local function ajustarAcoes()
	local v = camera.ViewportSize
	escalaAcoes.Scale = math.clamp(math.min(v.X / 1000, v.Y / 520), 0.6, 1.2)
end
ajustarAcoes()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustarAcoes)

local teclado = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled

local function botaoAcao(nome, tecla, tamanho, pos, cor)
	local b = mk("TextButton", { Size = UDim2.fromOffset(tamanho, tamanho), Position = pos, BackgroundColor3 = cor or COR.texto,
		Text = "", AutoButtonColor = false }, acoesF)
	canto(b, tamanho)
	borda(b, COR.fundo, 3)
	texto({ Size = UDim2.new(0.86, 0, 0.3, 0), Position = UDim2.fromScale(0.07, 0.35), Text = nome, TextColor3 = COR.fundo, Font = Enum.Font.GothamBlack, Max = 18 }, b)
	if teclado and tecla then
		texto({ Size = UDim2.new(1, 0, 0.2, 0), Position = UDim2.fromScale(0, 0.68), Text = "[" .. tecla .. "]", TextColor3 = COR.fundo, Max = 12 }, b)
	end
	return b
end

local bChutar = botaoAcao("CHUTAR", "F / clique", 104, UDim2.fromOffset(40, 120), COR.verde)
local bChapeu = botaoAcao("CHAPÉU", "E", 76, UDim2.fromOffset(170, 40), COR.verde)
local bRoubar = botaoAcao("ROUBAR", "R", 76, UDim2.fromOffset(88, 26), COR.texto)
local bCarrinho = botaoAcao("CARRINHO", "Q", 76, UDim2.fromOffset(0, 230), COR.texto)
local bPedir = botaoAcao("PEDIR", "G", 50, UDim2.fromOffset(200, -40), COR.texto)
local bTravar = botaoAcao("TRAVAR", "T", 50, UDim2.fromOffset(256, -40), COR.texto)
local bTrocar = botaoAcao("TROCAR", "C", 64, UDim2.fromOffset(100, 236), COR.ouro)
-- goleiro: ponte alta e ponte baixa (direcao = para onde voce esta andando)
local bPonte = botaoAcao("PONTE", "Z", 84, UDim2.fromOffset(-100, 40), COR.ouro)
local bPonteBaixa = botaoAcao("P. BAIXA", "X", 84, UDim2.fromOffset(-100, 140), COR.ouro)
bPonte.Visible = false
bPonteBaixa.Visible = false
bTrocar.Visible = false
local modoInter = false
local txtControle = texto({ Size = UDim2.fromOffset(320, 22), Position = UDim2.new(0.5, -160, 0, 54), Text = "", TextColor3 = COR.ouro,
	TextStrokeTransparency = 0.3, Font = Enum.Font.GothamBlack, Max = 18 }, hud)

-- pad de drible
local padDrible = mk("Frame", { Size = UDim2.fromOffset(96, 96), Position = UDim2.fromOffset(168, 150), BackgroundColor3 = COR.fundo, BackgroundTransparency = 0.45 }, acoesF)
canto(padDrible, 48)
borda(padDrible, COR.texto, 2)
local knob = mk("Frame", { Size = UDim2.fromOffset(38, 38), Position = UDim2.new(0.5, -19, 0.5, -19), BackgroundColor3 = COR.texto, BackgroundTransparency = 0.2 }, padDrible)
canto(knob, 19)
texto({ Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, 2), Text = teclado and "DRIBLE [Shift]" or "DRIBLE", TextColor3 = COR.texto, TextStrokeTransparency = 0.4, Max = 13 }, padDrible)

-- barra de forca do chute
local barraForca = mk("Frame", { Size = UDim2.fromOffset(150, 16), Position = UDim2.fromOffset(17, 92), BackgroundColor3 = COR.fundo, Visible = false }, acoesF)
canto(barraForca, 6)
borda(barraForca, COR.texto, 2)
local enchimento = mk("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = COR.ouro }, barraForca)
canto(enchimento, 6)
local txtAltura = texto({ Size = UDim2.fromOffset(150, 14), Position = UDim2.fromOffset(0, -16), Text = "", TextStrokeTransparency = 0.3, Max = 12 }, barraForca)

local function acender(b, sim)
	b.BackgroundTransparency = sim and 0 or 0.55
end

local travado = false
local function atualizarBotoes()
	acender(bChutar, possuoBola)
	acender(bChapeu, possuoBola)
	acender(bRoubar, not possuoBola)
	acender(bCarrinho, true)
	acender(bPedir, not possuoBola)
	local ch = player.Character
	local gk = emPartida and ch ~= nil and ch:GetAttribute("LWFGk") == true
	bPonte.Visible = gk
	bPonteBaixa.Visible = gk
	bTravar.BackgroundColor3 = travado and COR.ouro or COR.texto
end

---------------------------------------------------------------------
-- personagem: ragdoll e impulsos (o cliente controla o proprio boneco)
---------------------------------------------------------------------
local caido = false

local function meuBoneco()
	local ch = player.Character
	if not ch then return nil end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local root = ch:FindFirstChild("HumanoidRootPart")
	if not hum or not root then return nil end
	return ch, hum, root
end

local function impulso(dirMundo, vel, dur)
	local _, _, root = meuBoneco()
	if not root then return end
	local att = root:FindFirstChild("LWFAttCli") or mk("Attachment", { Name = "LWFAttCli" }, root)
	local lv = mk("LinearVelocity", {
		Attachment0 = att, RelativeTo = Enum.ActuatorRelativeTo.World,
		MaxForce = 40000, VectorVelocity = dirMundo * vel,
		ForceLimitMode = Enum.ForceLimitMode.PerAxis,
		MaxAxesForce = Vector3.new(40000, 0, 40000),
	}, root)
	task.delay(dur, function() lv:Destroy() end)
end

local function olharPlano()
	local l = camera.CFrame.LookVector
	local f = Vector3.new(l.X, 0, l.Z)
	if f.Magnitude < 1e-3 then return Vector3.new(0, 0, -1) end
	return f.Unit
end

local function direcaoChute()
	local l = camera.CFrame.LookVector
	local f = olharPlano()
	-- camera um pouco para baixo = rasteiro; olhando reto ou para cima = bola alta
	local elev = math.clamp((l.Y + 0.28) * 1.5, 0, 0.85)
	return (f + Vector3.new(0, elev, 0)).Unit, elev
end

-- esconde MENU/CLUBE/TIMES quando alguma tela esta aberta ou em partida
local function atualizarBarra()
	barraLobby.Visible = not emPartida and not (telaTimes.Visible or telaClube.Visible
		or telaMenu.Visible or telaLiga.Visible or telaInter.Visible)
end
for _, t in ipairs({ telaTimes, telaClube, telaMenu, telaLiga, telaInter }) do
	t:GetPropertyChangedSignal("Visible"):Connect(atualizarBarra)
end
atualizarBarra()

remote.OnClientEvent:Connect(function(acao, a, b)
	if acao == "estado" then
		local primeira = (estado == nil)
		estado = a
		txtMoedas.Text = tostring(a.moedas or 0)
		if a.temporada then
			fimEm = a.temporada.fimEm
			fimRecebido = os.clock()
		end
		atualizarTimes()
		if telaClube.Visible then
			if a.club then atualizarClube() else telaClube.Visible = false end
		end
		if telaLiga.Visible then atualizarLiga() end
		if a.temporada then txtTagTemp.Text = "TEMPORADA " .. a.temporada.numero end
		if telaMenu.Visible then atualizarMenu() end
		-- primeira vez: sem time abre a escolha, com time abre o menu
		if primeira and a.carregado and not emPartida then
			if a.club then abrirMenu() else abrirTimes() end
		end
	elseif acao == "placar" then
		placar = a
		if a then
			atualizarPlacar()
		else
			emPartida = false
			hud.Visible = false
			atualizarBarra()
			travado = false
			modoInter = false
			bTrocar.Visible = false
			txtControle.Text = ""
		end
	elseif acao == "entrouPartida" then
		emPartida = true
		meuLado = a
		souGoleiro = b
		telaClube.Visible = false
		telaTimes.Visible = false
		telaMenu.Visible = false
		telaLiga.Visible = false
		telaInter.Visible = false
		atualizarBarra()
		hud.Visible = true
		atualizarBotoes()
	elseif acao == "controle" then
		modoInter = true
		souGoleiro = a
		bTrocar.Visible = true
		txtControle.Text = "VOCÊ: " .. tostring(b)
		caido = false
		task.defer(function()
			local _, hum = meuBoneco()
			if hum then camera.CameraSubject = hum end
		end)
	elseif acao == "inter" then
		interEstado = a
		atualizarInter()
		if not emPartida and not telaMenu.Visible and not telaLiga.Visible and not telaClube.Visible and not telaTimes.Visible then
			telaInter.Visible = true
		end
	elseif acao == "posse" then
		possuoBola = (a ~= nil and a == player.UserId)
		atualizarBotoes()
	elseif acao == "msg" then
		mostrarMsg(a, b)
	elseif acao == "ragdoll" then
		local _, hum = meuBoneco()
		if not hum then return end
		caido = a
		if a then
			hum:ChangeState(Enum.HumanoidStateType.Physics)
		else
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
end)

-- mantem o estado Physics enquanto estiver caido
RunService.Heartbeat:Connect(function()
	if caido then
		local _, hum = meuBoneco()
		if hum and hum:GetState() ~= Enum.HumanoidStateType.Physics then
			hum:ChangeState(Enum.HumanoidStateType.Physics)
		end
	end
end)

---------------------------------------------------------------------
-- acoes
---------------------------------------------------------------------
local carregando = false
local inicioCarga = 0
local entradaChute = nil
local TEMPO_CARGA = 1.1

local function comecarChute(input)
	if not emPartida or caido then return end
	carregando = true
	inicioCarga = os.clock()
	entradaChute = input
	barraForca.Visible = true
end

local function soltarChute()
	if not carregando then return end
	carregando = false
	entradaChute = nil
	barraForca.Visible = false
	local power = math.clamp((os.clock() - inicioCarga) / TEMPO_CARGA, 0.08, 1)
	local d = direcaoChute()
	remote:FireServer("chutar", power, d)
end

local function fazerChapeu()
	if emPartida and not caido then remote:FireServer("chapeu") end
end

local function fazerRoubar()
	if emPartida and not caido then remote:FireServer("roubar") end
end

local ultimoCarrinho = 0
local function fazerCarrinho()
	if not emPartida or caido then return end
	if os.clock() - ultimoCarrinho < 1.6 then return end
	ultimoCarrinho = os.clock()
	local _, hum, root = meuBoneco()
	if not root then return end
	local f = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection.Unit or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	root.CFrame = CFrame.lookAt(root.Position, root.Position + f)
	impulso(f, 52, 0.4)
	-- para a animacao de correr para a pose do carrinho aparecer limpa
	local animador = hum:FindFirstChildOfClass("Animator")
	if animador then
		for _, t in ipairs(animador:GetPlayingAnimationTracks()) do t:Stop(0.05) end
	end
	remote:FireServer("carrinho")
end

local ultimoDrible = 0
local function fazerDrible(dirMundo)
	if not emPartida or caido then return end
	if os.clock() - ultimoDrible < 0.7 then return end
	ultimoDrible = os.clock()
	if dirMundo.Magnitude < 0.1 then
		local _, _, root = meuBoneco()
		if not root then return end
		dirMundo = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	impulso(dirMundo.Unit, 46, 0.18)
	remote:FireServer("drible")
end

local ultimaPonte = 0
local function souGoleiro()
	local ch = player.Character
	return ch and ch:GetAttribute("LWFGk") == true
end
local function fazerPonte(tipo)
	if not emPartida or caido or not souGoleiro() then return end
	if os.clock() - ultimaPonte < 1.3 then return end
	ultimaPonte = os.clock()
	local _, hum, root = meuBoneco()
	if not root then return end
	local d = hum.MoveDirection
	d = Vector3.new(d.X, 0, d.Z)
	if d.Magnitude > 0.2 then
		d = d.Unit
		impulso(d, C.PONTE_VEL, 0.32)
	else
		d = Vector3.zero
	end
	if tipo == "alta" then
		root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 26, root.AssemblyLinearVelocity.Z)
	end
	local animador = hum:FindFirstChildOfClass("Animator")
	if animador then
		for _, t in ipairs(animador:GetPlayingAnimationTracks()) do t:Stop(0.05) end
	end
	remote:FireServer("ponte", tipo, d)
end

local function fazerPedir()
	if emPartida then remote:FireServer("pedir") end
end

local function alternarTravar()
	travado = not travado
	local _, hum = meuBoneco()
	if hum then hum.AutoRotate = not travado end
	atualizarBotoes()
end

-- toque / clique nos botoes
local function ligarBotao(b, aoApertar)
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			aoApertar(input)
		end
	end)
end

ligarBotao(bChutar, function(input) comecarChute(input) end)
ligarBotao(bChapeu, fazerChapeu)
ligarBotao(bRoubar, fazerRoubar)
ligarBotao(bCarrinho, fazerCarrinho)
ligarBotao(bPedir, fazerPedir)
ligarBotao(bPonte, function() fazerPonte("alta") end)
task.spawn(function()
	while true do
		task.wait(0.5)
		local ch = player.Character
		local gk = emPartida and ch ~= nil and ch:GetAttribute("LWFGk") == true
		if bPonte.Visible ~= gk then bPonte.Visible = gk bPonteBaixa.Visible = gk end
	end
end)
ligarBotao(bPonteBaixa, function() fazerPonte("baixa") end)
ligarBotao(bTravar, alternarTravar)
ligarBotao(bTrocar, function() if modoInter then remote:FireServer("trocar") end end)

-- pad de drible
local entradaPad = nil
local origemPad = nil
local vetorPad = Vector2.zero
padDrible.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		entradaPad = input
		origemPad = Vector2.new(input.Position.X, input.Position.Y)
		vetorPad = Vector2.zero
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if entradaPad and (input == entradaPad or (input.UserInputType == Enum.UserInputType.MouseMovement and entradaPad.UserInputType == Enum.UserInputType.MouseButton1)) then
		local p = Vector2.new(input.Position.X, input.Position.Y)
		local d = p - origemPad
		if d.Magnitude > 40 then d = d.Unit * 40 end
		vetorPad = d
		knob.Position = UDim2.new(0.5, -19 + d.X * 0.7, 0.5, -19 + d.Y * 0.7)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if entradaChute and input == entradaChute then
		soltarChute()
	end
	if entradaChute and entradaChute.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1 then
		soltarChute()
	end
	if entradaPad and (input == entradaPad or (input.UserInputType == Enum.UserInputType.MouseButton1 and entradaPad.UserInputType == Enum.UserInputType.MouseButton1)) then
		entradaPad = nil
		knob.Position = UDim2.new(0.5, -19, 0.5, -19)
		if vetorPad.Magnitude > 12 then
			local f = olharPlano()
			local direita = Vector3.new(-f.Z, 0, f.X)
			local dm = direita * vetorPad.X + f * (-vetorPad.Y)
			fazerDrible(dm)
		end
	end
	if input.KeyCode == Enum.KeyCode.F then soltarChute() end
end)

-- teclado / mouse (PC)
UserInputService.InputBegan:Connect(function(input, processado)
	if processado or not emPartida then return end
	local k = input.KeyCode
	if k == Enum.KeyCode.F then
		comecarChute(input)
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		comecarChute(input)
	elseif k == Enum.KeyCode.E then
		fazerChapeu()
	elseif k == Enum.KeyCode.R then
		fazerRoubar()
	elseif k == Enum.KeyCode.Q then
		fazerCarrinho()
	elseif k == Enum.KeyCode.G then
		fazerPedir()
	elseif k == Enum.KeyCode.Z then
		fazerPonte("alta")
	elseif k == Enum.KeyCode.X then
		fazerPonte("baixa")
	elseif k == Enum.KeyCode.T then
		alternarTravar()
	elseif k == Enum.KeyCode.C and modoInter then
		remote:FireServer("trocar")
	elseif k == Enum.KeyCode.LeftShift then
		local _, hum = meuBoneco()
		fazerDrible(hum and hum.MoveDirection or Vector3.zero)
	end
end)


---------------------------------------------------------------------
-- CORPO DO BONECO: desenhado aqui, em corrente (bacia -> tronco -> cabeca/bracos,
-- bacia -> pernas). Cada pedaco sai da ponta do anterior, entao nunca fica solto,
-- mesmo que a fisica do Roblox jogue a peca invisivel para outro lugar.
---------------------------------------------------------------------
local pastaCorpos = Instance.new("Folder")
pastaCorpos.Name = "LWFCorpos"
pastaCorpos.Parent = workspace
local CORES_FIXAS = {
	pele = Color3.fromRGB(242, 242, 242), junta = Color3.fromRGB(140, 146, 158),
	preto = Color3.fromRGB(20, 20, 24), chuteira = Color3.fromRGB(25, 25, 28),
}
local FISICAS = { "LowerTorso", "UpperTorso", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand",
	"RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
	"RightUpperLeg", "RightLowerLeg", "RightFoot" }
local corpos = {} -- [model] = { med, pecas = {Part}, specs, tronco }

local function estampaCorpo(tronco, nome, face, x, y, tam)
	local old = tronco:FindFirstChild(nome)
	if old then old:Destroy() end
	local sg = Instance.new("SurfaceGui")
	sg.Name = nome
	sg.Face = face
	sg.CanvasSize = Vector2.new(120, 160)
	sg.LightInfluence = 0.6
	sg.Parent = tronco
	local h = Instance.new("Frame")
	h.BackgroundTransparency = 1
	h.AnchorPoint = Vector2.new(0.5, 0.5)
	h.Position = UDim2.fromOffset(x, y)
	h.Size = UDim2.fromOffset(tam, tam)
	h.Parent = sg
	return h
end

local function corDoPapel(model, papel)
	if CORES_FIXAS[papel] then return CORES_FIXAS[papel] end
	if papel == "cabelo" then return C.CABELOS[model:GetAttribute("LWFCabelo") or 1] or C.CABELOS[1] end
	local fonte = ({ camisa = "UpperTorso", calcao = "LowerTorso", meiao = "LeftLowerLeg" })[papel]
	local p = fonte and model:FindFirstChild(fonte)
	return p and p.Color or Color3.new(1, 1, 1)
end

local function pintarCorpo(model, cp)
	for i, spec in ipairs(cp.specs) do
		cp.pecas[i].Color = corDoPapel(model, spec.cor)
	end
	local tronco = cp.tronco
	local time = C.PorId[model:GetAttribute("LWFTime") or ""]
	if not time then return end
	local gk = model:GetAttribute("LWFGk")
	local e = estampaCorpo(tronco, "LWFEscudo", Enum.NormalId.Front, 84, 48, 34)
	local id = time.escudoId or 0
	if id > 0 then
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = "rbxassetid://" .. id
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = e
	else
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Text = time.sigla
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = gk and time.camisa or time.calcao
		t.Parent = e
	end
	local nb = estampaCorpo(tronco, "LWFNumero", Enum.NormalId.Back, 60, 70, 80)
	local num = Instance.new("TextLabel")
	num.BackgroundTransparency = 1
	num.Size = UDim2.fromScale(1, 1)
	num.Text = tostring(model:GetAttribute("LWFNumero") or (gk and 1 or 10))
	num.TextScaled = true
	num.Font = Enum.Font.GothamBlack
	local c = tronco.Color
	num.TextColor3 = (0.299 * c.R + 0.587 * c.G + 0.114 * c.B) > 0.6 and Color3.fromRGB(20, 20, 24) or Color3.fromRGB(255, 255, 255)
	num.Parent = nb
end

local function removerCorpo(model)
	local cp = corpos[model]
	if not cp then return end
	corpos[model] = nil
	if cp.pasta then cp.pasta:Destroy() end
end

local function criarCorpo(model)
	if corpos[model] or not model:IsDescendantOf(workspace) then return end
	if not model:WaitForChild("LowerTorso", 5) or not model:WaitForChild("UpperTorso", 5) then return end
	task.wait(0.3) -- juntas ja escaladas pelo servidor
	if corpos[model] or not model.Parent then return end
	local med = C.corpoMedidas(model)
	local specs = C.corpoPecas(med)
	local pasta = Instance.new("Folder")
	pasta.Name = model.Name
	local cp = { med = med, specs = specs, pecas = {}, pasta = pasta }
	for i, spec in ipairs(specs) do
		local p = Instance.new("Part")
		p.Name = spec.nome
		p.Shape = spec.forma == "bola" and Enum.PartType.Ball or spec.forma == "tubo" and Enum.PartType.Cylinder or Enum.PartType.Block
		p.Size = spec.tam
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Parent = pasta
		cp.pecas[i] = p
		if spec.nome == "tronco" then cp.tronco = p end
	end
	pasta.Parent = pastaCorpos
	corpos[model] = cp
	pintarCorpo(model, cp)
	for _, at in ipairs({ "LWFTime", "LWFGk", "LWFNumero", "LWFCabelo" }) do
		model:GetAttributeChangedSignal(at):Connect(function()
			if corpos[model] == cp then pintarCorpo(model, cp) end
		end)
	end
	model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then removerCorpo(model) end
	end)
end

CollectionService:GetInstanceAddedSignal("LWFBoneco"):Connect(function(m) task.spawn(criarCorpo, m) end)
CollectionService:GetInstanceRemovedSignal("LWFBoneco"):Connect(removerCorpo)
for _, m in ipairs(CollectionService:GetTagged("LWFBoneco")) do task.spawn(criarCorpo, m) end

-- cores do uniforme mudam (troca de time / goleiro): repinta de vez em quando
task.spawn(function()
	while true do
		task.wait(0.5)
		for model, cp in pairs(corpos) do
			for i, spec in ipairs(cp.specs) do
				if spec.cor == "camisa" or spec.cor == "calcao" or spec.cor == "meiao" then
					cp.pecas[i].Color = corDoPapel(model, spec.cor)
				end
			end
		end
	end
end)

-- animacao: em pe, o corpo e desenhado pela pose (corrida, chute, carrinho...),
-- sem depender da fisica; caido, copia a fisica (molenga de verdade)
local function cfAnimado(model, cf)
	local root = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	local lt = cf.LowerTorso
	if not root or not hum or model:GetAttribute("LWFCaido") then return cf end
	local v = root.AssemblyLinearVelocity
	local vel = Vector3.new(v.X, 0, v.Z).Magnitude
	local pose = model:GetAttribute("LWFPose")
	local t = os.clock() + (model:GetAttribute("LWFFase") or 0)
	local base = CFrame.new(lt.Position) * root.CFrame.Rotation
	if pose == "ponte_alta" or pose == "ponte_baixa" then
		-- goleiro voando de lado com os bracos esticados
		local lado = model:GetAttribute("LWFPonteLado") or 0
		local y = lt.Position.Y
		if pose == "ponte_baixa" then y = root.Position.Y - root.Size.Y / 2 - hum.HipHeight + 0.9 end
		local deita = lado == 0 and (pose == "ponte_baixa" and math.rad(80) or 0) or 0
		base = CFrame.new(lt.Position.X, y, lt.Position.Z) * root.CFrame.Rotation * CFrame.Angles(-deita, 0, -lado * math.rad(pose == "ponte_alta" and 72 or 84))
	elseif pose == "carrinho" then
		-- deitado de costas, deslizando com os pes na frente
		local chao = root.Position.Y - root.Size.Y / 2 - hum.HipHeight
		base = CFrame.new(lt.Position.X, chao + 0.8, lt.Position.Z) * root.CFrame.Rotation * CFrame.Angles(math.rad(72), 0, 0)
	end
	local function A(n) return C.alvoJunta(n, t, vel, pose) end
	local o = { LowerTorso = base }
	o.UpperTorso = base * A("Waist")
	o.Head = o.UpperTorso * A("Neck")
	for _, l in ipairs({ "Left", "Right" }) do
		o[l .. "UpperArm"] = o.UpperTorso * A(l .. "Shoulder")
		o[l .. "LowerArm"] = o[l .. "UpperArm"] * A(l .. "Elbow")
		o[l .. "Hand"] = o[l .. "LowerArm"] * A(l .. "Wrist")
		o[l .. "UpperLeg"] = base * A(l .. "Hip")
		o[l .. "LowerLeg"] = o[l .. "UpperLeg"] * A(l .. "Knee")
		o[l .. "Foot"] = o[l .. "LowerLeg"] * A(l .. "Ankle")
	end
	return o
end

RunService:BindToRenderStep("LWFCorpo", Enum.RenderPriority.Camera.Value + 1, function()
	local todasPecas, todosCF = {}, {}
	for model, cp in pairs(corpos) do
		local cf = {}
		local ok = true
		for _, n in ipairs(FISICAS) do
			local p = model:FindFirstChild(n)
			if p then cf[n] = p.CFrame elseif n == "LowerTorso" then ok = false end
		end
		if ok then
			local lista = C.corpoPose(cp.med, cfAnimado(model, cf))
			for i, x in ipairs(lista) do
				table.insert(todasPecas, cp.pecas[i])
				table.insert(todosCF, x)
			end
		end
	end
	if #todasPecas > 0 then
		workspace:BulkMoveTo(todasPecas, todosCF, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

-- seta em cima do gol que eu ataco (aparece atraves de tudo)
local marcaGol = Instance.new("Part")
marcaGol.Name = "LWFMarcaGol"
marcaGol.Anchored = true
marcaGol.CanCollide = false
marcaGol.CanTouch = false
marcaGol.CanQuery = false
marcaGol.Transparency = 1
marcaGol.Size = Vector3.new(1, 1, 1)
marcaGol.Parent = workspace
local bbGol = Instance.new("BillboardGui")
bbGol.Size = UDim2.fromOffset(170, 70)
bbGol.AlwaysOnTop = true
bbGol.LightInfluence = 0
bbGol.Enabled = false
bbGol.Parent = marcaGol
local txtGol = Instance.new("TextLabel")
txtGol.Size = UDim2.fromScale(1, 1)
txtGol.BackgroundTransparency = 1
txtGol.Text = "⬇ GOL ⬇"
txtGol.TextScaled = true
txtGol.Font = Enum.Font.GothamBlack
txtGol.TextColor3 = Color3.fromRGB(255, 214, 10)
txtGol.TextStrokeTransparency = 0
txtGol.Parent = bbGol
RunService.Heartbeat:Connect(function()
	local lado = placar and (placar.ladoHumano or meuLado)
	if not emPartida or not lado then
		bbGol.Enabled = false
		return
	end
	local x = lado == 1 and C.HALF_L or -C.HALF_L
	marcaGol.CFrame = CFrame.new(x, C.ALTURA_CAMPO + 16 + math.sin(os.clock() * 4) * 0.8, 0)
	bbGol.Enabled = true
end)

-- boneco articulado: os "musculos" do meu boneco buscam a pose aqui (sem atraso)
local juntasCache, juntasDe = {}, nil
RunService.Heartbeat:Connect(function()
	local ch = player.Character
	if not ch or ch:GetAttribute("LWFBot") or caido then return end
	if juntasDe ~= ch then
		juntasCache, juntasDe = {}, ch
	end
	-- juntas rigidas do Roblox ficam SEMPRE desligadas no meu boneco (eu simulo a fisica dele);
	-- se alguma religar ou for recriada, o braco fica preso longe do corpo
	for _, m in ipairs(juntasCache) do
		if m.m.Parent == nil then juntasCache = {} break end
		if m.m.Enabled then m.m.Enabled = false end
	end
	if #juntasCache == 0 then
		for _, m in ipairs(ch:GetDescendants()) do
			if m:IsA("Motor6D") and m.Part0 and m.Name ~= "Root" and m.Name ~= "RootJoint" then
				local alvo = m.Part0:FindFirstChild("LWFAlvo_" .. m.Name)
				if alvo then -- so solta a junta depois que a articulacao fisica existe
					m.Enabled = false
					table.insert(juntasCache, { m = m, alvo = alvo })
				end
			end
		end
		if #juntasCache == 0 then return end
	end
	local root = ch:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local v = root.AssemblyLinearVelocity
	local vel = Vector3.new(v.X, 0, v.Z).Magnitude
	local pose = ch:GetAttribute("LWFPose")
	local t = os.clock() + (ch:GetAttribute("LWFFase") or 0)
	for _, j in ipairs(juntasCache) do
		if j.alvo.Parent then
			j.alvo.CFrame = (j.alvo:GetAttribute("Base") or j.m.C0) * C.alvoJunta(j.m.Name, t, vel, pose)
		end
	end
end)

-- a bola no pe de quem eu controlo e desenhada aqui, sem o atraso da internet
local CHAO_CLI = C.ALTURA_CAMPO
RunService.RenderStepped:Connect(function()
	local bola = workspace:FindFirstChild("Bola")
	local dv = bola and bola:FindFirstChild("Dono")
	local meu = player.Character
	if not (dv and meu and dv.Value == meu and bola.Anchored) then return end
	local root = meu:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local S = meu:GetScale()
	local f = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if f.Magnitude < 1e-3 then return end
	f = f.Unit
	local pos
	if bola:GetAttribute("Segura") == "lateral" then
		pos = root.Position + f * 0.35 * S + Vector3.new(0, 2.6 * S, 0)
	elseif souGoleiro then
		pos = root.Position + f * 1.5 * S + Vector3.new(0, 0.35 * S, 0)
	else
		pos = root.Position + f * 2.3 * S + Vector3.new(0, -1.9 * S, 0)
	end
	if pos.Y < CHAO_CLI + 1.1 then pos = Vector3.new(pos.X, CHAO_CLI + 1.1, pos.Z) end
	bola.CFrame = CFrame.new(pos) * bola.CFrame.Rotation
end)

-- barra de forca e camera travada
RunService.RenderStepped:Connect(function()
	if carregando then
		local p = math.clamp((os.clock() - inicioCarga) / TEMPO_CARGA, 0, 1)
		enchimento.Size = UDim2.fromScale(p, 1)
		local _, elev = direcaoChute()
		if elev < 0.08 then
			txtAltura.Text = "RASTEIRO"
		elseif elev < 0.4 then
			txtAltura.Text = "MEIA ALTURA"
		else
			txtAltura.Text = "ALTO"
		end
	end
	if travado and emPartida and not caido then
		local _, hum, root = meuBoneco()
		if root and hum then
			hum.AutoRotate = false
			local f = olharPlano()
			root.CFrame = CFrame.lookAt(root.Position, root.Position + f)
		end
	end
end)

player.CharacterAdded:Connect(function(ch)
	task.defer(function()
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if hum then camera.CameraSubject = hum end
	end)
	caido = false
	travado = false
	atualizarBotoes()
end)

atualizarBotoes()
