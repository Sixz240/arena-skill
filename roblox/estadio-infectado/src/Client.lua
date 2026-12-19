-- ESTÁDIO INFECTADO • cliente (tela, corrida, poderes do infectado, clima)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local ProximityPromptService = game:GetService("ProximityPromptService")

local C = require(ReplicatedStorage:WaitForChild("EIConfig"))
local remote = ReplicatedStorage:WaitForChild("EIRemote")
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "EIHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local ROXO = Color3.fromRGB(150, 40, 230)
local VERDE = Color3.fromRGB(60, 235, 90)
local FUNDO = Color3.fromRGB(14, 10, 20)

local function mk(cls, props, pai)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = pai
	return o
end
local function canto(o, r) mk("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end
local function texto(props, pai)
	local t = mk("TextLabel", { BackgroundTransparency = 1, TextScaled = true, Font = Enum.Font.GothamBold,
		TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.4 }, pai)
	for k, v in pairs(props) do t[k] = v end
	return t
end

-- topo: fase / tempo / objetivo
local topo = mk("Frame", { Size = UDim2.fromOffset(420, 62), Position = UDim2.new(0.5, -210, 0, 46), BackgroundColor3 = FUNDO, BackgroundTransparency = 0.25 }, gui)
canto(topo, 10)
mk("UIStroke", { Color = ROXO, Thickness = 2 }, topo)
local txtFase = texto({ Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 4), Font = Enum.Font.GothamBlack, Text = "" }, topo)
local txtObj = texto({ Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 34), Text = "", TextColor3 = Color3.fromRGB(210, 200, 255) }, topo)

-- mensagem grande no meio
local txtMsg = texto({ Size = UDim2.new(0.8, 0, 0, 90), Position = UDim2.new(0.1, 0, 0.26, 0), Font = Enum.Font.GothamBlack, Text = "",
	TextColor3 = Color3.fromRGB(235, 225, 255), TextStrokeTransparency = 0 }, gui)
local msgAte = 0

-- barras (sobrevivente)
local barras = mk("Frame", { Size = UDim2.fromOffset(230, 66), Position = UDim2.new(0, 16, 1, -150), BackgroundTransparency = 1 }, gui)
local function barra(y, nome, cor)
	local f = mk("Frame", { Size = UDim2.fromOffset(230, 26), Position = UDim2.fromOffset(0, y), BackgroundColor3 = FUNDO, BackgroundTransparency = 0.2 }, barras)
	canto(f, 6)
	local enc = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = cor }, f)
	canto(enc, 6)
	texto({ Size = UDim2.new(1, -10, 1, -4), Position = UDim2.fromOffset(6, 2), Text = nome, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }, f)
	return enc
end
local barFome = barra(0, "🍔 FOME", Color3.fromRGB(230, 150, 40))
local barStamina = barra(34, "🏃 FÔLEGO", Color3.fromRGB(80, 180, 255))

