-- ESTÁDIO INFECTADO • servidor
-- Sobrevivencia de terror: uma gosma roxa e verde tomou o estadio. Quem encosta nela
-- (ou num infectado) vira infectado, ganha varias cabecas e pode se duplicar ou crescer.
-- Os sobreviventes procuram comida e itens, salas seguras, ligam o gerador e tocam o
-- hino na sala de som para chamar o helicoptero de resgate.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local C = require(ReplicatedStorage:WaitForChild("EIConfig"))

local remote = Instance.new("RemoteEvent")
remote.Name = "EIRemote"
remote.Parent = ReplicatedStorage

local mapa = workspace:WaitForChild("Mapa")
local function pasta(n) return mapa:WaitForChild(n) end
local especiais = pasta("Especiais")

local vivos = Instance.new("Folder")
vivos.Name = "EIVivos" -- bots, itens, gosma e helicoptero (limpo a cada rodada)
vivos.Parent = workspace
local pastaBots = Instance.new("Folder")
pastaBots.Name = "Torcedores"
pastaBots.Parent = vivos
local pastaItens = Instance.new("Folder")
pastaItens.Name = "Itens"
pastaItens.Parent = vivos
local pastaGosma = Instance.new("Folder")
pastaGosma.Name = "Gosma"
pastaGosma.Parent = vivos

-- estado global (os clientes leem estes atributos)
local function estado(k, v) ReplicatedStorage:SetAttribute(k, v) end
estado("Fase", "intervalo")
estado("Tempo", C.INTERVALO)
estado("Energia", false)
estado("Resgate", -1)
estado("Vinheta", false)
estado("Objetivo", "")

local function agora() return workspace:GetServerTimeNow() end
local function msg(texto, seg, quem)
	if quem then remote:FireClient(quem, "msg", texto, seg or 4)
	else remote:FireAllClients("msg", texto, seg or 4) end
end

---------------------------------------------------------------------
-- clima de terror
---------------------------------------------------------------------
Lighting.ClockTime = 0.3
Lighting.Brightness = 1
Lighting.Ambient = Color3.fromRGB(40, 26, 52)
Lighting.OutdoorAmbient = Color3.fromRGB(55, 38, 70)
Lighting.FogColor = Color3.fromRGB(28, 12, 40)
Lighting.FogStart = 30
Lighting.FogEnd = 260
Lighting.GlobalShadows = true
local atm = Instance.new("Atmosphere")
atm.Density = 0.42
atm.Color = Color3.fromRGB(90, 50, 120)
atm.Decay = Color3.fromRGB(40, 90, 50)
atm.Glare = 0
atm.Haze = 2
atm.Parent = Lighting

local function som(nome, pai, volume, loop)
	local id = C.SONS[nome]
	if not id or id == 0 then return nil end
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(id)
	s.Volume = volume or 1
	s.Looped = loop or false
	s.RollOffMaxDistance = 400
	s.Parent = pai or workspace
	s:Play()
	if not loop then Debris:AddItem(s, 60) end
	return s
end

-- placas com texto
for _, p in ipairs(pasta("Placas"):GetChildren()) do
	local texto = p.Name:match("^Placa:(.+)$")
	if texto then
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 40
		sg.LightInfluence = 0.2
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = texto
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = Color3.fromRGB(230, 220, 255)
		t.Parent = sg
		sg.Parent = p
	end
end

-- luzes: apagadas ate ligar o gerador (so as de emergencia, vermelhas)
local luzes = {}
for i, p in ipairs(pasta("Luzes"):GetChildren()) do
	local l
	if p.Name == "Refletor" then
		l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Bottom
		l.Angle = 70
		l.Range = 60
		l.Brightness = 3
	else
		l = Instance.new("PointLight")
		l.Range = p.Name == "LampadaLobby" and 40 or 26
		l.Brightness = 1.6
	end
	l.Parent = p
	table.insert(luzes, { p = p, l = l, emergencia = (i % 4 == 0), lobby = p.Name == "LampadaLobby", cor = p.Color })
end
local function atualizarLuzes()
	local energia = ReplicatedStorage:GetAttribute("Energia")
	for _, x in ipairs(luzes) do
		if x.lobby then
			x.l.Enabled = true
		elseif energia then
			x.l.Enabled = true
			x.l.Color = Color3.fromRGB(255, 235, 200)
			x.p.Color = x.cor
			x.p.Material = Enum.Material.Neon
		elseif x.emergencia and x.p.Name ~= "Refletor" then
			x.l.Enabled = true
			x.l.Color = Color3.fromRGB(255, 40, 40)
			x.l.Brightness = 0.9
			x.p.Color = Color3.fromRGB(150, 20, 20)
		else
			x.l.Enabled = false
			x.p.Color = Color3.fromRGB(40, 40, 40)
			x.p.Material = Enum.Material.SmoothPlastic
		end
	end
