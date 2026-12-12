-- League World Football - cliente (telas, controles e camera)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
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
	if (time.escudoId or 0) > 0 then
		mk("ImageLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			Image = "rbxassetid://" .. time.escudoId, ScaleType = Enum.ScaleType.Fit,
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
local barraLobby = mk("Frame", { Size = UDim2.fromOffset(260, 46), Position = UDim2.fromOffset(14, 64), BackgroundTransparency = 1 }, gui)
mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, barraLobby)

local abrirClube, abrirTimes -- definidos abaixo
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
texto({ Size = UDim2.new(1, -10, 1, -8), Position = UDim2.fromOffset(5, 4), Text = "TEMPORADA 1", TextColor3 = COR.fundo, Font = Enum.Font.GothamBlack, Max = 18 }, tagTemp)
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
	txtCampanha.Text = string.format("V %d, E %d, D %d", cl.v, cl.e, cl.d)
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

remote.OnClientEvent:Connect(function(acao, a, b)
	if acao == "estado" then
		estado = a
		txtMoedas.Text = tostring(a.moedas or 0)
		atualizarTimes()
		if telaClube.Visible then
			if a.club then atualizarClube() else telaClube.Visible = false end
		end
		-- primeira vez sem time: abre a escolha
		if a.carregado and not a.club and not telaTimes.Visible and not telaClube.Visible and not emPartida then
			abrirTimes()
		end
	elseif acao == "placar" then
		placar = a
		if a then
			atualizarPlacar()
		else
			emPartida = false
			hud.Visible = false
			barraLobby.Visible = true
			travado = false
		end
	elseif acao == "entrouPartida" then
		emPartida = true
		meuLado = a
		souGoleiro = b
		telaClube.Visible = false
		telaTimes.Visible = false
		barraLobby.Visible = false
		hud.Visible = true
		atualizarBotoes()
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
ligarBotao(bTravar, alternarTravar)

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
	elseif k == Enum.KeyCode.T then
		alternarTravar()
	elseif k == Enum.KeyCode.LeftShift then
		local _, hum = meuBoneco()
		fazerDrible(hum and hum.MoveDirection or Vector3.zero)
	end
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

player.CharacterAdded:Connect(function()
	caido = false
	travado = false
	atualizarBotoes()
end)

atualizarBotoes()