-- botoes
local teclado = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
local function botao(nome, tecla, pos, cor)
	local b = mk("TextButton", { Size = UDim2.fromOffset(96, 96), Position = pos, AnchorPoint = Vector2.new(1, 1), BackgroundColor3 = cor, Text = "", AutoButtonColor = true }, gui)
	canto(b, 48)
	mk("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }, b)
	local t = texto({ Size = UDim2.new(0.86, 0, 0.32, 0), Position = UDim2.fromScale(0.07, 0.3), Text = nome, Font = Enum.Font.GothamBlack }, b)
	local sub = texto({ Size = UDim2.new(0.8, 0, 0.2, 0), Position = UDim2.fromScale(0.1, 0.64), Text = teclado and ("[" .. tecla .. "]") or "" }, b)
	return b, t, sub
end
local bCorrer, _, subCorrer = botao("CORRER", "Shift", UDim2.new(1, -24, 1, -130), Color3.fromRGB(40, 120, 200))
local bDup, _, subDup = botao("DUPLICAR", "Q", UDim2.new(1, -130, 1, -130), ROXO)
local bCresce, _, subCresce = botao("CRESCER", "E", UDim2.new(1, -24, 1, -236), Color3.fromRGB(40, 150, 70))

-- efeito de cor (medo perto de infectado / visao de infectado)
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "EIMedo"
cc.Parent = Lighting
local blur = Instance.new("BlurEffect")
blur.Size = 0
blur.Parent = Lighting

---------------------------------------------------------------------
local stamina = 1
local correndo = false
local recargas = { duplicar = 0, crescer = 0 }
local empurraoAte = 0

local function meuEstado() return player:GetAttribute("EIEstado") or "saguao" end

remote.OnClientEvent:Connect(function(tipo, a, b)
	if tipo == "msg" then
		txtMsg.Text = a
		msgAte = os.clock() + (b or 4)
	elseif tipo == "energia" then
		stamina = 1
	elseif tipo == "recarga" then
		recargas[a] = os.clock() + b
	elseif tipo == "empurrao" then
		empurraoAte = os.clock() + 3
		local ch = player.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		if r and typeof(a) == "Vector3" then r.AssemblyLinearVelocity = Vector3.new(a.X, 0.3, a.Z) * 45 end
	end
end)

local function ligarBotao(b, f)
	b.Activated:Connect(f)
end
ligarBotao(bCorrer, function() correndo = not correndo end)
ligarBotao(bDup, function() remote:FireServer("duplicar") end)
ligarBotao(bCresce, function() remote:FireServer("crescer") end)

UserInputService.InputBegan:Connect(function(input, processado)
	if processado then return end
	local k = input.KeyCode
	if k == Enum.KeyCode.LeftShift or k == Enum.KeyCode.RightShift then
		correndo = true
	elseif k == Enum.KeyCode.Q and meuEstado() == "infectado" then
		remote:FireServer("duplicar")
	elseif k == Enum.KeyCode.E and meuEstado() == "infectado" then
		remote:FireServer("crescer")
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then correndo = false end
end)

-- prompts: cada um aparece so pra quem pode usar
ProximityPromptService.PromptShown:Connect(function(p)
	local so = p:GetAttribute("SoPara")
	if so and so ~= meuEstado() then p.Enabled = false end
end)
task.spawn(function()
	while true do
		task.wait(0.5)
		local e = meuEstado()
		for _, p in ipairs(workspace:WaitForChild("Mapa"):GetDescendants()) do
			if p:IsA("ProximityPrompt") then
				local so = p:GetAttribute("SoPara")
				if so then p.Enabled = (so == e) end
			end
		end
	end
end)

local function fmt(t)
	t = math.max(0, math.floor(t))
	return string.format("%d:%02d", t // 60, t % 60)
end

-- infectado mais perto (para o medo)
local function perigoPerto(pos)
	local md = math.huge
	local vivosF = workspace:FindFirstChild("EIVivos")
	local pastaB = vivosF and vivosF:FindFirstChild("Torcedores")
	if pastaB then
		for _, m in ipairs(pastaB:GetChildren()) do
			if m:GetAttribute("EIInfectado") then
				local r = m:FindFirstChild("HumanoidRootPart")
				if r then md = math.min(md, (r.Position - pos).Magnitude) end
			end
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p:GetAttribute("EIEstado") == "infectado" and p.Character then
			local r = p.Character:FindFirstChild("HumanoidRootPart")
			if r then md = math.min(md, (r.Position - pos).Magnitude) end
		end
	end
	return md
end

RunService.RenderStepped:Connect(function(dt)
	local fase = ReplicatedStorage:GetAttribute("Fase") or "intervalo"
	local tempo = ReplicatedStorage:GetAttribute("Tempo") or 0
	local e = meuEstado()
	local rg = ReplicatedStorage:GetAttribute("Resgate") or -1

	-- topo
	if fase == "intervalo" then
		txtFase.Text = "☣️ ESTÁDIO INFECTADO • começa em " .. tempo .. "s"
		txtObj.Text = "Sobreviva à infecção. Ache comida. Chame o resgate."
	elseif fase == "rodada" then
		local papel = e == "sobrevivente" and "🧍 SOBREVIVENTE" or e == "infectado" and "☣️ INFECTADO" or e == "escapou" and "🚁 ESCAPOU" or "👀 ASSISTINDO"
		local extra = ""
		if rg > 0.6 then extra = " • 🚁 " .. fmt(rg) elseif rg == 0 then extra = " • 🚁 NO CAMPO!" end
		txtFase.Text = papel .. " • " .. fmt(tempo) .. extra
		if e == "infectado" then
			txtObj.Text = "Encoste nos sobreviventes! [Q] duplicar • [E] crescer"
		else
			txtObj.Text = ReplicatedStorage:GetAttribute("Objetivo") or ""
		end
	else
		txtFase.Text = "FIM DA RODADA"
		txtObj.Text = ""
	end
	txtMsg.Visible = os.clock() < msgAte

	-- botoes e barras
	local sobrev = fase == "rodada" and e == "sobrevivente"
	local inf = fase == "rodada" and e == "infectado"
	barras.Visible = sobrev
	bCorrer.Visible = sobrev and not teclado
	bDup.Visible = inf
	bCresce.Visible = inf
	local function rec(sub, nome, tecla)
		local r = recargas[nome] - os.clock()
		sub.Text = r > 0 and (math.ceil(r) .. "s") or (teclado and ("[" .. tecla .. "]") or "")
	end
	rec(subDup, "duplicar", "Q")
	rec(subCresce, "crescer", "E")
	subCorrer.Text = correndo and "ON" or ""
	barFome.Size = UDim2.fromScale(math.clamp((player:GetAttribute("EIFome") or 100) / 100, 0, 1), 1)
	barStamina.Size = UDim2.fromScale(stamina, 1)

	-- velocidade
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if hum and root then
		local mexendo = hum.MoveDirection.Magnitude > 0.1
		local vel = 16
		if sobrev then
			if correndo and mexendo and stamina > 0 then
				stamina = math.max(0, stamina - dt / C.STAMINA_SEG)
				vel = C.VEL_CORRIDA
			else
				stamina = math.min(1, stamina + dt * C.STAMINA_RECARGA)
				vel = C.VEL_SOBREVIVENTE
			end
			if (player:GetAttribute("EIFome") or 100) <= 0 then vel = vel * 0.75 end
		elseif inf then
			vel = C.VEL_INFECTADO_JOGADOR * (ch:GetAttribute("EIGigante") and 1.25 or 1)
		end
		if (ch:GetAttribute("EIAtordoado") or 0) > workspace:GetServerTimeNow() or os.clock() < empurraoAte then vel = 0 end
		hum.WalkSpeed = vel

		-- clima: medo perto de infectado, visao verde de infectado
		if inf then
			cc.TintColor = Color3.fromRGB(190, 255, 200)
			cc.Saturation = -0.2
			cc.Contrast = 0.15
			blur.Size = 0
		elseif sobrev then
			local d = perigoPerto(root.Position)
			local k = math.clamp(1 - (d - 8) / 30, 0, 1)
			local pulso = k > 0 and (0.5 + 0.5 * math.sin(os.clock() * (6 + k * 8))) or 0
			cc.TintColor = Color3.new(1, 1 - 0.35 * k * pulso, 1 - 0.35 * k * pulso)
			cc.Saturation = -0.45 * k
			cc.Contrast = 0.1 * k
			blur.Size = k * pulso * 4
		else
			cc.TintColor = Color3.new(1, 1, 1)
			cc.Saturation = 0
			cc.Contrast = 0
			blur.Size = 0
		end
	end
end)

print("[Estádio Infectado] cliente pronto")