end
atualizarLuzes()
-- pisca-pisca de terror
task.spawn(function()
	while true do
		task.wait(0.15 + math.random() * 0.5)
		local x = luzes[math.random(1, #luzes)]
		if x and not x.lobby and x.l.Enabled then
			x.l.Enabled = false
			task.wait(0.05 + math.random() * 0.25)
			x.l.Enabled = true
		end
	end
end)

---------------------------------------------------------------------
-- zonas seguras e utilidades
---------------------------------------------------------------------
local zonas = pasta("ZonasSeguras"):GetChildren()
local function naZonaSegura(pos)
	for _, z in ipairs(zonas) do
		local rel = z.CFrame:PointToObjectSpace(pos)
		local s = z.Size / 2
		if math.abs(rel.X) <= s.X and math.abs(rel.Y) <= s.Y and math.abs(rel.Z) <= s.Z then return z end
	end
	return nil
end
local function raiz(m) return m and m:FindFirstChild("HumanoidRootPart") end
local function posicoes(nomePasta)
	local t = {}
	for _, p in ipairs(pasta(nomePasta):GetChildren()) do table.insert(t, p) end
	return t
end
local spawns = posicoes("Spawns")
local pontosTorcedor = posicoes("PontosTorcedor")
local pontosItem = posicoes("PontosItem")
local pontosGosma = posicoes("PontosGosma")
local heliponto = especiais:WaitForChild("Heliponto")
local altoFalante = especiais:WaitForChild("AltoFalante")
local gerador = especiais:WaitForChild("Gerador")
local painelVinheta = especiais:WaitForChild("PainelVinheta")
local painelHino = especiais:WaitForChild("PainelHino")
local lobbySpawn = mapa:WaitForChild("Lobby"):WaitForChild("SpawnLobby")

---------------------------------------------------------------------
-- jogadores
---------------------------------------------------------------------
local est = {} -- [Player] = {estado, fome, stamina, clones, cdDup, cdCresce}
local function estadoJogador(plr, e)
	local s = est[plr]
	if not s then return end
	s.estado = e
	plr:SetAttribute("EIEstado", e)
end

Players.PlayerAdded:Connect(function(plr)
	est[plr] = { estado = "saguao", fome = 100, clones = {}, cdDup = 0, cdCresce = 0 }
	plr:SetAttribute("EIEstado", "saguao")
	plr:SetAttribute("EIFome", 100)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local a = Instance.new("IntValue") a.Name = "Sobreviveu" a.Parent = ls
	local b = Instance.new("IntValue") b.Name = "Infectou" b.Parent = ls
	ls.Parent = plr
end)

---------------------------------------------------------------------
-- visual do infectado: pele roxa e verde, varias cabecas, olhos brilhando
---------------------------------------------------------------------
local function soldar(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end
local function aplicarInfectado(char)
	if char:GetAttribute("EIInfectado") then return end
	char:SetAttribute("EIInfectado", true)
	local tronco = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	local cabeca = char:FindFirstChild("Head")
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			p.Color = (p.Name:find("Arm") or p.Name:find("Hand") or p.Name:find("Leg") or p.Name:find("Foot")) and C.COR_GOSMA_ROXA or Color3.fromRGB(110, 170, 80)
		elseif p:IsA("Shirt") or p:IsA("Pants") or p:IsA("ShirtGraphic") then
			p:Destroy()
		elseif p:IsA("Accessory") then
			p:Destroy()
		end
	end
	if not tronco or not cabeca then return end
	-- cabecas extras saindo dos ombros
	local n = math.random(2, 3)
	local offs = { Vector3.new(-1.25, 1.2, 0.1), Vector3.new(1.25, 1.2, 0.1), Vector3.new(0, 1.0, 0.9) }
	for i = 1, n do
		local h = Instance.new("Part")
		h.Name = "CabecaExtra"
		h.Shape = Enum.PartType.Ball
		h.Size = Vector3.new(1, 1, 1) * cabeca.Size.Y * (0.75 + math.random() * 0.2)
		h.Color = i % 2 == 0 and C.COR_GOSMA_ROXA or Color3.fromRGB(120, 180, 90)
		h.Material = Enum.Material.SmoothPlastic
		h.CanCollide = false
		h.CanQuery = false
		h.CanTouch = false
		h.Massless = true
		h.CFrame = tronco.CFrame * CFrame.new(offs[i] * tronco.Size.Y / 1.6)
		for _, lado in ipairs({ -1, 1 }) do
			local olho = Instance.new("Part")
			olho.Name = "Olho"
			olho.Shape = Enum.PartType.Ball
			olho.Size = Vector3.new(0.22, 0.22, 0.22) * (h.Size.Y / 0.9)
			olho.Color = C.COR_GOSMA_VERDE
			olho.Material = Enum.Material.Neon
			olho.CanCollide = false
			olho.CanQuery = false
			olho.CanTouch = false
			olho.Massless = true
			olho.CFrame = h.CFrame * CFrame.new(lado * h.Size.X * 0.2, h.Size.Y * 0.08, -h.Size.Z * 0.45)
			olho.Parent = char
			soldar(h, olho)
		end
		h.Parent = char
		soldar(tronco, h)
	end
	-- olhos brilhando na cabeca de verdade
	local brilho = Instance.new("PointLight")
	brilho.Color = C.COR_GOSMA_VERDE
	brilho.Range = 10
	brilho.Brightness = 1.4
	brilho.Parent = cabeca
	local face = cabeca:FindFirstChild("face")
	if face then face.Color3 = C.COR_GOSMA_VERDE end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff end
end

---------------------------------------------------------------------
-- torcedores (bots)
---------------------------------------------------------------------
local bots = {} -- [model] = info
local CORES_CAMISA = { Color3.fromRGB(200, 30, 40), Color3.fromRGB(30, 70, 190), Color3.fromRGB(20, 140, 60),
	Color3.fromRGB(245, 210, 20), Color3.fromRGB(25, 25, 25), Color3.fromRGB(235, 235, 235), Color3.fromRGB(120, 30, 160) }
local PELES = { Color3.fromRGB(255, 220, 180), Color3.fromRGB(225, 170, 120), Color3.fromRGB(160, 105, 70), Color3.fromRGB(95, 60, 40) }

local function contarInfectadosBot()
	local n = 0
	for _, b in pairs(bots) do if b.inf then n = n + 1 end end
	return n
end

local function criarBot(pos, infectado, desc, dono)
	if infectado and contarInfectadosBot() >= C.MAX_INFECTADOS_BOT then return nil end
	if not desc then
		desc = Instance.new("HumanoidDescription")
		local pele = PELES[math.random(1, #PELES)]
		local camisa = CORES_CAMISA[math.random(1, #CORES_CAMISA)]
		desc.HeadColor = pele
		desc.LeftArmColor = pele
		desc.RightArmColor = pele
		desc.TorsoColor = camisa
		desc.LeftLegColor = Color3.fromRGB(30, 34, 50)
		desc.RightLegColor = Color3.fromRGB(30, 34, 50)
	end
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not rig then return nil end
	rig.Name = dono and ("Clone de " .. dono.Name) or "Torcedor"
	local hum = rig:FindFirstChildOfClass("Humanoid")
	hum.DisplayName = infectado and "Infectado" or "Torcedor"
	hum.NameDisplayDistance = 25
	hum.WalkSpeed = infectado and C.VEL_INFECTADO_BOT or C.VEL_TORCEDOR
	hum.BreakJointsOnDeath = false
	rig:PivotTo(CFrame.new(pos + Vector3.new(0, 3, 0)) * CFrame.Angles(0, math.random() * 6.28, 0))
	rig.Parent = pastaBots
	for _, p in ipairs(rig:GetDescendants()) do
		if p:IsA("BasePart") then pcall(function() p:SetNetworkOwner(nil) end) end
	end
	bots[rig] = { inf = infectado, dono = dono, hum = hum, prox = 0, wps = nil, i = 1, calculando = false,
		vagar = nil, tVagar = 0, off = Vector3.new(math.random(-12, 12), 0, math.random(-12, 12)) }
	if infectado then aplicarInfectado(rig) end
	hum.Died:Connect(function()
		bots[rig] = nil
		Debris:AddItem(rig, 3)
	end)
	return rig
end

---------------------------------------------------------------------
-- infeccao
---------------------------------------------------------------------
local verificarFim -- definida depois
local function personagemDe(plr) local c = plr.Character return c and c.Parent and c end

local function infectar(char, autor)
	if not char or char:GetAttribute("EIInfectado") then return end
	local plr = Players:GetPlayerFromCharacter(char)
	if plr then
		local s = est[plr]
		if not s or s.estado ~= "sobrevivente" then return end
		estadoJogador(plr, "infectado")
		-- infectado nao come: larga os itens
		local mochila = plr:FindFirstChildOfClass("Backpack")
		for _, lugar in ipairs({ mochila, char }) do
			if lugar then
				for _, t in ipairs(lugar:GetChildren()) do
					if t:IsA("Tool") then t:Destroy() end
				end
			end
		end
		aplicarInfectado(char)
		som("infectado", raiz(char), 1)
		msg("☣️ " .. plr.DisplayName .. " FOI INFECTADO!", 3)
		remote:FireClient(plr, "msg", "☣️ VOCÊ FOI INFECTADO!\nEncoste nos sobreviventes.\n[Q] DUPLICAR • [E] CRESCER", 6)
		local autorPlr = autor and (Players:GetPlayerFromCharacter(autor) or (bots[autor] and bots[autor].dono))
		if autorPlr and autorPlr.Parent then
			local ls = autorPlr:FindFirstChild("leaderstats")
			if ls then ls.Infectou.Value = ls.Infectou.Value + 1 end
		end
		if verificarFim then task.defer(verificarFim) end
	elseif bots[char] and not bots[char].inf then
		if contarInfectadosBot() >= C.MAX_INFECTADOS_BOT then return end
		local b = bots[char]
		b.inf = true
		b.hum.WalkSpeed = C.VEL_INFECTADO_BOT
		b.hum.DisplayName = "Infectado"
		aplicarInfectado(char)
	end
end

-- quem pode ser infectado / quem infecta
local function listaSaudaveis()
	local t = {}
	for plr, s in pairs(est) do
		if s.estado == "sobrevivente" then
			local c = personagemDe(plr)
			local r = raiz(c)
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 then table.insert(t, { m = c, r = r, jogador = true }) end
		end
	end
	for m, b in pairs(bots) do
		if not b.inf then
			local r = raiz(m)
			if r then table.insert(t, { m = m, r = r, jogador = false }) end
		end
	end
	return t
end
local function atordoado(m) return (m:GetAttribute("EIAtordoado") or 0) > agora() end
local function listaInfectados()
	local t = {}
	for plr, s in pairs(est) do
		if s.estado == "infectado" then
			local c = personagemDe(plr)
			local r = raiz(c)
			if r then table.insert(t, { m = c, r = r, jogador = true }) end
		end
	end
	for m, b in pairs(bots) do
		if b.inf then
			local r = raiz(m)
			if r then table.insert(t, { m = m, r = r, jogador = false }) end
		end
	end
	return t
end

---------------------------------------------------------------------
-- gosma
---------------------------------------------------------------------
local pocas = {}
local function criarGosma(pos, raio)
	if #pocas >= C.GOSMA_MAX then return end
	raio = raio or (5 + math.random() * 4)
	local p = Instance.new("Part")
	p.Name = "Gosma"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.3, raio * 2, raio * 2)
	p.CFrame = CFrame.new(pos.X, 0.36, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Material = Enum.Material.Neon
	p.Color = math.random() < 0.5 and C.COR_GOSMA_ROXA or C.COR_GOSMA_VERDE
	p.Transparency = 0.15
	local l = Instance.new("PointLight")
	l.Color = p.Color
	l.Range = raio * 2.5
	l.Brightness = 1.2
	l.Parent = p
	-- bolhas da outra cor
	for i = 1, 3 do
		local b = Instance.new("Part")
		b.Name = "Bolha"
		b.Shape = Enum.PartType.Ball
		local r = 0.8 + math.random() * 1.4
		b.Size = Vector3.new(r, r, r)
		local a = math.random() * 6.28
		local d = math.random() * raio * 0.7
		b.CFrame = CFrame.new(pos.X + math.cos(a) * d, 0.3, pos.Z + math.sin(a) * d)
		b.Anchored = true
		b.CanCollide = false
		b.CanQuery = false
		b.Material = Enum.Material.Neon
		b.Color = p.Color == C.COR_GOSMA_ROXA and C.COR_GOSMA_VERDE or C.COR_GOSMA_ROXA
		b.Parent = p
	end
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(C.COR_GOSMA_VERDE, C.COR_GOSMA_ROXA)
	pe.LightEmission = 0.8
	pe.Size = NumberSequence.new(0.6, 0)
	pe.Lifetime = NumberRange.new(1, 2)
	pe.Rate = 6
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(25, 25)
	pe.EmissionDirection = Enum.NormalId.Right
	pe.Parent = p
	p.Parent = pastaGosma
	table.insert(pocas, { p = p, pos = Vector3.new(pos.X, 0, pos.Z), raio = raio })
end
local function espalharGosma()
	if #pocas == 0 or #pocas >= C.GOSMA_MAX then return end
	for _ = 1, 8 do
		local base = pocas[math.random(1, #pocas)]
		local a = math.random() * 6.28
		local d = base.raio + 4 + math.random() * 8
		local pos = base.pos + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		if math.abs(pos.X) < 170 and math.abs(pos.Z) < 135 and not naZonaSegura(pos + Vector3.new(0, 3, 0)) then
			-- nao nasce dentro de parede: precisa de chao livre por cima
			local hit = workspace:Raycast(pos + Vector3.new(0, 18, 0), Vector3.new(0, -17.5, 0))
			if not hit or hit.Instance.Name == "Gramado" or hit.Instance.Name == "Chao" then
				criarGosma(pos)
				return
			end
		end
	end
end

---------------------------------------------------------------------
-- itens
---------------------------------------------------------------------
local usarItem -- definida depois
local function criarItem(tipo, pos)
	local def = C.ITENS[tipo]
	if not def then return end
	local tool = Instance.new("Tool")
	tool.Name = def.nome
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = def.nome
	tool:SetAttribute("EITipo", tipo)
	if def.usos then tool:SetAttribute("EIUsos", def.usos) end
	local h = Instance.new("Part")
	h.Name = "Handle"
	h.Size = def.tam
	h.Color = def.cor
	h.Material = Enum.Material.SmoothPlastic
	h.CanCollide = true
	h.CFrame = CFrame.new(pos + Vector3.new(0, 1, 0))
	h.Parent = tool
	-- brilho fraco pra dar pra achar no escuro
	local l = Instance.new("PointLight")
	l.Name = "BrilhoItem"
	l.Color = Color3.fromRGB(255, 230, 150)
	l.Range = 6
	l.Brightness = 0.8
	l.Parent = h
	if def.tipo == "lanterna" then
		local s = Instance.new("SpotLight")
		s.Name = "Luz"
		s.Face = Enum.NormalId.Front
		s.Range = 55
		s.Angle = 45
		s.Brightness = 4
		s.Enabled = false
		s.Parent = h
	end
	tool.Activated:Connect(function() usarItem(tool) end)
	tool.Equipped:Connect(function()
		local ch = tool.Parent
		local bl = h:FindFirstChild("BrilhoItem")
		if bl then bl.Enabled = false end
		if ch and ch:GetAttribute("EIInfectado") then
			-- infectado nao usa itens
			task.defer(function() tool:Destroy() end)
		end
	end)
	tool.Parent = pastaItens
end

usarItem = function(tool)
	local char = tool.Parent
	local plr = char and Players:GetPlayerFromCharacter(char)
	local s = plr and est[plr]
	if not s or s.estado ~= "sobrevivente" then return end
	local def = C.ITENS[tool:GetAttribute("EITipo")]
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not def or not hum then return end
	if def.tipo == "comida" then
		s.fome = math.min(100, s.fome + def.valor)
		plr:SetAttribute("EIFome", s.fome)
		msg("😋 +" .. def.valor .. " de fome (" .. def.nome .. ")", 2, plr)
		tool:Destroy()
	elseif def.tipo == "cura" then
		hum.Health = math.min(hum.MaxHealth, hum.Health + def.valor)
		msg("➕ +" .. def.valor .. " de vida", 2, plr)
		tool:Destroy()
	elseif def.tipo == "energia" then
		s.fome = math.min(100, s.fome + def.valor)
		plr:SetAttribute("EIFome", s.fome)
		remote:FireClient(plr, "energia")
		msg("⚡ Energia cheia! Corre!", 2, plr)
		tool:Destroy()
	elseif def.tipo == "lanterna" then
		local l = tool.Handle:FindFirstChild("Luz")
		if l then l.Enabled = not l.Enabled end
	elseif def.tipo == "extintor" then
		local r = raiz(char)
		if not r then return end
		local usos = (tool:GetAttribute("EIUsos") or 1) - 1
		tool:SetAttribute("EIUsos", usos)
		local fumaca = Instance.new("ParticleEmitter")
		fumaca.Color = ColorSequence.new(Color3.new(1, 1, 1))
		fumaca.Size = NumberSequence.new(1, 4)
		fumaca.Transparency = NumberSequence.new(0.2, 1)
		fumaca.Lifetime = NumberRange.new(0.6, 0.9)
		fumaca.Rate = 120
		fumaca.Speed = NumberRange.new(30, 40)
		fumaca.SpreadAngle = Vector2.new(12, 12)
		fumaca.EmissionDirection = Enum.NormalId.Front
		fumaca.Parent = tool.Handle
		Debris:AddItem(fumaca, 0.5)
		local f = r.CFrame.LookVector
		for _, x in ipairs(listaInfectados()) do
			local d = x.r.Position - r.Position
			if d.Magnitude < 16 and d.Unit:Dot(f) > 0.55 then
				x.m:SetAttribute("EIAtordoado", agora() + 3)
				if not x.jogador then
					local b = bots[x.m]
					if b then
						b.hum.WalkSpeed = 0
						task.delay(3, function() if bots[x.m] then b.hum.WalkSpeed = C.VEL_INFECTADO_BOT end end)
					end
					x.r:ApplyImpulse((Vector3.new(f.X, 0.3, f.Z)) * x.r.AssemblyMass * 45)
				else
					local p2 = Players:GetPlayerFromCharacter(x.m)
					if p2 then remote:FireClient(p2, "empurrao", f) end
				end
			end
		end
		if usos <= 0 then
			task.delay(0.4, function() tool:Destroy() end)
		end
	end
end

---------------------------------------------------------------------
-- portas (sobrevivente abre/fecha; infectado arromba segurando)
---------------------------------------------------------------------
local portas = pasta("Portas"):GetChildren()
local function definirPorta(p, fechada)
	p:SetAttribute("Fechada", fechada)
	p.CanCollide = fechada
	p.Transparency = fechada and 0 or 0.85
	local pr = p:FindFirstChild("PromptPorta")
	if pr then pr.ActionText = fechada and "Abrir porta" or "Fechar porta" end
end
for _, p in ipairs(portas) do
	local a = Instance.new("ProximityPrompt")
	a.Name = "PromptPorta"
	a.ObjectText = "Porta"
	a.ActionText = "Fechar porta"
	a.HoldDuration = 0
	a.MaxActivationDistance = 9
	a.RequiresLineOfSight = false
	a:SetAttribute("SoPara", "sobrevivente")
	a.Parent = p
	local b = Instance.new("ProximityPrompt")
	b.Name = "PromptArrombar"
	b.ObjectText = "Porta"
	b.ActionText = "Arrombar"
	b.HoldDuration = 3
	b.MaxActivationDistance = 9
	b.RequiresLineOfSight = false
	b:SetAttribute("SoPara", "infectado")
	b.Parent = p
	a.Triggered:Connect(function(plr)
		if est[plr] and est[plr].estado == "sobrevivente" then definirPorta(p, not p:GetAttribute("Fechada")) end
	end)
	b.Triggered:Connect(function(plr)
		if est[plr] and est[plr].estado == "infectado" and p:GetAttribute("Fechada") then
			definirPorta(p, false)
			msg("🚪 Um infectado arrombou uma porta!", 3)
		end
	end)
	definirPorta(p, false)
end

---------------------------------------------------------------------
-- gerador, sala de som e resgate
---------------------------------------------------------------------
local atracao = nil -- {pos=, ate=} os infectados bots vao atras do barulho
local cdVinheta = 0
local hinoTocado = false
local helicoptero = nil

local function prompt(pai, acao, objeto, hold)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = acao
	p.ObjectText = objeto
	p.HoldDuration = hold or 0
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	p:SetAttribute("SoPara", "sobrevivente")
	p.Parent = pai
	return p
end

local pGerador = prompt(gerador, "Ligar gerador", "Gerador", 5)
pGerador.Triggered:Connect(function(plr)
	if ReplicatedStorage:GetAttribute("Fase") ~= "rodada" or not est[plr] or est[plr].estado ~= "sobrevivente" then return end
	if ReplicatedStorage:GetAttribute("Energia") then return end
	estado("Energia", true)
	atualizarLuzes()
	pGerador.Enabled = false
	som("gerador", gerador, 1, true)
	atracao = { pos = gerador.Position, ate = os.clock() + 12 }
	msg("⚡ " .. plr.DisplayName .. " LIGOU O GERADOR!\nAs luzes voltaram... e o barulho atraiu os infectados!", 5)
	estado("Objetivo", "Vá à SALA DE SOM (atrás do gol leste) e toque o HINO pra chamar o resgate")
end)

local pVinheta = prompt(painelVinheta, "Tocar vinheta do gol", "Painel de som", 0)
pVinheta.Triggered:Connect(function(plr)
	if ReplicatedStorage:GetAttribute("Fase") ~= "rodada" or not est[plr] or est[plr].estado ~= "sobrevivente" then return end
	if not ReplicatedStorage:GetAttribute("Energia") then msg("Sem energia! Ligue o GERADOR (atrás do gol oeste).", 3, plr) return end
	if os.clock() < cdVinheta then msg("A vinheta ainda está recarregando (" .. math.ceil(cdVinheta - os.clock()) .. "s)", 2, plr) return end
	cdVinheta = os.clock() + C.RECARGA_VINHETA
	atracao = { pos = altoFalante.Position, ate = os.clock() + C.TEMPO_VINHETA }
	estado("Vinheta", true)
	som("vinheta", altoFalante, 2)
	msg("📣 GOOOOL! A VINHETA TOCOU NO ESTÁDIO!\nOs infectados correm pro campo atrás do som!", 5)
	task.delay(C.TEMPO_VINHETA, function() estado("Vinheta", false) end)
end)

local function chegarHelicoptero()
	if helicoptero then helicoptero:Destroy() end
	local m = Instance.new("Model")
	m.Name = "Helicoptero"
	local function peca(nome, tam, cf, cor, mat)
		local p = Instance.new("Part")
		p.Name = nome
		p.Size = tam
		p.CFrame = cf
		p.Color = cor
		p.Material = mat or Enum.Material.Metal
		p.Anchored = true
		p.CanCollide = false
		p.Parent = m
		return p
	end
	local alto = CFrame.new(0, 140, 0)
	local corpo = peca("Corpo", Vector3.new(10, 7, 18), alto, Color3.fromRGB(230, 120, 20))
	peca("Cauda", Vector3.new(2, 2, 16), alto * CFrame.new(0, 1, 16), Color3.fromRGB(230, 120, 20))
	peca("Vidro", Vector3.new(8, 4, 3), alto * CFrame.new(0, 1, -9), Color3.fromRGB(120, 200, 255), Enum.Material.Glass)
	local rotor = peca("Rotor", Vector3.new(34, 0.4, 2), alto * CFrame.new(0, 4.5, 0), Color3.fromRGB(30, 30, 30))
	local farol = Instance.new("SpotLight")
	farol.Face = Enum.NormalId.Bottom
	farol.Range = 120
	farol.Angle = 50
	farol.Brightness = 6
	farol.Parent = corpo
	m.PrimaryPart = corpo
	m.Parent = vivos
	helicoptero = m
	som("helicoptero", corpo, 2, true)
	local destino = CFrame.new(heliponto.Position + Vector3.new(0, 4, 0))
	local t0 = os.clock()
	local giro = 0
	local con
	con = RunService.Heartbeat:Connect(function(dt)
		if not m.Parent then con:Disconnect() return end
		giro = giro + dt * 20
		local k = math.clamp((os.clock() - t0) / 12, 0, 1)
		local cf = alto:Lerp(destino, 1 - (1 - k) ^ 2)
		m:PivotTo(cf)
		rotor.CFrame = cf * CFrame.new(0, 4.5, 0) * CFrame.Angles(0, giro, 0)
	end)
	task.delay(12, function()
		if m.Parent and ReplicatedStorage:GetAttribute("Fase") == "rodada" then
			estado("Resgate", 0)
			msg("🚁 O HELICÓPTERO POUSOU NO CAMPO!\nCorra pro H no meio do campo!", 6)
			estado("Objetivo", "🚁 CORRA PRO HELICÓPTERO NO MEIO DO CAMPO!")
		end
	end)
	return con
end

local pHino = prompt(painelHino, "Tocar hino (chamar resgate)", "Painel de som", 4)
pHino.Triggered:Connect(function(plr)
	if ReplicatedStorage:GetAttribute("Fase") ~= "rodada" or not est[plr] or est[plr].estado ~= "sobrevivente" then return end
	if not ReplicatedStorage:GetAttribute("Energia") then msg("Sem energia! Ligue o GERADOR (atrás do gol oeste).", 3, plr) return end
	if hinoTocado then return end
	hinoTocado = true
	pHino.Enabled = false
	atracao = { pos = painelHino.Position, ate = os.clock() + C.TEMPO_HINO_ATRAI }
	som("hino", painelHino, 2)
	estado("Resgate", C.ATRASO_RESGATE)
	msg("🎺 " .. plr.DisplayName .. " TOCOU O HINO!\nO resgate chega em " .. C.ATRASO_RESGATE .. "s... mas o som atraiu os infectados pra SALA DE SOM! FUJAM!", 7)
	estado("Objetivo", "Sobreviva até o helicóptero chegar no meio do campo")
end)

---------------------------------------------------------------------
-- rodada
---------------------------------------------------------------------
local function limpar()
	for m in pairs(bots) do bots[m] = nil end
	pastaBots:ClearAllChildren()
	pastaItens:ClearAllChildren()
	pastaGosma:ClearAllChildren()
	pocas = {}
	if helicoptero then helicoptero:Destroy() helicoptero = nil end
	for _, p in ipairs(portas) do definirPorta(p, false) end
	estado("Energia", false)
	estado("Resgate", -1)
	estado("Vinheta", false)
	atualizarLuzes()
	pGerador.Enabled = true
	pHino.Enabled = true
	hinoTocado = false
	cdVinheta = 0
	atracao = nil
	for _, s in pairs(est) do
		for _, c in ipairs(s.clones) do if c.Parent then c:Destroy() end end
		s.clones = {}
	end
end

local function irPara(char, pos)
	local r = char:WaitForChild("HumanoidRootPart", 5)
	if r then char:PivotTo(CFrame.new(pos + Vector3.new(0, 3, 0))) end
end

local function pontoAleatorio(lista) return lista[math.random(1, #lista)].Position end

local function aoPersonagem(plr, char)
	local s = est[plr]
	if not s then return end
	local hum = char:WaitForChild("Humanoid", 5)
	if not hum then return end
	if ReplicatedStorage:GetAttribute("Fase") == "rodada" then
		if s.estado == "sobrevivente" then
			task.defer(irPara, char, pontoAleatorio(spawns))
		elseif s.estado == "infectado" then
			task.defer(function()
				char:WaitForChild("HumanoidRootPart", 5)
				local base = #pocas > 0 and pocas[math.random(1, #pocas)].pos or pontoAleatorio(pontosTorcedor)
				irPara(char, base + Vector3.new(6, 0, 0))
				aplicarInfectado(char)
			end)
		end
	end
	if s.estado == "saguao" and ReplicatedStorage:GetAttribute("Fase") == "rodada" then
		remote:FireClient(plr, "msg", "Tem uma rodada acontecendo.\nVocê entra na próxima!", 5)
	end
	hum.Died:Connect(function()
		-- sobrevivente que morre (de fome ou caindo) volta infectado
		if s.estado == "sobrevivente" and ReplicatedStorage:GetAttribute("Fase") == "rodada" then
			estadoJogador(plr, "infectado")
			msg("☠️ " .. plr.DisplayName .. " não resistiu... e voltou INFECTADO!", 4)
			if verificarFim then task.defer(verificarFim) end
		end
	end)
end
Players.PlayerAdded:Connect(function(plr)
	plr.CharacterAdded:Connect(function(char) aoPersonagem(plr, char) end)
end)
for _, plr in ipairs(Players:GetPlayers()) do
	if not est[plr] then
		est[plr] = { estado = "saguao", fome = 100, clones = {}, cdDup = 0, cdCresce = 0 }
		plr:SetAttribute("EIEstado", "saguao")
	end
	plr.CharacterAdded:Connect(function(char) aoPersonagem(plr, char) end)
end
Players.PlayerRemoving:Connect(function(plr)
	local s = est[plr]
	if s then for _, c in ipairs(s.clones) do if c.Parent then c:Destroy() end end end
	est[plr] = nil
	if verificarFim then task.defer(verificarFim) end
end)

local fimMotivo = nil
verificarFim = function()
	if ReplicatedStorage:GetAttribute("Fase") ~= "rodada" or fimMotivo then return end
	local sobreviventes, escaparam = 0, 0
	for _, s in pairs(est) do
		if s.estado == "sobrevivente" then sobreviventes = sobreviventes + 1 end
		if s.estado == "escapou" then escaparam = escaparam + 1 end
	end
	if sobreviventes == 0 then
		fimMotivo = escaparam > 0 and "escaparam" or "infectados"
	end
end

local function iniciarRodada()
	limpar()
	fimMotivo = nil
	estado("Fase", "rodada")
	estado("Objetivo", "Ache comida, fuja dos infectados e LIGUE O GERADOR (atrás do gol oeste)")
	for _, pt in ipairs(pontosGosma) do criarGosma(pt.Position) end
	for _, pt in ipairs(pontosItem) do
		local lista = C.SORTEIO_ITENS[pt.Name] or C.SORTEIO_ITENS.ItemLivre
		if math.random() < 0.85 then criarItem(lista[math.random(1, #lista)], pt.Position) end
	end
	-- torcedores
	local pts = {}
	for _, p in ipairs(pontosTorcedor) do table.insert(pts, p.Position) end
	for i = #pts, 2, -1 do local j = math.random(1, i) pts[i], pts[j] = pts[j], pts[i] end
	local nInf = math.floor(C.N_TORCEDORES * C.FRACAO_INFECTADOS + 0.5)
	for i = 1, math.min(C.N_TORCEDORES, #pts) do
		criarBot(pts[i], i <= nInf)
		if i % 4 == 0 then task.wait() end
	end
	for plr, s in pairs(est) do
		s.fome = 100
		s.cdDup, s.cdCresce = 0, 0
		plr:SetAttribute("EIFome", 100)
		estadoJogador(plr, "sobrevivente")
		task.spawn(function() plr:LoadCharacter() end)
	end
	msg("☣️ A INFECÇÃO TOMOU O ESTÁDIO!\nNão encoste na gosma roxa e verde nem nos infectados!", 6)
end

local function terminarRodada()
	estado("Fase", "fim")
	local texto
	local nomes = {}
	for plr, s in pairs(est) do
		if s.estado == "sobrevivente" then
			table.insert(nomes, plr.DisplayName)
			local ls = plr:FindFirstChild("leaderstats")
			if ls then ls.Sobreviveu.Value = ls.Sobreviveu.Value + 1 end
		elseif s.estado == "escapou" then
			table.insert(nomes, plr.DisplayName .. " 🚁")
		end
	end
	if fimMotivo == "infectados" then
		texto = "☣️ OS INFECTADOS DOMINARAM O ESTÁDIO!"
	elseif #nomes > 0 then
		texto = "🏆 SOBREVIVERAM: " .. table.concat(nomes, ", ")
	else
		texto = "☣️ NINGUÉM SOBREVIVEU..."
	end
	msg(texto, 7)
	task.wait(7)
	limpar()
	for plr in pairs(est) do
		estadoJogador(plr, "saguao")
		task.spawn(function() plr:LoadCharacter() end)
	end
	estado("Objetivo", "")
end

-- laco da rodada
task.spawn(function()
	while true do
		estado("Fase", "intervalo")
		local t = C.INTERVALO
		while t > 0 do
			estado("Tempo", t)
			task.wait(1)
			if #Players:GetPlayers() >= C.MIN_JOGADORES then t = t - 1 else t = C.INTERVALO end
		end
		iniciarRodada()
		local resta = C.TEMPO_RODADA
		local pousou = nil
		local proxGosma = os.clock() + C.GOSMA_ESPALHA_SEG
		while resta > 0 and not fimMotivo do
			estado("Tempo", resta)
			task.wait(1)
			resta = resta - 1
			-- fome
			for plr, s in pairs(est) do
				if s.estado == "sobrevivente" then
					s.fome = math.max(0, s.fome - C.FOME_POR_SEG)
					plr:SetAttribute("EIFome", s.fome)
					if s.fome <= 0 then
						local c = personagemDe(plr)
						local h = c and c:FindFirstChildOfClass("Humanoid")
						if h then h:TakeDamage(C.DANO_FOME) end
					end
				end
			end
			if os.clock() >= proxGosma then
				proxGosma = os.clock() + C.GOSMA_ESPALHA_SEG
				espalharGosma()
			end
			-- resgate
			local rg = ReplicatedStorage:GetAttribute("Resgate")
			if rg and rg > 0 then
				rg = rg - 1
				if rg == 12 then chegarHelicoptero() end
				if rg <= 0 then rg = 0.5 end -- espera o pouso (o helicoptero zera)
				estado("Resgate", rg == 0.5 and 0.5 or rg)
			elseif rg == 0 then
				pousou = pousou or os.clock()
				for plr, s in pairs(est) do
					if s.estado == "sobrevivente" then
						local r = raiz(personagemDe(plr))
						if r and (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(heliponto.Position.X, 0, heliponto.Position.Z)).Magnitude < C.RAIO_RESGATE and r.Position.Y < 15 then
							estadoJogador(plr, "escapou")
							local ls = plr:FindFirstChild("leaderstats")
							if ls then ls.Sobreviveu.Value = ls.Sobreviveu.Value + 1 end
							msg("🚁 " .. plr.DisplayName .. " ESCAPOU NO HELICÓPTERO!", 4)
							task.spawn(function() plr:LoadCharacter() end)
						end
					end
				end
				if os.clock() - pousou > C.RESGATE_PARADO then
					msg("🚁 O helicóptero foi embora!", 4)
					estado("Resgate", -2)
					estado("Objetivo", "O helicóptero foi embora... sobreviva até o tempo acabar!")
					if helicoptero then helicoptero:Destroy() helicoptero = nil end
				end
				verificarFim()
			end
		end
		terminarRodada()
	end
end)

-- quem escapou ou esta no saguao nasce no saguao (SpawnLocation do lobby e o unico)
---------------------------------------------------------------------
-- contagio (encostar) e gosma
---------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(0.12)
		if ReplicatedStorage:GetAttribute("Fase") == "rodada" then
			local saud = listaSaudaveis()
			local inf = listaInfectados()
			for _, s in ipairs(saud) do
				local pos = s.r.Position
				local seguro = naZonaSegura(pos)
				-- gosma
				for _, g in ipairs(pocas) do
					local d = Vector3.new(pos.X - g.pos.X, 0, pos.Z - g.pos.Z).Magnitude
					if d < g.raio and pos.Y < 6 then infectar(s.m, nil) break end
				end
				if not s.m:GetAttribute("EIInfectado") then
					for _, x in ipairs(inf) do
						if not atordoado(x.m) and not (seguro and not x.jogador) then
							local raio = C.RAIO_CONTAGIO * (x.m:GetScale() or 1)
							if (x.r.Position - pos).Magnitude < raio then
								infectar(s.m, x.m)
								break
							end
						end
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------------
-- IA dos torcedores
---------------------------------------------------------------------
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local function atualizarFiltro()
	local lista = { vivos, pasta("ZonasSeguras"), pasta("Spawns"), pasta("PontosItem"), pasta("PontosTorcedor"), pasta("PontosGosma") }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(lista, p.Character) end end
	params.FilterDescendantsInstances = lista
end
local function linhaLivre(a, b)
	return workspace:Raycast(a, b - a, params) == nil
end

local function caminhar(m, b, alvo)
	local r = raiz(m)
	if not r then return end
	-- linha reta livre: vai direto
	if linhaLivre(r.Position + Vector3.new(0, 1, 0), alvo + Vector3.new(0, 1, 0)) then
		b.wps = nil
		b.hum:MoveTo(alvo)
		return
	end
	-- senao, segue um caminho (recalcula de tempos em tempos)
	if (not b.wps or os.clock() > b.prox) and not b.calculando then
		b.calculando = true
		b.prox = os.clock() + 1.6
		task.spawn(function()
			local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 })
			local ok = pcall(function() path:ComputeAsync(r.Position, alvo) end)
			b.calculando = false
			if ok and path.Status == Enum.PathStatus.Success then
				b.wps = path:GetWaypoints()
				b.i = 2
			else
				b.wps = nil
			end
		end)
	end
	if b.wps and b.wps[b.i] then
		local w = b.wps[b.i]
		if (Vector3.new(w.Position.X, r.Position.Y, w.Position.Z) - r.Position).Magnitude < 3 then
			b.i = b.i + 1
			w = b.wps[b.i]
		end
		if w then
			if w.Action == Enum.PathWaypointAction.Jump then b.hum.Jump = true end
			b.hum:MoveTo(w.Position)
		end
	else
		b.hum:MoveTo(alvo)
	end
end

local function vagar(m, b)
	local r = raiz(m)
	if not r then return end
	if not b.vagar or os.clock() > b.tVagar or (r.Position - b.vagar).Magnitude < 4 then
		local base = pontosTorcedor[math.random(1, #pontosTorcedor)].Position
		b.vagar = base + Vector3.new(math.random(-8, 8), 0, math.random(-8, 8))
		b.tVagar = os.clock() + 8 + math.random() * 6
	end
	caminhar(m, b, b.vagar)
end

local tFiltro = 0
RunService.Heartbeat:Connect(function()
	if ReplicatedStorage:GetAttribute("Fase") ~= "rodada" then return end
	local t = os.clock()
	if t - tFiltro > 2 then tFiltro = t atualizarFiltro() end
	local saud, inf = nil, nil
	for m, b in pairs(bots) do
		if t >= (b.proxIA or 0) and m.Parent then
			b.proxIA = t + 0.25 + math.random() * 0.1
			local r = raiz(m)
			if r and b.hum.Health > 0 then
				if b.inf then
					if atordoado(m) then
						b.hum:MoveTo(r.Position)
					elseif naZonaSegura(r.Position) then
						caminhar(m, b, Vector3.new(0, 3, 0)) -- sai da sala segura
					elseif atracao and os.clock() < atracao.ate then
						caminhar(m, b, atracao.pos + b.off)
					else
						saud = saud or listaSaudaveis()
						local melhor, md = nil, C.RAIO_VISAO
						for _, s in ipairs(saud) do
							if not naZonaSegura(s.r.Position) then
								local d = (s.r.Position - r.Position).Magnitude
								if s.jogador then d = d * 0.8 end -- prefere jogadores
								if d < md then melhor, md = s, d end
							end
						end
						if melhor then
							caminhar(m, b, melhor.r.Position + melhor.r.AssemblyLinearVelocity * 0.3)
						else
							vagar(m, b)
						end
					end
				else
					-- torcedor saudavel: foge dos infectados
					inf = inf or listaInfectados()
					local perigo, pd = nil, 26
					for _, x in ipairs(inf) do
						local d = (x.r.Position - r.Position).Magnitude
						if d < pd then perigo, pd = x, d end
					end
					if perigo then
						local fuga = r.Position - perigo.r.Position
						fuga = Vector3.new(fuga.X, 0, fuga.Z)
						if fuga.Magnitude < 0.1 then fuga = Vector3.new(1, 0, 0) end
						b.hum.WalkSpeed = C.VEL_TORCEDOR + 3
						b.hum:MoveTo(r.Position + fuga.Unit * 20)
					else
						b.hum.WalkSpeed = C.VEL_TORCEDOR
						vagar(m, b)
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------------
-- poderes do infectado: duplicar e crescer
---------------------------------------------------------------------
local acoes = {}
function acoes.duplicar(plr)
	local s = est[plr]
	if not s or s.estado ~= "infectado" or ReplicatedStorage:GetAttribute("Fase") ~= "rodada" then return end
	if os.clock() < s.cdDup then return end
	local char = personagemDe(plr)
	local r = raiz(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not r or not hum then return end
	-- tira os clones que ja morreram
	local vivosC = {}
	for _, c in ipairs(s.clones) do if c.Parent then table.insert(vivosC, c) end end
	s.clones = vivosC
	if #s.clones >= C.MAX_CLONES then
		remote:FireClient(plr, "msg", "Você já tem " .. C.MAX_CLONES .. " clones!", 2)
		return
	end
	s.cdDup = os.clock() + C.RECARGA_DUPLICAR
	local ok, desc = pcall(function() return hum:GetAppliedDescription() end)
	local clone = criarBot(r.Position + r.CFrame.RightVector * 4, true, ok and desc or nil, plr)
	if clone then
		table.insert(s.clones, clone)
		remote:FireClient(plr, "recarga", "duplicar", C.RECARGA_DUPLICAR)
		msg("🧬 " .. plr.DisplayName .. " SE DUPLICOU!", 3)
	end
end
function acoes.crescer(plr)
	local s = est[plr]
	if not s or s.estado ~= "infectado" or ReplicatedStorage:GetAttribute("Fase") ~= "rodada" then return end
	if os.clock() < s.cdCresce then return end
	local char = personagemDe(plr)
	if not char then return end
	s.cdCresce = os.clock() + C.RECARGA_CRESCER
	local ok = pcall(function() char:ScaleTo(C.ESCALA_GIGANTE) end)
	if not ok then return end
	char:SetAttribute("EIGigante", true)
	remote:FireClient(plr, "recarga", "crescer", C.RECARGA_CRESCER)
	msg("👹 " .. plr.DisplayName .. " VIROU UM GIGANTE!", 3)
	task.delay(C.TEMPO_GIGANTE, function()
		if char.Parent then
			pcall(function() char:ScaleTo(1) end)
			char:SetAttribute("EIGigante", false)
		end
	end)
end
remote.OnServerEvent:Connect(function(plr, acao)
	local f = type(acao) == "string" and acoes[acao]
	if f then
		local ok, err = pcall(f, plr)
		if not ok then warn("[EI] erro em " .. acao .. ": " .. tostring(err)) end
	end
end)

print("[Estádio Infectado] servidor pronto")
