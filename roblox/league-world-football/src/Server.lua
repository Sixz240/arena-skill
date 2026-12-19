-- League World Football - servidor
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")

local C = require(ReplicatedStorage:WaitForChild("LWFConfig"))

-- As imagens enviadas como "Decal" tem um ID de decal; camisas e escudos precisam
-- do ID da imagem. Aqui o servidor descobre o ID certo (InsertService) e avisa os clientes.
local InsertService = game:GetService("InsertService")
local CollectionService = game:GetService("CollectionService")
local TeleportService = game:GetService("TeleportService")
local function idDaImagem(id)
	id = tonumber(id) or 0
	if id <= 0 then return 0 end
	local ok, modelo = pcall(function() return InsertService:LoadAsset(id) end)
	if ok and modelo then
		local d = modelo:FindFirstChildWhichIsA("Decal", true)
		local tex = d and d.Texture or ""
		modelo:Destroy()
		local n = tonumber(string.match(tex, "(%d+)%s*$"))
		if n then return n end
	end
	return id -- ja era ID de imagem (ou nao deu para converter)
end
task.spawn(function()
	local listas = { C.Times, C.TimesInter or {} }
	for _, lista in ipairs(listas) do
		for _, t in ipairs(lista) do
			t.camisaId = idDaImagem(t.camisaId)
			t.calcaoId = idDaImagem(t.calcaoId)
			local e = idDaImagem(t.escudoId)
			t.escudoId = e
			if e > 0 then ReplicatedStorage:SetAttribute("escudo_" .. t.id, e) end
		end
	end
end)

Players.CharacterAutoLoads = false
Lighting.ClockTime = 14

local remote = Instance.new("RemoteEvent")
remote.Name = "LWFRemote"
remote.Parent = ReplicatedStorage

local botsFolder = Instance.new("Folder")
botsFolder.Name = "LWF_Bots"
botsFolder.Parent = workspace

local HALF_L, HALF_W = C.HALF_L, C.HALF_W
local CHAO = C.ALTURA_CAMPO

---------------------------------------------------------------------
-- dados salvos (DataStore). Se nao estiver liberado no Studio, funciona so na memoria.
---------------------------------------------------------------------
local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("LWF_v1")
end)

local function dsGet(key)
	if not store then return nil end
	local ok, val = pcall(function() return store:GetAsync(key) end)
	if ok then return val end
	return nil
end

local function dsUpdate(key, fn)
	if not store then return end
	task.spawn(function()
		pcall(function() store:UpdateAsync(key, fn) end)
	end)
end

-- clubes (um por time)
local clubs = {}
for _, t in ipairs(C.Times) do
	clubs[t.id] = {
		id = t.id,
		membros = 0, v = 0, e = 0, d = 0, cofre = 0, titulos = 0,
		gk = nil,          -- Player no gol
		linha = {},        -- lista de Players na linha
		buscando = false,
		buscaDesde = 0,
	}
end

task.spawn(function()
	for _, t in ipairs(C.Times) do
		local d = dsGet("club_" .. t.id)
		if type(d) == "table" then
			local c = clubs[t.id]
			c.membros = d.membros or 0
			c.v, c.e, c.d = d.v or 0, d.e or 0, d.d or 0
			c.cofre = d.cofre or 0
			c.titulos = d.titulos or 0
		end
	end
end)

local function salvarClube(id, campo, delta)
	dsUpdate("club_" .. id, function(old)
		old = type(old) == "table" and old or {}
		old[campo] = math.max(0, (old[campo] or 0) + delta)
		return old
	end)
end

---------------------------------------------------------------------
-- LIGA: 3 pontos vitoria, 1 empate, 0 derrota. Todo jogo conta.
-- A tabela fica salva no DataStore, a mesma para todos os servidores.
---------------------------------------------------------------------
local temporada = { numero = 1, inicio = os.time(), campeoes = {} }
local liga = {} -- [idTime] = {j, v, e, d, gp, gc}

local function linhaLiga(id)
	if not liga[id] then liga[id] = { j = 0, v = 0, e = 0, d = 0, gp = 0, gc = 0 } end
	return liga[id]
end

local function pontos(l)
	return (l.v or 0) * C.PONTOS_VITORIA + (l.e or 0) * C.PONTOS_EMPATE
end

local function tabelaOrdenada()
	local lista = {}
	for _, t in ipairs(C.Times) do
		local l = liga[t.id] or {}
		table.insert(lista, {
			id = t.id, p = pontos(l), j = l.j or 0, v = l.v or 0, e = l.e or 0, d = l.d or 0,
			gp = l.gp or 0, gc = l.gc or 0, ordem = t.ordem,
		})
	end
	table.sort(lista, function(a, b)
		if a.p ~= b.p then return a.p > b.p end
		if a.v ~= b.v then return a.v > b.v end
		local sa, sb = a.gp - a.gc, b.gp - b.gc
		if sa ~= sb then return sa > sb end
		if a.gp ~= b.gp then return a.gp > b.gp end
		return a.ordem < b.ordem
	end)
	return lista
end

local function aplicarResultado(tab, id, feitos, sofridos)
	local l = tab[id] or { j = 0, v = 0, e = 0, d = 0, gp = 0, gc = 0 }
	l.j = (l.j or 0) + 1
	l.gp = (l.gp or 0) + feitos
	l.gc = (l.gc or 0) + sofridos
	if feitos > sofridos then
		l.v = (l.v or 0) + 1
	elseif feitos == sofridos then
		l.e = (l.e or 0) + 1
	else
		l.d = (l.d or 0) + 1
	end
	tab[id] = l
end

local function registrarNaLiga(idA, ga, idB, gb, contarB)
	aplicarResultado(liga, idA, ga, gb)
	if contarB then aplicarResultado(liga, idB, gb, ga) end
	if not store then return end
	local chave = "liga_" .. temporada.numero
	task.spawn(function()
		pcall(function()
			local novo = store:UpdateAsync(chave, function(old)
				old = type(old) == "table" and old or {}
				aplicarResultado(old, idA, ga, gb)
				if contarB then aplicarResultado(old, idB, gb, ga) end
				return old
			end)
			if type(novo) == "table" then liga = novo end
		end)
	end)
end

local function carregarLiga()
	local t = dsGet("temporada")
	if type(t) == "table" and t.numero then
		if t.numero ~= temporada.numero then liga = {} end
		temporada = t
		temporada.campeoes = temporada.campeoes or {}
	elseif store then
		pcall(function()
			local novo = store:UpdateAsync("temporada", function(old)
				if type(old) == "table" and old.numero then return old end
				return { numero = 1, inicio = os.time(), campeoes = {} }
			end)
			if type(novo) == "table" then temporada = novo end
		end)
	end
	local l = dsGet("liga_" .. temporada.numero)
	if type(l) == "table" then liga = l end
end

local fecharTemporadaCallback = nil -- avisa os jogadores (definido mais abaixo)

local function verificarFimTemporada()
	if os.time() < (temporada.inicio or 0) + C.DURACAO_TEMPORADA then return end
	local numeroAntigo = temporada.numero
	local campeao = tabelaOrdenada()[1]
	local campeaoId = (campeao and campeao.j > 0) and campeao.id or nil
	local fecheiEu = false
	local function novaTemporada(old)
		old = type(old) == "table" and old or temporada
		if old.numero ~= numeroAntigo then return old end -- outro servidor ja fechou
		fecheiEu = true
		local campeoes = old.campeoes or {}
		if campeaoId then table.insert(campeoes, { numero = numeroAntigo, id = campeaoId }) end
		while #campeoes > 20 do table.remove(campeoes, 1) end
		return { numero = numeroAntigo + 1, inicio = os.time(), campeoes = campeoes }
	end
	if store then
		local ok, novo = pcall(function() return store:UpdateAsync("temporada", novaTemporada) end)
		if ok and type(novo) == "table" then temporada = novo end
	else
		temporada = novaTemporada(temporada)
	end
	if temporada.numero ~= numeroAntigo then
		liga = {}
		if fecheiEu and campeaoId then
			local c = clubs[campeaoId]
			c.cofre = c.cofre + C.PREMIO_CAMPEAO
			c.titulos = c.titulos + 1
			salvarClube(campeaoId, "cofre", C.PREMIO_CAMPEAO)
			salvarClube(campeaoId, "titulos", 1)
		end
		if fecharTemporadaCallback then fecharTemporadaCallback(numeroAntigo, campeaoId) end
	end
end

task.spawn(function()
	carregarLiga()
	while true do
		task.wait(30)
		pcall(carregarLiga)
		pcall(verificarFimTemporada)
	end
end)

local pdata = {} -- [player] = {club=, moedas=}

local function salvarJogador(plr)
	local d = pdata[plr]
	if not d then return end
	local copia = { club = d.club, moedas = d.moedas }
	dsUpdate("p_" .. plr.UserId, function() return copia end)
end

---------------------------------------------------------------------
-- utilidades
---------------------------------------------------------------------
local function flat(v)
	local f = Vector3.new(v.X, 0, v.Z)
	if f.Magnitude < 1e-3 then return Vector3.new(1, 0, 0) end
	return f.Unit
end

local function onlineDoClube(id)
	local n = 0
	for _, d in pairs(pdata) do
		if d.club == id then n = n + 1 end
	end
	return n
end

local function noElenco(c, plr)
	if c.gk == plr then return "gk" end
	for i, p in ipairs(c.linha) do
		if p == plr then return "linha", i end
	end
	return nil
end

local function tirarDoElenco(c, plr)
	if c.gk == plr then c.gk = nil end
	for i = #c.linha, 1, -1 do
		if c.linha[i] == plr then table.remove(c.linha, i) end
	end
end

---------------------------------------------------------------------
-- aparencia: todos com o mesmo boneco simples (cabeca branca com rosto)
---------------------------------------------------------------------
local BRANCO = Color3.fromRGB(242, 242, 242)

local function descricaoPadrao()
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = BRANCO
	desc.TorsoColor = BRANCO
	desc.LeftArmColor = BRANCO
	desc.RightArmColor = BRANCO
	desc.LeftLegColor = BRANCO
	desc.RightLegColor = BRANCO
	return desc
end

-- boneco estilo ragdoll: as pecas do Roblox ficam invisiveis (so fisica) e o corpo
-- que aparece e desenhado no cliente, em corrente (ver Client.lua).
local ESCALA = 1.18 -- boneco mais alto: bracos e pernas compridos
-- posicao fixa do ombro e do quadril (corpo fino): o braco fica colado no tronco,
-- pendurado bem embaixo do ombro, e as pernas ficam juntas. Nao depende das juntas
-- do Roblox (que ele remonta sozinho), porque as articulacoes fisicas usam isto.
local function juntaAjustada(mt)
	local c0, c1 = mt.C0, mt.C1
	local nome = mt.Name
	local lado = string.sub(nome, 1, 4) == "Left" and -1 or 1
	local x = nil
	if string.find(nome, "Shoulder") then x = 0.64 elseif string.find(nome, "Hip") then x = 0.3 end
	if x then
		local p, q = c0.Position, c1.Position
		c0 = CFrame.new(Vector3.new(lado * x, p.Y, p.Z)) * c0.Rotation
		c1 = CFrame.new(Vector3.new(0, q.Y, q.Z)) * c1.Rotation
	end
	return c0, c1
end

local function estilizarBoneco(model)
	if model:GetAttribute("LWFBoneco") then return end
	model:SetAttribute("LWFBoneco", true)
	-- o Humanoid nao pode reescalar/remontar o boneco sozinho depois (isso recria as juntas)
	local humE = model:FindFirstChildOfClass("Humanoid")
	if humE then pcall(function() humE.AutomaticScalingEnabled = false end) end
	pcall(function() model:ScaleTo(ESCALA) end)
	for _, a in ipairs(model:GetChildren()) do
		if a:IsA("Accessory") or a:IsA("ShirtGraphic") then a:Destroy() end
	end
	-- as pecas do Roblox ficam invisiveis (so fisica). O corpo que aparece e desenhado
	-- no cliente (Client.lua, "CORPO DO BONECO"), montado em corrente a partir da bacia.
	for _, parte in ipairs(model:GetChildren()) do
		if parte:IsA("BasePart") then
			parte.Transparency = 1
			for _, d in ipairs(parte:GetChildren()) do
				if d:IsA("Decal") then d:Destroy() end
			end
		end
	end
	model:SetAttribute("LWFCabelo", math.random(1, #C.CABELOS))
	CollectionService:AddTag(model, "LWFBoneco")
end

-- cores, escudo e numero do corpo sao desenhados no cliente (atributos LWFTime/LWFGk/LWFNumero)
local function sincronizarVisual(_) end

local NOMES = {
	camisa = { UpperTorso = true, Torso = true, LeftUpperArm = true, RightUpperArm = true,
		["Left Arm"] = true, ["Right Arm"] = true },
	pele = { LeftLowerArm = true, RightLowerArm = true, LeftHand = true, RightHand = true, Head = true },
	calcao = { LowerTorso = true, LeftUpperLeg = true, RightUpperLeg = true, ["Left Leg"] = true, ["Right Leg"] = true },
	meiao = { LeftLowerLeg = true, RightLowerLeg = true, LeftFoot = true, RightFoot = true },
}

local function aplicarUniforme(model, time, goleiro)
	if not model or not time then return end
	model:SetAttribute("LWFTime", time.id)
	model:SetAttribute("LWFGk", goleiro and true or false)
	for _, obj in ipairs(model:GetChildren()) do
		if obj:IsA("Accessory") or obj:IsA("Shirt") or obj:IsA("Pants") or obj:IsA("ShirtGraphic") or obj:IsA("BodyColors") then
			obj:Destroy()
		end
	end
	local corCamisa = goleiro and time.goleiro or time.camisa
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			if NOMES.camisa[p.Name] then
				p.Color = corCamisa
			elseif NOMES.calcao[p.Name] then
				p.Color = goleiro and time.goleiro or time.calcao
			elseif NOMES.meiao[p.Name] then
				p.Color = goleiro and time.goleiro or time.meiao
			elseif NOMES.pele[p.Name] then
				p.Color = BRANCO
			end
		end
	end
	if not goleiro and (time.camisaId or 0) > 0 then
		local s = Instance.new("Shirt")
		s.ShirtTemplate = "rbxassetid://" .. time.camisaId
		s.Parent = model
	end
	if not goleiro and (time.calcaoId or 0) > 0 then
		local pa = Instance.new("Pants")
		pa.PantsTemplate = "rbxassetid://" .. time.calcaoId
		pa.Parent = model
	end
	sincronizarVisual(model)
end

---------------------------------------------------------------------
-- ragdoll (boneco molenga)
---------------------------------------------------------------------
local ragdollInfo = {} -- [model] = {motores={}, juntas={}, ate=0}
local quedaAte = {}    -- [model] = tempo: nao cai de novo por trombada antes disso

-- limites de cada articulacao (graus): cone e giro
local LIMITES = {
	Neck = { 30, 45 }, Waist = { 25, 35 },
	LeftShoulder = { 95, 175 }, RightShoulder = { 95, 175 },
	LeftElbow = { 12, 150 }, RightElbow = { 12, 150 },
	LeftWrist = { 25, 35 }, RightWrist = { 25, 35 },
	LeftHip = { 45, 115 }, RightHip = { 45, 115 },
	LeftKnee = { 8, 140 }, RightKnee = { 8, 140 },
	LeftAnkle = { 25, 35 }, RightAnkle = { 25, 35 },
}
local LEVE = PhysicalProperties.new(0.08, 0.3, 0.1)

local function prepararRagdoll(model)
	if ragdollInfo[model] then return ragdollInfo[model] end
	local info = { motores = {}, juntas = {}, musculos = {}, alvos = {}, ate = 0, colisao = {} }
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.BreakJointsOnDeath = false
		hum.RequiresNeck = false
	end
	local lt = model:FindFirstChild("LowerTorso")
	info.root = lt and lt:FindFirstChild("Root")
	info.ativo = info.root ~= nil -- boneco articulado so no R15
	for _, m in ipairs(model:GetDescendants()) do
		if m:IsA("Motor6D") and m.Name ~= "Root" and m.Name ~= "RootJoint" and m.Part0 and m.Part1 then
			local c0, c1 = juntaAjustada(m)
			m.C0, m.C1 = c0, c1
			local a0 = Instance.new("Attachment")
			a0.Name = "RagA0"
			a0.CFrame = c0
			a0.Parent = m.Part0
			local a1 = Instance.new("Attachment")
			a1.Name = "RagA1"
			a1.CFrame = c1
			a1.Parent = m.Part1
			local lim = LIMITES[m.Name] or { 50, 40 }
			local bs = Instance.new("BallSocketConstraint")
			bs.Attachment0 = a0
			bs.Attachment1 = a1
			bs.LimitsEnabled = true
			bs.UpperAngle = lim[1]
			bs.TwistLimitsEnabled = true
			bs.TwistLowerAngle = -lim[2]
			bs.TwistUpperAngle = lim[2]
			bs.Enabled = false
			bs.Parent = m.Parent
			table.insert(info.motores, m)
			table.insert(info.juntas, bs)
			if info.ativo then
				-- "musculo": puxa a junta para a pose que queremos, mas a fisica manda
				local alvo = Instance.new("Attachment")
				alvo.Name = "LWFAlvo_" .. m.Name
				alvo.CFrame = c0
				alvo:SetAttribute("Base", c0)
				alvo.Parent = m.Part0
				local ao = Instance.new("AlignOrientation")
				ao.Name = "LWFMusculo"
				ao.Mode = Enum.OrientationAlignmentMode.TwoAttachment
				ao.Attachment0 = a1
				ao.Attachment1 = alvo
				ao.RigidityEnabled = false
				ao.MaxTorque = 20000
				ao.Responsiveness = (m.Name == "Neck" or string.find(m.Name, "Wrist")) and 14 or 28
				ao.ReactionTorqueEnabled = false
				ao.Enabled = false
				ao.Parent = m.Parent
				table.insert(info.musculos, ao)
				info.alvos[m] = alvo
			end
		end
	end
	ragdollInfo[model] = info
	model.AncestryChanged:Connect(function()
		if not model.Parent then ragdollInfo[model] = nil quedaAte[model] = nil end
	end)
	if info.ativo then
		-- liga o boneco articulado: sem motores, so juntas fisicas + musculos
		for _, mt in ipairs(info.motores) do mt.Enabled = false end
		for _, bs in ipairs(info.juntas) do bs.Enabled = true end
		for _, ao in ipairs(info.musculos) do ao.Enabled = true end
		for _, pt in ipairs(model:GetChildren()) do
			if pt:IsA("BasePart") and pt.Name ~= "HumanoidRootPart" and pt.Name ~= "LowerTorso" then
				pt.CanCollide = false
				pt.CustomPhysicalProperties = LEVE
			end
		end
		model:SetAttribute("LWFFase", math.random() * 10)
		-- as pecas fisicas do Roblox sao bem mais largas que o boneco fino que aparece:
		-- se colidirem entre si, o tronco empurra os bracos para fora e uma perna empurra
		-- a outra (bracos longe e pernas abertas). Pecas do mesmo boneco nao colidem.
		local corpo = {}
		for _, pt in ipairs(model:GetChildren()) do
			if pt:IsA("BasePart") then table.insert(corpo, pt) end
		end
		for i = 1, #corpo do
			for j = i + 1, #corpo do
				local nc = Instance.new("NoCollisionConstraint")
				nc.Name = "LWFSemColisao"
				nc.Part0 = corpo[i]
				nc.Part1 = corpo[j]
				nc.Parent = corpo[i]
			end
		end
		-- trava: se o Roblox religar ou recriar uma junta rigida (ombro, quadril...),
		-- ela volta a ficar desligada, senao o braco fica preso longe do corpo
		local function travar(mt)
			if not mt:IsA("Motor6D") or mt.Name == "Root" or mt.Name == "RootJoint" then return end
			mt.Enabled = false
			mt:GetPropertyChangedSignal("Enabled"):Connect(function()
				if mt.Enabled then mt.Enabled = false end
			end)
		end
		for _, mt in ipairs(model:GetDescendants()) do travar(mt) end
		model.DescendantAdded:Connect(function(d)
			if d:IsA("Motor6D") then task.defer(travar, d) end
		end)
		-- encaixa cada peca na sua articulacao (do tronco para as pontas)
		for _ = 1, 4 do
			for _, mt in ipairs(info.motores) do
				if mt.Part0 and mt.Part1 then
					mt.Part1.CFrame = mt.Part0.CFrame * mt.C0 * mt.C1:Inverse()
				end
			end
		end
	end
	return info
end

local function emRagdoll(model)
	local info = ragdollInfo[model]
	return info ~= nil and info.ate > os.clock()
end

local function definirRagdoll(model, ligar)
	local info = prepararRagdoll(model)
	model:SetAttribute("LWFCaido", ligar and true or false) -- o cliente desenha o corpo molenga
	local hum = model:FindFirstChildOfClass("Humanoid")
	if info.ativo then
		-- caido: musculos desligam (molenga) e o corpo solta do HumanoidRootPart
		if info.root and info.root.Parent then info.root.Enabled = not ligar end
		for _, ao in ipairs(info.musculos) do
			if ao.Parent then ao.Enabled = not ligar end
		end
	else
		for _, m in ipairs(info.motores) do
			if m.Parent then m.Enabled = not ligar end
		end
		for _, j in ipairs(info.juntas) do
			if j.Parent then j.Enabled = ligar end
		end
	end
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			if ligar then
				if info.colisao[p] == nil then info.colisao[p] = p.CanCollide end
				p.CanCollide = true
			elseif info.colisao[p] ~= nil then
				p.CanCollide = info.colisao[p]
			end
		end
	end
	if not ligar then info.colisao = {} end
	local plr = Players:GetPlayerFromCharacter(model)
	if plr then
		remote:FireClient(plr, "ragdoll", ligar)
	elseif hum then
		hum:ChangeState(ligar and Enum.HumanoidStateType.Physics or Enum.HumanoidStateType.GettingUp)
	end
end

-- musculos dos bots buscando a pose (corrida, carrinho, chute...)
local function atualizarMusculos(model, t)
	local info = ragdollInfo[model]
	if not info or not info.ativo or info.ate > os.clock() then return end
	local r = model:FindFirstChild("HumanoidRootPart")
	if not r then return end
	local v = r.AssemblyLinearVelocity
	local vel = Vector3.new(v.X, 0, v.Z).Magnitude
	local pose = model:GetAttribute("LWFPose")
	local tt = t + (model:GetAttribute("LWFFase") or 0)
	for m, alvo in pairs(info.alvos) do
		if alvo.Parent then
			alvo.CFrame = (alvo:GetAttribute("Base") or m.C0) * C.alvoJunta(m.Name, tt, vel, pose)
		end
	end
end

local function derrubar(model, segundos)
	local info = prepararRagdoll(model)
	local fim = os.clock() + segundos
	local jaCaido = info.ate > os.clock()
	info.ate = math.max(info.ate, fim)
	if not jaCaido then definirRagdoll(model, true) end
	task.delay(segundos + 0.05, function()
		if ragdollInfo[model] and ragdollInfo[model].ate <= os.clock() + 0.01 and model.Parent then
			definirRagdoll(model, false)
		end
	end)
end

---------------------------------------------------------------------
-- bola
---------------------------------------------------------------------
local bola = Instance.new("Part")
bola.Name = "Bola"
bola.Shape = Enum.PartType.Ball
bola.Size = Vector3.new(2.2, 2.2, 2.2)
bola.Color = Color3.fromRGB(250, 250, 250)
bola.Material = Enum.Material.SmoothPlastic
bola.CustomPhysicalProperties = PhysicalProperties.new(0.35, 0.45, 0.45, 1, 1)
bola.Position = Vector3.new(0, 30, 0)
bola.Anchored = true
bola.Parent = workspace
do
	-- destaque para enxergar a bola de longe
	local hl = Instance.new("Highlight")
	hl.FillTransparency = 1
	hl.OutlineColor = Color3.fromRGB(20, 20, 20)
	hl.OutlineTransparency = 0.3
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = bola
end

do
	-- gomos pretos (12 pentagonos, como bola classica)
	local phi = (1 + math.sqrt(5)) / 2
	local vs = {}
	for _, a1 in ipairs({ -1, 1 }) do
		for _, b1 in ipairs({ -1, 1 }) do
			table.insert(vs, Vector3.new(0, a1, b1 * phi))
			table.insert(vs, Vector3.new(a1, b1 * phi, 0))
			table.insert(vs, Vector3.new(b1 * phi, 0, a1))
		end
	end
	local raio = bola.Size.X / 2
	for _, v in ipairs(vs) do
		local n = v.Unit
		local g = Instance.new("Part")
		g.Name = "Gomo"
		g.Shape = Enum.PartType.Cylinder
		g.Size = Vector3.new(0.06, 0.66, 0.66)
		g.Color = Color3.fromRGB(22, 22, 26)
		g.Material = Enum.Material.SmoothPlastic
		g.CanCollide = false
		g.CanTouch = false
		g.CanQuery = false
		g.Massless = true
		local pos = bola.Position + n * (raio - 0.02)
		g.CFrame = CFrame.lookAt(pos, pos + n) * CFrame.Angles(0, math.rad(90), 0)
		local w = Instance.new("WeldConstraint")
		w.Part0 = bola
		w.Part1 = g
		w.Parent = g
		g.Parent = bola
	end
end
local donoValor = Instance.new("ObjectValue")
donoValor.Name = "Dono"
donoValor.Parent = bola
local poseSegurando = nil -- goleiro com a bola nas maos / lateral
local poseTabela = nil

local dono = nil          -- model que esta com a bola
local donoDesde = 0
local ultimoChute = {}     -- [model] = tempo
local protecaoDrible = {}  -- [model] = ate

local function soltarBola(vel, spin)
	dono = nil
	bola.Anchored = false
	bola.CanCollide = true
	bola.AssemblyLinearVelocity = vel or Vector3.zero
	bola.AssemblyAngularVelocity = spin or Vector3.zero
	pcall(function() bola:SetNetworkOwner(nil) end)
end

local function colocarBola(pos)
	dono = nil
	bola.Anchored = true
	bola.CanCollide = true
	bola.CFrame = CFrame.new(pos)
	bola.AssemblyLinearVelocity = Vector3.zero
end

---------------------------------------------------------------------
-- partida
---------------------------------------------------------------------
local fila = {}        -- lista de ids de clubes buscando
local partida = nil
local participantes = {} -- [model] = {lado=1|2, gk=bool, bot=bool, player=Player|nil, slot=n, time=}

-- formacao 3-3-2 para o lado que defende o gol em -X (lado 1). Lado 2 espelha.
local FORM = {
	{ -0.62, -0.55 }, { -0.66, 0 }, { -0.62, 0.55 },
	{ -0.32, -0.6 }, { -0.36, 0 }, { -0.32, 0.6 },
	{ -0.08, -0.3 }, { -0.08, 0.3 },
}

local function golX(lado) -- gol que o lado DEFENDE
	return lado == 1 and -HALF_L or HALF_L
end

local function posicaoBase(lado, slot, gk)
	local s = (lado == 1) and 1 or -1
	if gk then
		return Vector3.new(-s * (HALF_L - 4), CHAO + 3, 0)
	end
	local f = FORM[slot] or FORM[1]
	return Vector3.new(f[1] * HALF_L * s, CHAO + 3, f[2] * HALF_W)
end

local function placarInfo()
	if not partida then return nil end
	local ta, tb = C.PorId[partida.a], C.PorId[partida.b]
	return {
		a = partida.a, b = partida.b,
		siglaA = ta.sigla, siglaB = tb.sigla,
		nomeA = ta.nome, nomeB = tb.nome,
		estadio = (partida.modo == "inter" and C.INTER_CHAVE[partida.idx] and C.INTER_CHAVE[partida.idx].estadio) or ta.estadio or "",
		ga = partida.gols[1], gb = partida.gols[2],
		minuto = partida.minuto,
		estado = partida.estado,
		ladoHumano = partida.ladoHumano,
	}
end

local function enviarPlacar()
	remote:FireAllClients("placar", placarInfo())
	-- telao
	local info = placarInfo()
	for _, nome in ipairs({ "TelaoNorte", "TelaoSul" }) do
		local tel = workspace:FindFirstChild(nome, true)
		if tel then
			local gui = tel:FindFirstChild("PlacarGui")
			local txt = gui and gui:FindFirstChild("Texto")
			if txt then
				if info then
					txt.Text = string.format("%s  %d  x  %d  %s\n%d'  •  %s", info.siglaA, info.ga, info.gb, info.siglaB, info.minuto, string.upper(info.estadio or ""))
				else
					txt.Text = C.NOME_JOGO
				end
			end
		end
	end
end

local function charsDoLado(lado)
	local t = {}
	for m, info in pairs(participantes) do
		if info.lado == lado and m.Parent then table.insert(t, m) end
	end
	return t
end

local function raiz(m)
	return m and m:FindFirstChild("HumanoidRootPart")
end

local function levarPara(model, pos, olharX)
	local r = raiz(model)
	if not r then return end
	local alvo = Vector3.new(olharX, pos.Y, pos.Z)
	model:PivotTo(CFrame.lookAt(pos, alvo))
	r.AssemblyLinearVelocity = Vector3.zero
end

local function posicionarTodos()
	for m, info in pairs(participantes) do
		if m.Parent then
			if emRagdoll(m) then
				ragdollInfo[m].ate = 0
				definirRagdoll(m, false)
			end
			local p = posicaoBase(info.lado, info.slot, info.gk)
			levarPara(m, p, 0)
		end
	end
end

local function congelar(sim)
	for m, info in pairs(participantes) do
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = sim and 0 or (info.bot and C.VEL_BOT or 20)
			hum.JumpPower = sim and 0 or 40
		end
	end
end

local deslizando = {} -- [model] = {ate=, acertados={}}

local function criarBot(time, lado, slot, gk, numero)
	local desc = descricaoPadrao()
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not rig then return nil end
	rig.Name = (gk and "Goleiro Bot " or "Bot ") .. numero
	local hum = rig:FindFirstChildOfClass("Humanoid")
	hum.DisplayName = rig.Name
	hum.WalkSpeed = C.VEL_BOT
	hum.UseJumpPower = true
	hum.JumpPower = 40
	rig:SetAttribute("LWFNumero", numero)
	rig.Parent = botsFolder
	aplicarUniforme(rig, time, gk)
	estilizarBoneco(rig)
	sincronizarVisual(rig)
	prepararRagdoll(rig)
	for _, p in ipairs(rig:GetDescendants()) do
		if p:IsA("BasePart") then
			pcall(function() p:SetNetworkOwner(nil) end)
		end
	end
	rig:SetAttribute("LWFBot", true)
	participantes[rig] = { lado = lado, gk = gk, bot = true, slot = slot, time = time, numero = numero }
	return rig
end

local function pegarBolaPorGoleiro(m)
	dono = m
	donoDesde = os.clock()
end

local function novoChute(m, vel)
	ultimoChute[m] = os.clock()
	local cb = partida and partida.cobranca
	if cb and cb.tipo == "LATERAL" and cb.m == m then
		-- arremesso com as maos: sai de cima da cabeca, em curva, sem chute forte
		local r = m:FindFirstChild("HumanoidRootPart")
		if r then
			local S = m:GetScale()
			local h = Vector3.new(vel.X, 0, vel.Z)
			if h.Magnitude < 0.1 then h = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z) end
			local forca = math.clamp(vel.Magnitude, 30, 70)
			bola.CFrame = CFrame.new(r.Position + h.Unit * 1.2 + Vector3.new(0, 2.6 * S, 0))
			vel = h.Unit * forca * 0.85 + Vector3.new(0, 9 + forca * 0.12, 0)
		end
	end
	soltarBola(vel, Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 10)
end

local function chutar(m, power, dir)
	if dono ~= m then return false end
	power = math.clamp(power, 0, 1)
	local r = raiz(m)
	if not r then return false end
	local d = dir
	if d.Magnitude < 1e-3 then d = r.CFrame.LookVector end
	d = d.Unit
	local y = math.clamp(d.Y, 0, 0.9)
	local f = flat(d)
	d = (f + Vector3.new(0, y, 0)).Unit
	local vel = d * (35 + 95 * power)
	bola.CFrame = CFrame.new(r.Position + f * 3 + Vector3.new(0, -1.6, 0))
	novoChute(m, vel)
	if not m:GetAttribute("LWFPose") then
		m:SetAttribute("LWFPose", "chute")
		task.delay(0.35, function()
			if m.Parent and m:GetAttribute("LWFPose") == "chute" then m:SetAttribute("LWFPose", nil) end
		end)
	end
	return true
end

local function chapeu(m)
	if dono ~= m then return false end
	local r = raiz(m)
	local f = flat(r.CFrame.LookVector)
	bola.CFrame = CFrame.new(r.Position + f * 2.5 + Vector3.new(0, -1.4, 0))
	novoChute(m, f * 26 + Vector3.new(0, 52, 0))
	return true
end

local function adversarioPerto(m, raio)
	local info = participantes[m]
	local r = raiz(m)
	if not info or not r then return nil end
	local melhor, md = nil, raio
	for o, oi in pairs(participantes) do
		if oi.lado ~= info.lado and o.Parent then
			local ro = raiz(o)
			if ro then
				local d = (ro.Position - r.Position).Magnitude
				if d < md then melhor, md = o, d end
			end
		end
	end
	return melhor, md
end

local ultimoRoubo = {}
local function roubar(m, chance)
	if dono == nil or dono == m then return false end
	local info, infoDono = participantes[m], participantes[dono]
	if not info or not infoDono or info.lado == infoDono.lado then return false end
	if infoDono.gk then return false end -- goleiro com a bola na mao nao pode ser roubado
	if (ultimoRoubo[m] or 0) > os.clock() - (info.bot and 1.4 or 0.9) then return false end
	if info.bot and not infoDono.bot and os.clock() - donoDesde < 0.9 then return false end
	ultimoRoubo[m] = os.clock()
	if (protecaoDrible[dono] or 0) > os.clock() then return false end
	if partida and partida.cobranca and partida.cobranca.m == dono then return false end
	local r, rd = raiz(m), raiz(dono)
	if not r or not rd then return false end
	if (r.Position - rd.Position).Magnitude > 6.5 then return false end
	if math.random() < chance then
		dono = m
		donoDesde = os.clock()
		return true
	end
	return false
end

-- pose do carrinho: corpo deitado para tras, perna da frente esticada na bola,
-- perna de tras dobrada e bracos abertos (muda o C0 dos motores, que replica)
local C0Original = {} -- [Motor6D] = CFrame
local POSE = "carrinho"
local POSE_GOLEIRO = "goleiro"
local POSE_LATERAL = "lateral"
local ROOT_CARRINHO = CFrame.new(0, -1.7, 0) * CFrame.Angles(math.rad(62), 0, 0)
local function aplicarPose(m, ligar, nome)
	if ligar then
		m:SetAttribute("LWFPose", nome)
	elseif m:GetAttribute("LWFPose") == nome then
		m:SetAttribute("LWFPose", nil)
	end
	if nome == POSE then
		-- o corpo inteiro deita para tras (junta Root, que continua motor)
		local lt = m:FindFirstChild("LowerTorso")
		local mt = lt and lt:FindFirstChild("Root")
		if mt then
			if C0Original[mt] == nil then C0Original[mt] = mt.C0 end
			mt.C0 = ligar and (C0Original[mt] * ROOT_CARRINHO) or C0Original[mt]
		end
	end
end
local function poseCarrinho(m, ligar)
	aplicarPose(m, ligar, POSE)
end

local faltaPendente = nil
local ultimoCarrinho = {}
local function carrinho(m)
	if (ultimoCarrinho[m] or 0) > os.clock() - 1.6 then return false end
	if emRagdoll(m) then return false end
	ultimoCarrinho[m] = os.clock()
	if dono == m then
		-- quem esta com a bola solta ela ao dar carrinho
		local r = raiz(m)
		novoChute(m, flat(r.CFrame.LookVector) * 30)
	end
	deslizando[m] = { ate = os.clock() + 0.6, acertados = {} }
	local info = participantes[m]
	if info and info.bot then
		local r = raiz(m)
		if r then
			local att = r:FindFirstChild("LWFAtt") or Instance.new("Attachment")
			att.Name = "LWFAtt"
			att.Parent = r
			local lv = Instance.new("LinearVelocity")
			lv.Attachment0 = att
			lv.RelativeTo = Enum.ActuatorRelativeTo.World
			lv.MaxForce = 60000
			lv.VectorVelocity = flat(r.CFrame.LookVector) * 50
			lv.Parent = r
			game:GetService("Debris"):AddItem(lv, 0.35)
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	local velAntes = hum and hum.WalkSpeed
	if hum then hum.WalkSpeed = 0 end
	poseCarrinho(m, true)
	task.delay(0.85, function()
		if not m.Parent then return end
		poseCarrinho(m, false)
		if hum and hum.WalkSpeed == 0 and velAntes and velAntes > 0 then hum.WalkSpeed = velAntes end
	end)
	return true
end

-- PONTE do goleiro: "alta" (pula esticado de lado) ou "baixa" (deita e estica rente ao chao)
local mergulhando = {} -- [model] = {ate=, tipo=, dir=Vector3}
local ultimaPonte = {}
local function ponte(m, tipo, dir)
	local info = participantes[m]
	if not info or not info.gk or emRagdoll(m) or dono == m then return false end
	if (ultimaPonte[m] or 0) > os.clock() - 1.3 then return false end
	local r = raiz(m)
	if not r then return false end
	tipo = (tipo == "baixa") and "baixa" or "alta"
	dir = flat(dir or Vector3.zero)
	if dir.Magnitude < 0.2 then dir = Vector3.zero else dir = dir.Unit end
	ultimaPonte[m] = os.clock()
	mergulhando[m] = { ate = os.clock() + 0.75, tipo = tipo, dir = dir }
	-- lado do corpo para onde cai (+1 direita do goleiro, -1 esquerda)
	local direita = r.CFrame.RightVector
	m:SetAttribute("LWFPonteLado", dir.Magnitude > 0 and (dir:Dot(direita) >= 0 and 1 or -1) or 0)
	m:SetAttribute("LWFPose", tipo == "alta" and "ponte_alta" or "ponte_baixa")
	if info.bot then
		local att = r:FindFirstChild("LWFAtt") or Instance.new("Attachment")
		att.Name = "LWFAtt"
		att.Parent = r
		local lv = Instance.new("LinearVelocity")
		lv.Attachment0 = att
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.MaxForce = 80000
		lv.VectorVelocity = dir * C.PONTE_VEL + Vector3.new(0, tipo == "alta" and 14 or -4, 0)
		lv.Parent = r
		game:GetService("Debris"):AddItem(lv, 0.32)
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	local velAntes = hum and hum.WalkSpeed
	if hum then hum.WalkSpeed = 0 end
	task.delay(0.95, function()
		mergulhando[m] = nil
		if not m.Parent then return end
		local pz = m:GetAttribute("LWFPose")
		if pz == "ponte_alta" or pz == "ponte_baixa" then m:SetAttribute("LWFPose", nil) end
		if hum and hum.WalkSpeed == 0 and velAntes and velAntes > 0 then hum.WalkSpeed = velAntes end
	end)
	return true
end

-- onde a bola vai cruzar a linha do gol que o lado defende (nil se nao vai)
local function previsaoGol(lado)
	local gx = golX(lado)
	local bp, v = bola.Position, bola.AssemblyLinearVelocity
	if math.abs(v.X) < 8 or (gx - bp.X) / v.X <= 0 then return nil end
	local tt = (gx - bp.X) / v.X
	local z = bp.Z + v.Z * tt
	local y = bp.Y + v.Y * tt - 0.5 * workspace.Gravity * tt * tt
	if y < CHAO then y = CHAO + 0.6 end
	return tt, z, y - CHAO
end

local pedidos = {} -- [model] = ate
local function pedirBola(m)
	pedidos[m] = os.clock() + 3
	local head = m:FindFirstChild("Head")
	if not head then return end
	local old = head:FindFirstChild("TocaAqui")
	if old then old:Destroy() end
	local bb = Instance.new("BillboardGui")
	bb.Name = "TocaAqui"
	bb.Size = UDim2.fromOffset(110, 30)
	bb.StudsOffset = Vector3.new(0, 3.2, 0)
	bb.AlwaysOnTop = true
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundColor3 = Color3.fromRGB(16, 24, 38)
	tl.TextColor3 = Color3.fromRGB(242, 183, 5)
	tl.Font = Enum.Font.GothamBlack
	tl.TextScaled = true
	tl.Text = "TOCA AQUI!"
	tl.Parent = bb
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 6)
	cr.Parent = tl
	bb.Parent = head
	game:GetService("Debris"):AddItem(bb, 3)
end

local function enviarPosse()
	local uid = nil
	if dono then
		local p = Players:GetPlayerFromCharacter(dono)
		uid = p and p.UserId or nil
	end
	remote:FireAllClients("posse", uid)
end

local ultimoDonoEnviado = false
local function verificarPosse()
	if dono ~= ultimoDonoEnviado then
		ultimoDonoEnviado = dono
		enviarPosse()
	end
end

---------------------------------------------------------------------
-- IA dos bots
---------------------------------------------------------------------
local function passarPara(m, alvo)
	local r, ra = raiz(m), raiz(alvo)
	if not r or not ra then return false end
	local delta = ra.Position + ra.AssemblyLinearVelocity * 0.4 - r.Position
	local dist = flat(delta).Magnitude
	local f = flat(delta)
	local y = 0.04
	local _, dAdv = adversarioPerto(m, 14)
	if dAdv and dAdv < 9 then y = 0.32 end
	local power = math.clamp((dist * 1.05 + 18 - 35) / 95, 0.05, 0.85)
	return chutar(m, power, f + Vector3.new(0, y, 0))
end

local function companheiroLivre(m)
	local info = participantes[m]
	local r = raiz(m)
	local melhor, nota = nil, -math.huge
	local ataqueX = info.lado == 1 and 1 or -1
	for o, oi in pairs(participantes) do
		if o ~= m and oi.lado == info.lado and not oi.gk and o.Parent then
			local ro = raiz(o)
			if ro then
				local dist = (ro.Position - r.Position).Magnitude
				if dist > 12 and dist < 110 then
					local _, dAdv = adversarioPerto(o, 30)
					local livre = dAdv or 30
					local avanco = (ro.Position.X - r.Position.X) * ataqueX
					local n = livre * 1.5 + avanco * 0.6 - dist * 0.15
					if pedidos[o] and pedidos[o] > os.clock() then n = n + 40 end
					if n > nota then melhor, nota = o, n end
				end
			end
		end
	end
	return melhor
end

local proximaDecisao = {}
local function iaBot(m, info, dt)
	local hum = m:FindFirstChildOfClass("Humanoid")
	local r = raiz(m)
	if not hum or not r or emRagdoll(m) then return end
	local agora = os.clock()
	local bp = bola.Position
	local ataqueX = info.lado == 1 and 1 or -1
	local golAdv = Vector3.new(ataqueX * HALF_L, CHAO, 0)

	local cbIA = partida and partida.cobranca
	if cbIA and cbIA.penalti and cbIA.m == m then
		hum:MoveTo(r.Position)
		return
	end
	if cbIA and not cbIA.penalti and not info.gk and info.lado ~= cbIA.lado and dono == cbIA.m then
		-- bola parada do outro time: espera longe, entre a bola e o proprio gol
		local R = (cbIA.tipo == "LATERAL" and 8 or 11) + 2
		local meuGol = Vector3.new(golX(info.lado), CHAO, 0)
		local d = flat(r.Position - bp)
		if d.Magnitude < 0.1 then d = flat(meuGol - bp) end
		if d.Magnitude < R then
			hum:MoveTo(bp + d.Unit * R)
		else
			hum:MoveTo(r.Position)
		end
		return
	end
	if info.gk then
		local gx = golX(info.lado)
		if cbIA and cbIA.penalti and dono == cbIA.m and cbIA.lado ~= info.lado then
			-- penalti: fica na linha, mexendo um pouco
			hum:MoveTo(Vector3.new(gx + ataqueX * 1.5, CHAO, math.sin(agora * 2.2) * 3))
			return
		end
		if dono == m then
			if agora - donoDesde > 1.0 then
				local alvo = companheiroLivre(m)
				if alvo then
					passarPara(m, alvo)
				else
					chutar(m, 0.8, Vector3.new(ataqueX, 0.45, (math.random() - 0.5)))
				end
			end
			hum:MoveTo(r.Position)
			return
		end
		-- longe demais do gol (ou caiu pelo chao): volta pro gol na hora
		if math.abs(r.Position.X - gx) > 30 or math.abs(r.Position.Z) > 40 or r.Position.Y < CHAO - 6 then
			levarPara(m, posicaoBase(info.lado, info.slot, true), 0)
			return
		end
		if not dono and not mergulhando[m] then
			local tt, zP, yP = previsaoGol(info.lado)
			if tt and tt < 0.6 and math.abs(zP) < C.GOAL_W / 2 + 2 and yP < C.GOAL_H + 1.5 then
				local dz = zP - r.Position.Z
				local alcance = yP < 6 and 3.2 or 0
				if math.abs(dz) > alcance or yP > 6 then
					-- reflexo do bot: as vezes demora ou erra o lado
					local q = math.random()
					if q < 0.12 then
						proximaDecisao[m] = agora + 0.4
					elseif not proximaDecisao[m] or proximaDecisao[m] <= agora then
						local lado = dz >= 0 and 1 or -1
						if q > 0.93 then lado = -lado end
						ponte(m, yP > 3.4 and "alta" or "baixa", Vector3.new(0, 0, lado * math.min(1, math.abs(dz) / 4 + 0.3)))
						return
					end
				end
			end
		end
		if mergulhando[m] then return end
		local dBola = (Vector3.new(bp.X, 0, bp.Z) - Vector3.new(gx, 0, 0)).Magnitude
		local alvo
		if not dono and dBola < 16 and math.abs(bp.Z) < C.GOAL_W then
			-- bola solta pertinho do gol: sai pra pegar
			alvo = Vector3.new(bp.X, CHAO, bp.Z)
		else
			-- fica no gol, acompanhando a bola de lado a lado
			alvo = Vector3.new(gx + ataqueX * 3, CHAO, math.clamp(bp.Z * 0.35, -C.GOAL_W / 2 + 2, C.GOAL_W / 2 - 2))
		end
		hum:MoveTo(alvo)
		return
	end

	if dono == m then
		local dGol = (golAdv - r.Position).Magnitude
		proximaDecisao[m] = proximaDecisao[m] or 0
		if agora >= proximaDecisao[m] then
			proximaDecisao[m] = agora + 0.35
			if dGol < 60 and agora - donoDesde > 0.3 then
				local z = (math.random() - 0.5) * (C.GOAL_W - 6)
				local alvo = Vector3.new(golAdv.X, 0, z) - r.Position
				chutar(m, 0.75 + math.random() * 0.25, flat(alvo) + Vector3.new(0, 0.05 + math.random() * 0.12, 0))
				return
			end
			local adv, dAdv = adversarioPerto(m, 12)
			if adv and dAdv < 8 and agora - donoDesde > 0.4 then
				local alvo = companheiroLivre(m)
				if alvo and math.random() < 0.75 then
					passarPara(m, alvo)
					return
				elseif math.random() < 0.25 then
					chapeu(m)
					return
				end
			end
			if math.random() < 0.06 then
				local alvo = companheiroLivre(m)
				if alvo then passarPara(m, alvo) return end
			end
		end
		local desvio = math.sin(agora * 1.3 + (info.numero or 1)) * 14
		hum:MoveTo(Vector3.new(golAdv.X, CHAO, math.clamp(desvio, -HALF_W + 5, HALF_W - 5)))
		return
	end

	-- quem do time esta mais perto da bola vai nela
	local meuLado = info.lado
	local maisPerto, md = nil, math.huge
	for o, oi in pairs(participantes) do
		if oi.lado == meuLado and not oi.gk and o.Parent and not emRagdoll(o) then
			local ro = raiz(o)
			if ro then
				local d = (ro.Position - bp).Magnitude
				-- humanos tem prioridade: bots nao "roubam" a jogada de um humano perto
				if not oi.bot then d = d - 6 end
				if d < md then maisPerto, md = o, d end
			end
		end
	end
	local donoInfo = dono and participantes[dono]
	local timeTemBola = donoInfo and donoInfo.lado == meuLado

	if maisPerto == m and not timeTemBola then
		local alvo = bp
		if dono then
			local rd = raiz(dono)
			if rd then alvo = rd.Position + rd.AssemblyLinearVelocity * 0.25 end
			local dist = (r.Position - alvo).Magnitude
			if dist < 6 then
				if math.random() < 0.06 and (ultimoCarrinho[m] or 0) < agora - 5 then
					carrinho(m)
				else
					roubar(m, 0.2)
				end
			end
		end
		hum:MoveTo(Vector3.new(alvo.X, CHAO, alvo.Z))
		return
	end

	-- posicao tatica
	local base = posicaoBase(info.lado, info.slot, false)
	local avancoBola = math.clamp(bp.X, -HALF_L, HALF_L) * 0.5
	local x = base.X + avancoBola + (timeTemBola and ataqueX * 18 or -ataqueX * 4)
	local z = base.Z + bp.Z * 0.25
	x = math.clamp(x, -HALF_L + 8, HALF_L - 8)
	z = math.clamp(z, -HALF_W + 6, HALF_W - 6)
	hum:MoveTo(Vector3.new(x, CHAO, z))
end

---------------------------------------------------------------------
-- fluxo da partida
---------------------------------------------------------------------
local function mensagem(texto, seg)
	remote:FireAllClients("msg", texto, seg or 3)
end

local function pontapeInicial(ladoSaida)
	partida.estado = "saida"
	partida.cobranca = nil
	colocarBola(Vector3.new(0, CHAO + 1.2, 0))
	posicionarTodos()
	congelar(true)
	enviarPlacar()
	task.delay(2.5, function()
		if not partida or partida.estado ~= "saida" then return end
		congelar(false)
		soltarBola(Vector3.zero)
		partida.estado = "jogando"
		enviarPlacar()
	end)
end

local enviarEstadoTodos -- definido mais abaixo

local terminarInter -- modo Intercontinental (definido mais abaixo)
local function terminarPartida()
	if not partida then return end
	if partida.modo == "inter" then return terminarInter() end
	partida.estado = "fim"
	enviarPlacar()
	local ga, gb = partida.gols[1], partida.gols[2]
	local ta, tb = C.PorId[partida.a], C.PorId[partida.b]
	mensagem(string.format("FIM DE JOGO\n%s %d x %d %s", ta.nome, ga, gb, tb.nome), 6)
	local function resultado(lado)
		local meu, deles = partida.gols[lado], partida.gols[3 - lado]
		if meu > deles then return "v" elseif meu == deles then return "e" end
		return "d"
	end
	registrarNaLiga(partida.a, ga, partida.b, gb, not partida.contraBots)
	for lado, idc in ipairs({ partida.a, partida.b }) do
		if not (lado == 2 and partida.contraBots) then
			local res = resultado(lado)
			local c = clubs[idc]
			c[res] = c[res] + 1
			salvarClube(idc, res, 1)
			if res == "v" then
				c.cofre = c.cofre + C.COFRE_VITORIA
				salvarClube(idc, "cofre", C.COFRE_VITORIA)
			end
		end
	end
	for m, info in pairs(participantes) do
		if info.player and pdata[info.player] then
			local res = resultado(info.lado)
			local ganho = res == "v" and C.MOEDAS_VITORIA or (res == "e" and C.MOEDAS_EMPATE or C.MOEDAS_DERROTA)
			pdata[info.player].moedas = pdata[info.player].moedas + ganho
			salvarJogador(info.player)
			remote:FireClient(info.player, "msg", "+" .. ganho .. " moedas", 4)
		end
	end
	task.delay(6, function()
		for m, info in pairs(participantes) do
			if info.bot then
				m:Destroy()
			elseif info.player and m.Parent then
				if emRagdoll(m) then ragdollInfo[m].ate = 0 definirRagdoll(m, false) end
				local hum = m:FindFirstChildOfClass("Humanoid")
				if hum then hum.WalkSpeed = 20 hum.JumpPower = 40 end
				levarPara(m, C.LOBBY + Vector3.new(math.random(-12, 12), 0, math.random(-8, 8)), 0)
				local d = pdata[info.player]
				if d and d.club then aplicarUniforme(m, C.PorId[d.club], false) end
			end
		end
		participantes = {}
		partida = nil
		colocarBola(Vector3.new(0, CHAO + 1.2, 0))
		enviarPlacar()
		enviarEstadoTodos()
	end)
end

local function gol(ladoQueFez)
	if not partida or partida.estado ~= "jogando" then return end
	partida.gols[ladoQueFez] = partida.gols[ladoQueFez] + 1
	partida.estado = "gol"
	local t = C.PorId[ladoQueFez == 1 and partida.a or partida.b]
	local autor = partida.ultimoToque
	local nomeAutor = ""
	if autor and autor.Parent then
		local hum = autor:FindFirstChildOfClass("Humanoid")
		nomeAutor = hum and hum.DisplayName or autor.Name
	end
	mensagem("GOOOL DO " .. string.upper(t.nome) .. "!\n" .. nomeAutor, 3.5)
	enviarPlacar()
	task.delay(4, function()
		if partida and partida.estado == "gol" then
			pontapeInicial(3 - ladoQueFez)
		end
	end)
end


---------------------------------------------------------------------
-- lateral, escanteio e tiro de meta
-- a bola vai para o time que NAO tocou por ultimo, e o jogo escolhe
-- um jogador desse time para cobrar.
---------------------------------------------------------------------
local function maisPerto(lado, pos, soGoleiro)
	local melhor, md = nil, math.huge
	for m, info in pairs(participantes) do
		if info.lado == lado and m.Parent and (info.gk == (soGoleiro == true) or (not soGoleiro and not info.gk)) then
			local r = raiz(m)
			if r then
				local d = (r.Position - pos).Magnitude
				if d < md then melhor, md = m, d end
			end
		end
	end
	return melhor
end

local montarCobranca -- definido logo abaixo
local function bolaFora(bp, pelaLinhaDeFundo)
	if not partida or partida.estado ~= "jogando" then return end
	local ultimo = partida.ultimoToque
	local infoUlt = ultimo and participantes[ultimo]
	local ladoUlt = infoUlt and infoUlt.lado or math.random(1, 2)
	local ladoCobra = 3 - ladoUlt
	local tipo, spot, olhar
	local sz = bp.Z >= 0 and 1 or -1
	if not pelaLinhaDeFundo then
		tipo = "LATERAL"
		spot = Vector3.new(math.clamp(bp.X, -HALF_L + 3, HALF_L - 3), CHAO + 1.1, sz * (HALF_W - 0.8))
		olhar = Vector3.new(0, 0, -sz)
	else
		local sx = bp.X >= 0 and 1 or -1
		local defensor = (sx > 0) and 2 or 1 -- quem defende esse gol
		if ladoUlt == defensor then
			tipo = "ESCANTEIO"
			ladoCobra = 3 - defensor
			spot = Vector3.new(sx * (HALF_L - 1.2), CHAO + 1.1, sz * (HALF_W - 1.2))
			olhar = (Vector3.new(sx * (HALF_L - 12), 0, 0) - Vector3.new(spot.X, 0, spot.Z)).Unit
		else
			tipo = "TIRO DE META"
			ladoCobra = defensor
			spot = Vector3.new(sx * (HALF_L - 9), CHAO + 1.1, 0)
			olhar = Vector3.new(-sx, 0, 0)
		end
	end

	local cobrador
	if tipo == "TIRO DE META" then cobrador = maisPerto(ladoCobra, spot, true) end
	cobrador = cobrador or maisPerto(ladoCobra, spot, false) or maisPerto(ladoCobra, spot, true)
	if not cobrador then return end
	montarCobranca(cobrador, ladoCobra, tipo, spot, olhar)
end

montarCobranca = function(cobrador, ladoCobra, tipo, spot, olhar)
	local sz = spot.Z >= 0 and 1 or -1
	local penalti = (tipo == "PÊNALTI")
	partida.estado = "bolaParada"
	soltarBola(Vector3.zero)
	colocarBola(spot)
	local info = participantes[cobrador]
	if emRagdoll(cobrador) then
		ragdollInfo[cobrador].ate = 0
		definirRagdoll(cobrador, false)
	end
	local dist = info.gk and 1.8 or 2.6
	local posCob = Vector3.new(spot.X, CHAO + 3, spot.Z) - olhar * dist
	cobrador:PivotTo(CFrame.lookAt(posCob, posCob + olhar))
	local rc = raiz(cobrador)
	if rc then rc.AssemblyLinearVelocity = Vector3.zero end
	if penalti then
		-- todo mundo sai da area; o goleiro fica na linha do gol
		local sx = spot.X >= 0 and 1 or -1
		local gxp = sx * HALF_L
		for m, oi in pairs(participantes) do
			if m ~= cobrador and m.Parent then
				if emRagdoll(m) then
					ragdollInfo[m].ate = 0
					definirRagdoll(m, false)
				end
				local r = raiz(m)
				if r then
					if oi.gk and oi.lado ~= ladoCobra then
						local p = Vector3.new(gxp - sx * 1.5, CHAO + 3, 0)
						m:PivotTo(CFrame.lookAt(p, p - Vector3.new(sx, 0, 0)))
					elseif math.abs(r.Position.X - gxp) < 40 and math.abs(r.Position.Z) < 44 then
						local z = math.clamp(r.Position.Z, -HALF_W + 3, HALF_W - 3)
						local p = Vector3.new(gxp - sx * (42 + math.random() * 6), CHAO + 3, z)
						m:PivotTo(CFrame.lookAt(p, Vector3.new(gxp, CHAO + 3, 0)))
					end
					r.AssemblyLinearVelocity = Vector3.zero
				end
			end
		end
		congelar(true)
		for m, oi in pairs(participantes) do
			if oi.gk and oi.lado ~= ladoCobra then
				local h = m:FindFirstChildOfClass("Humanoid")
				if h then h.WalkSpeed = 14 end -- goleiro pode se mexer na linha
			end
		end
	end
	-- afasta os adversarios
	for m, oi in pairs(participantes) do
		if oi.lado ~= ladoCobra and m.Parent and not penalti then
			local r = raiz(m)
			if r then
				local d = Vector3.new(r.Position.X - spot.X, 0, r.Position.Z - spot.Z)
				if d.Magnitude < 10 then
					local dir = d.Magnitude > 0.1 and d.Unit or Vector3.new(-math.sign(spot.X) + 0.01, 0, -sz).Unit
					local novo = Vector3.new(spot.X, r.Position.Y, spot.Z) + dir * 11
					novo = Vector3.new(math.clamp(novo.X, -HALF_L + 2, HALF_L - 2), novo.Y, math.clamp(novo.Z, -HALF_W + 2, HALF_W - 2))
					m:PivotTo(CFrame.new(novo) * r.CFrame.Rotation)
				end
			end
		end
	end
	dono = cobrador
	donoDesde = os.clock()
	partida.ultimoToque = cobrador
	partida.cobranca = { m = cobrador, ate = os.clock() + (info.bot and (penalti and 2.8 or 2.2) or 9), tipo = tipo, penalti = penalti, lado = ladoCobra }
	local hum = cobrador:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = 0 end
	local t = C.PorId[ladoCobra == 1 and partida.a or partida.b]
	local nome = hum and hum.DisplayName or cobrador.Name
	mensagem(tipo .. " PARA O " .. string.upper(t.nome) .. "\n" .. nome .. " cobra", penalti and 3 or 2)
	if info.player then
		if penalti then
			remote:FireClient(info.player, "msg", "VOCÊ BATE O PÊNALTI!\nMire no canto com a câmera e CHUTE", 3)
		else
			remote:FireClient(info.player, "msg", "VOCÊ COBRA O " .. tipo .. "!\nMire com a câmera e CHUTE (ou PASSE)", 3)
		end
	end
	if penalti and partida.modo == "inter" and partida.humano and ladoCobra ~= partida.ladoHumano then
		remote:FireClient(partida.humano, "msg", "PÊNALTI CONTRA!\nAperte TROCAR [C] para controlar o goleiro", 3)
	end
	enviarPlacar()
	task.delay(1.2, function()
		if partida and partida.estado == "bolaParada" then
			partida.estado = "jogando"
		end
	end)
end


-- FALTA e PÊNALTI
local function marcarFalta(autor, vitima, pos)
	if not partida or partida.estado ~= "jogando" or partida.cobranca then return end
	local ia, iv = participantes[autor], participantes[vitima]
	if not ia or not iv then return end
	local gx = golX(ia.lado) -- gol que o autor defende
	local sx = gx >= 0 and 1 or -1
	local naArea = math.abs(pos.X - gx) <= 36 and math.abs(pos.Z) <= 40
	local hA = autor:FindFirstChildOfClass("Humanoid")
	local nomeAutor = hA and hA.DisplayName or autor.Name
	if naArea then
		local cobrador = (not iv.gk) and vitima or maisPerto(iv.lado, pos, false)
		if not cobrador then return end
		mensagem("PÊNALTI!\nFalta de " .. nomeAutor, 2)
		local spot = Vector3.new(gx - sx * 24, CHAO + 1.1, 0)
		task.delay(1.2, function()
			if partida and partida.estado == "jogando" and not partida.cobranca then
				montarCobranca(cobrador, iv.lado, "PÊNALTI", spot, Vector3.new(sx, 0, 0))
			end
		end)
	else
		local spot = Vector3.new(math.clamp(pos.X, -HALF_L + 3, HALF_L - 3), CHAO + 1.1, math.clamp(pos.Z, -HALF_W + 3, HALF_W - 3))
		-- cobra olhando para o gol adversario
		local alvo = Vector3.new(-golX(iv.lado), 0, 0)
		local olhar = flat(alvo - spot)
		if olhar.Magnitude < 0.1 then olhar = Vector3.new(-sx, 0, 0) end
		mensagem("FALTA de " .. nomeAutor .. "!", 1.5)
		task.delay(1.0, function()
			if partida and partida.estado == "jogando" and not partida.cobranca then
				local cob = vitima.Parent and vitima or maisPerto(iv.lado, spot, false)
				if cob then montarCobranca(cob, iv.lado, "FALTA", spot, olhar.Unit) end
			end
		end)
	end
end

local function atualizarCobranca(agora)
	local cb = partida and partida.cobranca
	if not cb then return end
	local m = cb.m
	local info = participantes[m]
	if dono ~= m or not m.Parent or not info then
		-- ja cobrou: solta o cobrador
		partida.cobranca = nil
		if cb.penalti then
			congelar(false)
		end
		local hum = m.Parent and m:FindFirstChildOfClass("Humanoid")
		if hum and info then hum.WalkSpeed = info.bot and C.VEL_BOT or 20 end
		return
	end
	if cb.penalti and partida.estado == "jogando" and agora > cb.ate then
		-- bot (ou quem demorou) bate no canto
		local r = raiz(m)
		local sx = bola.Position.X >= 0 and 1 or -1
		local canto = (math.random() < 0.5 and -1 or 1) * (4 + math.random() * 6.5)
		local alvo = Vector3.new(sx * (HALF_L + 2), 0, canto)
		local d = r and flat(alvo - r.Position) or Vector3.new(sx, 0, 0)
		chutar(m, 0.6 + math.random() * 0.25, d + Vector3.new(0, 0.03 + math.random() * 0.12, 0))
		return
	end
	if partida.estado == "jogando" and agora > cb.ate then
		-- demorou: o jogo passa a bola sozinho
		local alvo = companheiroLivre(m)
		if not (alvo and passarPara(m, alvo)) then
			local r = raiz(m)
			local frente = r and flat(r.CFrame.LookVector) or Vector3.new(1, 0, 0)
			chutar(m, 0.55, frente + Vector3.new(0, 0.35, 0))
		end
	end
end

local function iniciarPartida(idA, idB, contraBots)
	partida = {
		a = idA, b = idB, contraBots = contraBots,
		gols = { 0, 0 }, minuto = 0, acumulado = 0,
		estado = "saida", intervaloFeito = false,
	}
	participantes = {}
	local numeroBot = 0
	for lado, idc in ipairs({ idA, idB }) do
		local time = C.PorId[idc]
		local c = clubs[idc]
		c.buscando = false
		local humanosLinha = {}
		local gkPlayer = nil
		if not (lado == 2 and contraBots) then
			gkPlayer = c.gk
			for _, p in ipairs(c.linha) do table.insert(humanosLinha, p) end
		end
		-- goleiro
		if gkPlayer and gkPlayer.Character then
			participantes[gkPlayer.Character] = { lado = lado, gk = true, bot = false, player = gkPlayer, slot = 0, time = time }
			aplicarUniforme(gkPlayer.Character, time, true)
			prepararRagdoll(gkPlayer.Character)
		else
			numeroBot = numeroBot + 1
			criarBot(time, lado, 0, true, numeroBot)
		end
		-- linha: humanos primeiro, bots completam ate 8
		for slot = 1, C.MAX_LINHA do
			local p = humanosLinha[slot]
			if p and p.Character then
				participantes[p.Character] = { lado = lado, gk = false, bot = false, player = p, slot = slot, time = time }
				aplicarUniforme(p.Character, time, false)
				prepararRagdoll(p.Character)
			else
				numeroBot = numeroBot + 1
				criarBot(time, lado, slot, false, numeroBot)
			end
		end
	end
	for m, info in pairs(participantes) do
		if info.player then
			remote:FireClient(info.player, "entrouPartida", info.lado, info.gk)
		end
	end
	local ta, tb = C.PorId[idA], C.PorId[idB]
	mensagem(ta.nome .. "  x  " .. tb.nome, 3)
	pontapeInicial(1)
	enviarEstadoTodos()
end

---------------------------------------------------------------------
-- estado para os clientes
---------------------------------------------------------------------

---------------------------------------------------------------------
-- MODO INTERCONTINENTAL DE CLUBES
-- 1 pessoa controla o time inteiro: joga com quem esta com a bola.
-- Os outros jogos da chave sao simulados.
---------------------------------------------------------------------
local carregarPersonagem -- definido mais abaixo
local torneios = {} -- [plr] = { meu=id, jogos={[chave]={a,b,ga,gb,pa,pb,venc}}, prox=indice|nil, fim=bool, campeao=id, eliminado=bool }

local function nomeTime(id) return C.PorId[id] and C.PorId[id].nome or id end

local function resolverId(t, ref)
	if string.sub(ref, 1, 1) == "@" then
		local j = t.jogos[string.sub(ref, 2)]
		return j and j.venc or nil
	end
	return ref
end

local function golsSimulados(forcaMinha, forcaDeles)
	local media = math.clamp(1.3 + (forcaMinha - forcaDeles) * 0.04, 0.25, 3.2)
	local g = 0
	for _ = 1, 8 do
		if math.random() < media / 8 then g = g + 1 end
	end
	return g
end

local function penaltis()
	local pa, pb = 0, 0
	for i = 1, 5 do
		if math.random() < 0.75 then pa = pa + 1 end
		if math.random() < 0.75 then pb = pb + 1 end
	end
	while pa == pb do
		local ka, kb = math.random() < 0.75, math.random() < 0.75
		if ka then pa = pa + 1 end
		if kb then pb = pb + 1 end
	end
	return pa, pb
end

local function registrarJogo(t, idx, ga, gb, pa, pb)
	local def = C.INTER_CHAVE[idx]
	local a, b = resolverId(t, def.a), resolverId(t, def.b)
	local venc
	if ga ~= gb then
		venc = ga > gb and a or b
	else
		if not pa then pa, pb = penaltis() end
		venc = pa > pb and a or b
	end
	t.jogos[def.chave] = { a = a, b = b, ga = ga, gb = gb, pa = ga == gb and pa or nil, pb = ga == gb and pb or nil, venc = venc }
end

-- simula os jogos ate o proximo jogo do time da pessoa (ou ate o fim)
local function avancarTorneio(t)
	t.prox = nil
	for idx, def in ipairs(C.INTER_CHAVE) do
		if not t.jogos[def.chave] then
			local a, b = resolverId(t, def.a), resolverId(t, def.b)
			if (a == t.meu or b == t.meu) and not t.eliminado then
				t.prox = idx
				return
			end
			local fa, fb = C.INTER_FORCA[a] or 75, C.INTER_FORCA[b] or 75
			registrarJogo(t, idx, golsSimulados(fa, fb), golsSimulados(fb, fa))
		end
	end
	t.fim = true
	t.campeao = t.jogos.j5 and t.jogos.j5.venc
end

local function estadoTorneio(plr)
	local t = torneios[plr]
	if not t then return nil end
	local lista = {}
	for idx, def in ipairs(C.INTER_CHAVE) do
		local j = t.jogos[def.chave]
		local a, b = resolverId(t, def.a), resolverId(t, def.b)
		table.insert(lista, {
			nome = def.nome, a = a, b = b,
			ga = j and j.ga, gb = j and j.gb, pa = j and j.pa, pb = j and j.pb,
			venc = j and j.venc, proximo = (t.prox == idx),
		})
	end
	return { meu = t.meu, jogos = lista, fim = t.fim == true, campeao = t.campeao, eliminado = t.eliminado == true,
		campoLivre = partida == nil }
end

local function enviarTorneio(plr)
	remote:FireClient(plr, "inter", estadoTorneio(plr))
end

local marcadores = {}
local function marcar(m)
	for _, g in ipairs(marcadores) do g:Destroy() end
	marcadores = {}
	local r = raiz(m)
	if not r then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "LWFControle"
	bb.Size = UDim2.fromOffset(40, 40)
	bb.StudsOffset = Vector3.new(0, 4.6, 0)
	bb.AlwaysOnTop = true
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "▼"
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = Color3.fromRGB(242, 183, 5)
	t.TextStrokeTransparency = 0.2
	t.Parent = bb
	bb.Parent = r
	table.insert(marcadores, bb)
end

local function donoDeRede(m, plr)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			pcall(function() p:SetNetworkOwner(plr) end)
		end
	end
end

-- a pessoa passa a controlar o boneco m (um bot do time dela)
local function possuir(plr, m)
	if not partida or partida.modo ~= "inter" or not m or not m.Parent then return end
	local info = participantes[m]
	if not info or info.lado ~= partida.ladoHumano then return end
	local antigo = plr.Character
	if antigo == m then return end
	if antigo and participantes[antigo] then
		local ia = participantes[antigo]
		ia.bot = true
		ia.player = nil
		donoDeRede(antigo, nil)
		local h = antigo:FindFirstChildOfClass("Humanoid")
		if h then
			local pen = partida.cobranca and partida.cobranca.penalti
			if pen then
				h.WalkSpeed = ia.gk and 14 or 0
			elseif partida.estado == "jogando" and not (partida.cobranca and partida.cobranca.m == antigo) then
				h.WalkSpeed = 18
			end
			h.AutoRotate = true
			h:Move(Vector3.zero)
		end
	end
	info.bot = false
	info.player = plr
	plr.Character = m
	donoDeRede(m, plr)
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum and partida.cobranca and partida.cobranca.penalti then
		hum.WalkSpeed = (info.gk and partida.cobranca.m ~= m) and 14 or 0
	elseif hum and partida.estado == "jogando" and not (partida.cobranca and partida.cobranca.m == m) then
		hum.WalkSpeed = 20
	end
	if partida.cobranca and partida.cobranca.m == m then
		partida.cobranca.ate = os.clock() + 9
	end
	marcar(m)
	remote:FireClient(plr, "controle", info.gk, hum and hum.DisplayName or m.Name)
	if antigo and not participantes[antigo] then
		antigo:Destroy() -- o boneco do lobby (volta no fim do jogo)
	end
end

local function iniciarInter(plr, idx)
	local t = torneios[plr]
	local def = C.INTER_CHAVE[idx]
	local idA, idB = resolverId(t, def.a), resolverId(t, def.b)
	partida = {
		modo = "inter", humano = plr, idx = idx,
		a = idA, b = idB, contraBots = true,
		ladoHumano = (idA == t.meu) and 1 or 2,
		gols = { 0, 0 }, minuto = 0, acumulado = 0,
		estado = "saida", intervaloFeito = false,
	}
	participantes = {}
	local numero = 0
	for lado, idc in ipairs({ idA, idB }) do
		local time = C.PorId[idc]
		local elenco = C.Elencos[idc] or {}
		for slot = 0, C.MAX_LINHA do
			numero = numero + 1
			local rig = criarBot(time, lado, slot, slot == 0, numero)
			if rig then
				local nome = elenco[slot + 1] or ("Jogador " .. (slot + 1))
				rig.Name = nome
				local h = rig:FindFirstChildOfClass("Humanoid")
				if h then
					h.DisplayName = nome
					h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
					h.NameDisplayDistance = 60
				end
			end
		end
	end
	-- comeca controlando o centroavante
	local inicial
	for m, info in pairs(participantes) do
		if info.lado == partida.ladoHumano and info.slot == 7 then inicial = m end
	end
	remote:FireClient(plr, "entrouPartida", partida.ladoHumano, false)
	possuir(plr, inicial)
	mensagem(def.nome .. "\n" .. nomeTime(idA) .. "  x  " .. nomeTime(idB), 3.5)
	pontapeInicial(1)
	enviarEstadoTodos()
end

terminarInter = function()
	local plr = partida.humano
	local t = plr and torneios[plr]
	partida.estado = "fim"
	enviarPlacar()
	local ga, gb = partida.gols[1], partida.gols[2]
	local idx = partida.idx
	local texto = string.format("FIM DE JOGO\n%s %d x %d %s", nomeTime(partida.a), ga, gb, nomeTime(partida.b))
	if t then
		registrarJogo(t, idx, ga, gb)
		local j = t.jogos[C.INTER_CHAVE[idx].chave]
		if j.pa then
			texto = texto .. string.format("\nPÊNALTIS: %d x %d", j.pa, j.pb)
		end
		local ganhou = j.venc == t.meu
		if not ganhou then t.eliminado = true end
		texto = texto .. (ganhou and "\nCLASSIFICADO!" or "\nELIMINADO")
		if plr and pdata[plr] then
			local ganho = ganhou and C.MOEDAS_VITORIA or C.MOEDAS_DERROTA
			pdata[plr].moedas = pdata[plr].moedas + ganho
			salvarJogador(plr)
		end
	end
	mensagem(texto, 6)
	task.delay(6, function()
		if plr and plr.Parent then carregarPersonagem(plr) end
		for m in pairs(participantes) do
			if m.Parent then m:Destroy() end
		end
		for _, g in ipairs(marcadores) do g:Destroy() end
		marcadores = {}
		participantes = {}
		partida = nil
		colocarBola(Vector3.new(0, CHAO + 1.2, 0))
		enviarPlacar()
		if t and plr.Parent then
			avancarTorneio(t)
			if t.fim and t.campeao == t.meu and pdata[plr] then
				pdata[plr].moedas = pdata[plr].moedas + C.INTER_PREMIO_CAMPEAO
				salvarJogador(plr)
				mensagem("🏆 " .. string.upper(nomeTime(t.meu)) .. " É CAMPEÃO DO INTERCONTINENTAL DE CLUBES!", 6)
			end
			task.wait(1)
			enviarTorneio(plr)
		end
		enviarEstadoTodos()
	end)
end

-- troca pro companheiro mais perto da bola
local function trocarJogador(plr)
	if not partida or partida.modo ~= "inter" or partida.humano ~= plr then return end
	local atual = plr.Character
	local cb = partida.cobranca
	if cb and cb.penalti and cb.lado ~= partida.ladoHumano then
		-- penalti contra: TROCAR pega o goleiro
		for m, info in pairs(participantes) do
			if info.gk and info.lado == partida.ladoHumano and m ~= atual then
				possuir(plr, m)
				return
			end
		end
	end
	local bp = bola.Position
	local melhor, md = nil, math.huge
	for m, info in pairs(participantes) do
		if info.lado == partida.ladoHumano and not info.gk and m ~= atual and m.Parent and not emRagdoll(m) then
			local r = raiz(m)
			if r then
				local d = (r.Position - bp).Magnitude
				if d < md then melhor, md = m, d end
			end
		end
	end
	if melhor then possuir(plr, melhor) end
end

-- chamado no laco principal: quem do meu time pega a bola vira o meu jogador
local function controleAutomatico()
	if not partida or partida.modo ~= "inter" then return end
	local plr = partida.humano
	if not plr or not plr.Parent then return end
	if dono and dono ~= plr.Character then
		local info = participantes[dono]
		if info and info.lado == partida.ladoHumano and info.bot then
			possuir(plr, dono)
		end
	end
end

local function sairInterNoMeio(plr)
	if partida and partida.modo == "inter" and partida.humano == plr then
		for m in pairs(participantes) do
			if m.Parent then m:Destroy() end
		end
		participantes = {}
		partida = nil
		colocarBola(Vector3.new(0, CHAO + 1.2, 0))
		enviarPlacar()
	end
end

local function rosterInfo(c)
	local function pinfo(p)
		return { nome = p.DisplayName, userId = p.UserId }
	end
	local linha = {}
	for _, p in ipairs(c.linha) do table.insert(linha, pinfo(p)) end
	return { gk = c.gk and pinfo(c.gk) or nil, linha = linha }
end

local function estadoPara(plr)
	local d = pdata[plr]
	local times = {}
	for _, t in ipairs(C.Times) do
		local c = clubs[t.id]
		table.insert(times, { id = t.id, membros = c.membros, online = onlineDoClube(t.id) })
	end
	local clube = nil
	if d and d.club then
		local c = clubs[d.club]
		local membrosOnline = {}
		for p, pd in pairs(pdata) do
			if pd.club == d.club then table.insert(membrosOnline, p.DisplayName) end
		end
		clube = {
			id = d.club, membros = c.membros, online = onlineDoClube(d.club),
			v = c.v, e = c.e, d = c.d, cofre = c.cofre, titulos = c.titulos,
			elenco = rosterInfo(c), buscando = c.buscando, fila = #fila,
			emPartida = partida ~= nil and (partida.a == d.club or partida.b == d.club),
			partidaRolando = partida ~= nil,
			membrosOnline = membrosOnline,
		}
	end
	local ultimo = temporada.campeoes and temporada.campeoes[#temporada.campeoes]
	local info = {
		numero = temporada.numero,
		fimEm = math.max(0, (temporada.inicio or os.time()) + C.DURACAO_TEMPORADA - os.time()),
		ultimoCampeao = ultimo and ultimo.id or nil,
	}
	return {
		moedas = d and d.moedas or 0, club = d and d.club or nil, times = times, clube = clube,
		carregado = d ~= nil, liga = tabelaOrdenada(), temporada = info,
	}
end

local pendente = false
enviarEstadoTodos = function()
	if pendente then return end
	pendente = true
	task.delay(0.15, function()
		pendente = false
		for _, plr in ipairs(Players:GetPlayers()) do
			if pdata[plr] then
				remote:FireClient(plr, "estado", estadoPara(plr))
			end
		end
	end)
end

fecharTemporadaCallback = function(numero, campeaoId)
	local t = campeaoId and C.PorId[campeaoId]
	mensagem("FIM DA TEMPORADA " .. numero .. "!\n" .. (t and ("CAMPEÃO: " .. string.upper(t.nome)) or "SEM CAMPEÃO"), 6)
	enviarEstadoTodos()
end

local function tirarDaFila(id)
	for i = #fila, 1, -1 do
		if fila[i] == id then table.remove(fila, i) end
	end
	clubs[id].buscando = false
end

---------------------------------------------------------------------
-- jogadores
---------------------------------------------------------------------
carregarPersonagem = function(plr)
	local ok = pcall(function()
		plr:LoadCharacterWithHumanoidDescription(descricaoPadrao())
	end)
	if not ok then pcall(function() plr:LoadCharacter() end) end
end

local function aoPersonagem(plr, char)
	if char:GetAttribute("LWFBot") then return end -- modo Intercontinental: controlando um bot
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	hum.WalkSpeed = 20
	hum.UseJumpPower = true
	hum.JumpPower = 40
	local function reaplicar()
		local d = pdata[plr]
		if not d or not d.club or not char.Parent then return end
		local info = participantes[char]
		if info then
			aplicarUniforme(char, info.time, info.gk)
		else
			aplicarUniforme(char, C.PorId[d.club], false)
		end
	end
	task.wait(0.1)
	reaplicar()
	task.delay(1, reaplicar)
	estilizarBoneco(char)
	sincronizarVisual(char)
	prepararRagdoll(char)
	-- diagnostico no Output (View > Output): mostra se o braco ficou colado no tronco
	task.delay(3, function()
		local ut, la = char:FindFirstChild("UpperTorso"), char:FindFirstChild("LeftUpperArm")
		local ombro = la and la:FindFirstChild("LeftShoulder")
		if ut and la then
			local x = ut.CFrame:PointToObjectSpace(la.Position).X
			local motores = 0
			for _, d in ipairs(char:GetDescendants()) do
				if d:IsA("Motor6D") and d.Name ~= "Root" and d.Enabled then motores += 1 end
			end
			print(string.format("[LWF] %s: braco esq a %.2f do centro do tronco (certo ~0.64) | ombro rigido ligado: %s | juntas rigidas ligadas: %d",
				plr.Name, x, tostring(ombro and ombro.Enabled), motores))
		end
	end)
	hum.Died:Connect(function()
		task.delay(2, function()
			if plr.Parent then carregarPersonagem(plr) end
		end)
	end)
	-- se estava numa partida, volta pro lugar
	if partida then
		for m, info in pairs(participantes) do
			if info.player == plr and m ~= char then
				participantes[m] = nil
				participantes[char] = info
				aplicarUniforme(char, info.time, info.gk)
				task.wait(0.2)
				levarPara(char, posicaoBase(info.lado, info.slot, info.gk), 0)
				break
			end
		end
	end
end

Players.PlayerAdded:Connect(function(plr)
	plr.CharacterAdded:Connect(function(char) aoPersonagem(plr, char) end)
	local salvo = dsGet("p_" .. plr.UserId)
	local d = { club = nil, moedas = 0 }
	if type(salvo) == "table" then
		if salvo.club and C.PorId[salvo.club] and not C.PorId[salvo.club].soInter then d.club = salvo.club end
		d.moedas = tonumber(salvo.moedas) or 0
	end
	pdata[plr] = d
	carregarPersonagem(plr)
	enviarEstadoTodos()
end)

for _, plr in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		if not pdata[plr] then
			plr.CharacterAdded:Connect(function(char) aoPersonagem(plr, char) end)
			pdata[plr] = { club = nil, moedas = 0 }
			carregarPersonagem(plr)
			enviarEstadoTodos()
		end
	end)
end

Players.PlayerRemoving:Connect(function(plr)
	sairInterNoMeio(plr)
	torneios[plr] = nil
	local d = pdata[plr]
	if d and d.club then
		local c = clubs[d.club]
		tirarDoElenco(c, plr)
		if c.buscando and #c.linha < C.MIN_LINHA then tirarDaFila(d.club) end
	end
	salvarJogador(plr)
	pdata[plr] = nil
	for m, info in pairs(participantes) do
		if info.player == plr then participantes[m] = nil end
	end
	enviarEstadoTodos()
end)


---------------------------------------------------------------------
-- SALAS: cada partida extra vai para um servidor reservado (um "estadio"
-- so dela). Assim, com o campo daqui ocupado, outra turma joga ao mesmo
-- tempo. No Studio nao existe teleporte: la so tem o campo daqui.
---------------------------------------------------------------------
local ehSala = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
local podeTeleportar = not RunService:IsStudio()
local emTeleporte = {} -- [Player] = true enquanto vai para a sala

local function teleportarPara(lista, dados, aoFalhar)
	for _, p in ipairs(lista) do emTeleporte[p] = true end
	task.spawn(function()
		local ok, err = pcall(function()
			local codigo = TeleportService:ReserveServer(game.PlaceId)
			local opt = Instance.new("TeleportOptions")
			opt.ReservedServerAccessCode = codigo
			opt:SetTeleportData(dados)
			TeleportService:TeleportAsync(game.PlaceId, lista, opt)
		end)
		if not ok then
			warn("[LWF] teleporte falhou: " .. tostring(err))
			for _, p in ipairs(lista) do emTeleporte[p] = nil end
			if aoFalhar then aoFalhar() end
		end
	end)
end

local function voltarProLobby(lista, dadosDe)
	for _, p in ipairs(lista) do
		if p.Parent then
			local origem = p:GetAttribute("LWFOrigem")
			local dados = dadosDe and dadosDe(p) or {}
			dados.voltando = true
			task.spawn(function()
				local ok = false
				if type(origem) == "string" and origem ~= "" then
					ok = pcall(function()
						local opt = Instance.new("TeleportOptions")
						opt.ServerInstanceId = origem
						opt:SetTeleportData(dados)
						TeleportService:TeleportAsync(game.PlaceId, { p }, opt)
					end)
				end
				if not ok then
					pcall(function()
						local opt = Instance.new("TeleportOptions")
						opt:SetTeleportData(dados)
						TeleportService:TeleportAsync(game.PlaceId, { p }, opt)
					end)
				end
			end)
		end
	end
end

local function elencoIds(c)
	local e = { gk = c.gk and c.gk.UserId or nil, linha = {} }
	for _, p in ipairs(c.linha) do table.insert(e.linha, p.UserId) end
	return e
end

-- liga: manda os dois clubes para uma sala nova
local function mandarPartidaParaSala(idA, idB, contraBots)
	local lista, elencos = {}, {}
	for lado, idc in ipairs({ idA, idB }) do
		local c = clubs[idc]
		c.buscando = false
		if not (lado == 2 and contraBots) then
			elencos[idc] = elencoIds(c)
			if c.gk then table.insert(lista, c.gk) end
			for _, p in ipairs(c.linha) do table.insert(lista, p) end
		end
	end
	for _, p in ipairs(lista) do
		remote:FireClient(p, "msg", "CAMPO OCUPADO AQUI\nIndo para outro estádio...", 4)
	end
	teleportarPara(lista, { modo = "liga", a = idA, b = idB, contraBots = contraBots, elencos = elencos, origem = game.JobId },
		function()
			for _, p in ipairs(lista) do
				if p.Parent then remote:FireClient(p, "msg", "Não deu para abrir outro estádio.\nTente de novo daqui a pouco.", 4) end
			end
			enviarEstadoTodos()
		end)
	enviarEstadoTodos()
end

-- intercontinental: manda so a pessoa (o resto e bot)
local function mandarInterParaSala(plr, t)
	remote:FireClient(plr, "msg", "CAMPO OCUPADO AQUI\nIndo para outro estádio...", 4)
	teleportarPara({ plr }, { modo = "inter", idx = t.prox, torneio = t, origem = game.JobId }, function()
		if plr.Parent then remote:FireClient(plr, "msg", "Não deu para abrir outro estádio.\nTente de novo daqui a pouco.", 4) end
	end)
end

-- chegada: na sala, junta todo mundo e comeca; no lobby, recupera o torneio
local chegadas = {} -- [userId] = dados
local salaComecou = false

local function personagemPronto(plr)
	local t0 = os.clock()
	while plr.Parent and (not pdata[plr] or not plr.Character or not plr.Character:FindFirstChild("HumanoidRootPart")) do
		if os.clock() - t0 > 20 then return false end
		task.wait(0.2)
	end
	return plr.Parent ~= nil
end

local function comecarSala(dados)
	if salaComecou then return end
	salaComecou = true
	-- espera quem ainda esta vindo (no maximo 20 s)
	local esperados = {}
	if dados.modo == "liga" then
		for _, e in pairs(dados.elencos or {}) do
			if e.gk then table.insert(esperados, e.gk) end
			for _, u in ipairs(e.linha or {}) do table.insert(esperados, u) end
		end
	end
	local t0 = os.clock()
	while os.clock() - t0 < 20 do
		local falta = false
		for _, u in ipairs(esperados) do
			if not Players:GetPlayerByUserId(u) then falta = true end
		end
		if not falta then break end
		task.wait(0.5)
	end
	for _, p in ipairs(Players:GetPlayers()) do personagemPronto(p) end
	task.wait(1)
	local gente = Players:GetPlayers()
	if dados.modo == "liga" then
		for idc, e in pairs(dados.elencos or {}) do
			local c = clubs[idc]
			if c then
				c.gk = e.gk and Players:GetPlayerByUserId(e.gk) or nil
				c.linha = {}
				for _, u in ipairs(e.linha or {}) do
					local p = Players:GetPlayerByUserId(u)
					if p then table.insert(c.linha, p) end
				end
			end
		end
		iniciarPartida(dados.a, dados.b, dados.contraBots == true)
	elseif dados.modo == "inter" then
		local plr = gente[1]
		if not plr then return end
		torneios[plr] = dados.torneio
		iniciarInter(plr, dados.idx)
	end
	-- acabou o jogo: todo mundo volta pro lobby de onde veio
	task.wait(3)
	while partida do task.wait(1) end
	task.wait(3)
	voltarProLobby(Players:GetPlayers(), function(p)
		return { torneio = torneios[p] }
	end)
end

Players.PlayerAdded:Connect(function(plr)
	local ok, jd = pcall(function() return plr:GetJoinData() end)
	local dados = ok and jd and jd.TeleportData
	if type(dados) ~= "table" then return end
	if type(dados.origem) == "string" then plr:SetAttribute("LWFOrigem", dados.origem) end
	if ehSala and (dados.modo == "liga" or dados.modo == "inter") then
		task.spawn(comecarSala, dados)
	elseif dados.voltando and type(dados.torneio) == "table" then
		task.spawn(function()
			personagemPronto(plr)
			torneios[plr] = dados.torneio
			enviarTorneio(plr)
		end)
	end
end)

---------------------------------------------------------------------
-- acoes vindas do cliente
---------------------------------------------------------------------
local acoes = {}

function acoes.escolherTime(plr, id)
	local d = pdata[plr]
	if not d or type(id) ~= "string" or not C.PorId[id] or C.PorId[id].soInter then return end
	if d.club == id then return end
	if partida and participantes[plr.Character] then return end
	if d.club then
		local antigo = clubs[d.club]
		tirarDoElenco(antigo, plr)
		if antigo.buscando and #antigo.linha < C.MIN_LINHA then tirarDaFila(d.club) end
		antigo.membros = math.max(0, antigo.membros - 1)
		salvarClube(d.club, "membros", -1)
	end
	d.club = id
	clubs[id].membros = clubs[id].membros + 1
	salvarClube(id, "membros", 1)
	salvarJogador(plr)
	if plr.Character then aplicarUniforme(plr.Character, C.PorId[id], false) end
	enviarEstadoTodos()
end

function acoes.sairClube(plr)
	local d = pdata[plr]
	if not d or not d.club then return end
	if partida and participantes[plr.Character] then return end
	local c = clubs[d.club]
	tirarDoElenco(c, plr)
	if c.buscando and #c.linha < C.MIN_LINHA then tirarDaFila(d.club) end
	c.membros = math.max(0, c.membros - 1)
	salvarClube(d.club, "membros", -1)
	d.club = nil
	salvarJogador(plr)
	enviarEstadoTodos()
end

function acoes.entrarElenco(plr, papel)
	local d = pdata[plr]
	if not d or not d.club then return end
	local c = clubs[d.club]
	if partida and (partida.a == d.club or partida.b == d.club) then return end
	if c.buscando then tirarDaFila(d.club) end
	tirarDoElenco(c, plr)
	if papel == "gk" then
		if c.gk == nil then c.gk = plr end
	else
		if #c.linha < C.MAX_LINHA then table.insert(c.linha, plr) end
	end
	enviarEstadoTodos()
end

function acoes.sairElenco(plr)
	local d = pdata[plr]
	if not d or not d.club then return end
	local c = clubs[d.club]
	if partida and (partida.a == d.club or partida.b == d.club) then return end
	tirarDoElenco(c, plr)
	if c.buscando and #c.linha < C.MIN_LINHA then tirarDaFila(d.club) end
	enviarEstadoTodos()
end

function acoes.buscar(plr)
	local d = pdata[plr]
	if not d or not d.club then return end
	local c = clubs[d.club]
	if not noElenco(c, plr) then return end
	if #c.linha < C.MIN_LINHA or c.buscando then return end
	if partida and (partida.a == d.club or partida.b == d.club) then return end
	c.buscando = true
	c.buscaDesde = os.clock()
	table.insert(fila, d.club)
	enviarEstadoTodos()
end

function acoes.cancelar(plr)
	local d = pdata[plr]
	if not d or not d.club then return end
	tirarDaFila(d.club)
	enviarEstadoTodos()
end

function acoes.trocar(plr)
	trocarJogador(plr)
end

function acoes.interEscolher(plr, id)
	if type(id) ~= "string" or not C.Elencos[id] then return end
	if partida and partida.modo == "inter" and partida.humano == plr then return end
	local t = { meu = id, jogos = {} }
	torneios[plr] = t
	avancarTorneio(t)
	enviarTorneio(plr)
end

function acoes.interVer(plr)
	enviarTorneio(plr)
end

function acoes.interSair(plr)
	if partida and partida.modo == "inter" and partida.humano == plr then return end
	torneios[plr] = nil
	enviarTorneio(plr)
end

function acoes.interJogar(plr)
	local t = torneios[plr]
	if not t or not t.prox or t.fim then return end
	if emTeleporte[plr] then return end
	local d = pdata[plr]
	if d and d.club then
		local c = clubs[d.club]
		if c and c.buscando then
			tirarDaFila(d.club)
		end
	end
	if partida then
		if podeTeleportar and not ehSala then
			mandarInterParaSala(plr, t)
		else
			remote:FireClient(plr, "msg", "O CAMPO ESTÁ OCUPADO\nEspere a partida que está rolando acabar", 3)
		end
		return
	end
	iniciarInter(plr, t.prox)
end

local function meuModelo(plr)
	local m = plr.Character
	if m and participantes[m] and partida and partida.estado == "jogando" then return m end
	return nil
end

function acoes.chutar(plr, power, dir)
	local m = meuModelo(plr)
	if not m or type(power) ~= "number" or typeof(dir) ~= "Vector3" then return end
	if power ~= power or dir.X ~= dir.X then return end
	if chutar(m, power, dir) then partida.ultimoToque = m end
end

function acoes.chapeu(plr)
	local m = meuModelo(plr)
	if m and chapeu(m) then partida.ultimoToque = m end
end

function acoes.roubar(plr)
	local m = meuModelo(plr)
	if m then roubar(m, 0.65) end
end

function acoes.carrinho(plr)
	local m = meuModelo(plr)
	if m then carrinho(m) end
end

function acoes.drible(plr)
	local m = meuModelo(plr)
	if m and dono == m then protecaoDrible[m] = os.clock() + 0.45 end
end

function acoes.ponte(plr, tipo, dir)
	local m = meuModelo(plr)
	if not m or (tipo ~= "alta" and tipo ~= "baixa") then return end
	if typeof(dir) ~= "Vector3" or dir.X ~= dir.X or dir.Z ~= dir.Z then dir = Vector3.zero end
	ponte(m, tipo, dir)
end

function acoes.pedir(plr)
	local m = meuModelo(plr)
	if m then pedirBola(m) end
end

remote.OnServerEvent:Connect(function(plr, acao, ...)
	local f = type(acao) == "string" and acoes[acao]
	if f then
		local ok, err = pcall(f, plr, ...)
		if not ok then warn("[LWF] erro na acao " .. tostring(acao) .. ": " .. tostring(err)) end
	end
end)

---------------------------------------------------------------------
-- laco principal
---------------------------------------------------------------------
local tIA = 0
local tEstado = 0
local tFila = 0

task.spawn(function()
	while true do
		local t = os.clock()
		for m in pairs(ragdollInfo) do
			if m.Parent and m:GetAttribute("LWFBot") then
				atualizarMusculos(m, t)
			end
		end
		task.wait(1 / 15)
	end
end)

RunService.Heartbeat:Connect(function(dt)
	local agora = os.clock()

	if donoValor.Value ~= dono then donoValor.Value = dono end
	local cbAtual = partida and partida.cobranca
	local lateralNaMao = cbAtual and cbAtual.tipo == "LATERAL" and cbAtual.m == dono and dono ~= nil
	local querPose, querTabela = nil, nil
	if dono and not emRagdoll(dono) then
		if lateralNaMao then
			querPose, querTabela = dono, POSE_LATERAL
		elseif participantes[dono] and participantes[dono].gk then
			querPose, querTabela = dono, POSE_GOLEIRO
		end
	end
	if querPose ~= poseSegurando or querTabela ~= poseTabela then
		if poseSegurando and poseSegurando.Parent then aplicarPose(poseSegurando, false, poseTabela) end
		if querPose then aplicarPose(querPose, true, querTabela) end
		poseSegurando, poseTabela = querPose, querTabela
	end
	local segura = lateralNaMao and "lateral" or nil
	if bola:GetAttribute("Segura") ~= segura then bola:SetAttribute("Segura", segura) end

	-- bola parada: adversarios ficam longe (lateral 8, escanteio/falta/tiro de meta 11)
	if cbAtual and not cbAtual.penalti and dono == cbAtual.m then
		local R = cbAtual.tipo == "LATERAL" and 8 or 11
		for m, oi in pairs(participantes) do
			if oi.lado ~= cbAtual.lado and m.Parent and not emRagdoll(m) then
				local r = raiz(m)
				if r then
					local d = flat(r.Position - bola.Position)
					if d.Magnitude < R - 0.5 then
						local dir = d.Magnitude > 0.1 and d.Unit or flat(Vector3.new(-bola.Position.X, 0, -bola.Position.Z)).Unit
						local novo = Vector3.new(bola.Position.X, r.Position.Y, bola.Position.Z) + dir * R
						novo = Vector3.new(math.clamp(novo.X, -HALF_L + 2, HALF_L - 2), novo.Y, math.clamp(novo.Z, -HALF_W + 2, HALF_W - 2))
						m:PivotTo(CFrame.new(novo) * r.CFrame.Rotation)
					end
				end
			end
		end
	end

	-- bola grudada no pe de quem esta com ela
	if dono then
		local r = raiz(dono)
		local info = participantes[dono]
		if not r or not dono.Parent or not info or emRagdoll(dono) then
			soltarBola(r and r.AssemblyLinearVelocity or Vector3.zero)
		else
			local f = flat(r.CFrame.LookVector)
			local S = dono:GetScale()
			local pos
			if lateralNaMao then
				-- acima da cabeca, entre as maos
				pos = r.Position + f * 0.35 * S + Vector3.new(0, 2.6 * S, 0)
			elseif info.gk then
				-- nas maos, na frente do peito
				pos = r.Position + f * 1.5 * S + Vector3.new(0, 0.35 * S, 0)
			else
				pos = r.Position + f * 2.3 * S + Vector3.new(0, -1.9 * S, 0)
				-- quem e controlado por jogador chega aqui com atraso: adianta pela velocidade
				pos = pos + flat(r.AssemblyLinearVelocity) * 0.08
			end
			if pos.Y < CHAO + 1.1 then pos = Vector3.new(pos.X, CHAO + 1.1, pos.Z) end
			bola.Anchored = true
			bola.CanCollide = false
			bola.CFrame = CFrame.new(pos) * bola.CFrame.Rotation * CFrame.Angles(-r.AssemblyLinearVelocity.Magnitude * dt * 0.4, 0, 0)
			if partida then partida.ultimoToque = dono end
		end
	elseif not bola.Anchored and bola.Position.Y < CHAO + 1.4 then
		-- rolando no chao: atrito da grama
		local v = bola.AssemblyLinearVelocity
		local k = math.max(0, 1 - 0.55 * dt)
		bola.AssemblyLinearVelocity = Vector3.new(v.X * k, v.Y, v.Z * k)
	end
	if not dono and partida and partida.estado == "jogando" then
		-- alguem pega a bola solta
		local bp = bola.Position
		local vel = bola.AssemblyLinearVelocity.Magnitude
		local melhor, md = nil, math.huge
		for m, info in pairs(participantes) do
			if m.Parent and not emRagdoll(m) and (ultimoChute[m] or 0) < agora - 0.35 then
				local r = raiz(m)
				if r then
					local dh = Vector3.new(bp.X - r.Position.X, 0, bp.Z - r.Position.Z).Magnitude
					local alturaBola = bp.Y - CHAO
					local raio, alturaMax, velMax = 3.6, 4, 75
					if info.bot then raio, velMax = 2.9, 52 end
					local naArea = info.gk and math.abs(bp.Z) < 40 and math.abs(bp.X - golX(info.lado)) < 36
					if naArea then raio, alturaMax, velMax = 3.8, 6.5, 95 end
					local mg = naArea and mergulhando[m]
					if mg then
						-- maos esticadas: alcance vai pro lado do mergulho
						local maos = r.Position + mg.dir * 3 + Vector3.new(0, mg.tipo == "alta" and 2.5 or -1.6, 0)
						local dm = (bp - maos).Magnitude
						if dm < (mg.tipo == "alta" and 4.6 or 4.2) and dm < md then melhor, md = m, dm end
					elseif dh < raio and alturaBola < alturaMax and vel < velMax and dh < md then
						melhor, md = m, dh
					end
				end
			end
		end
		if melhor then
			local im = participantes[melhor]
			if im and im.gk and vel > 80 and math.random() < 0.55 then
				-- chute muito forte: o goleiro so espalma (rebote)
				local v = bola.AssemblyLinearVelocity
				local sai = Vector3.new(-v.X * 0.25, 14, (math.random() - 0.5) * 50)
				novoChute(melhor, sai)
				partida.ultimoToque = melhor
			else
				dono = melhor
				donoDesde = agora
				partida.ultimoToque = melhor
			end
		end

	end
	if partida and partida.estado == "jogando" then
		-- carrinhos acertando
		for m, s in pairs(deslizando) do
			if s.ate < agora or not m.Parent then
				deslizando[m] = nil
			else
				local r = raiz(m)
				local info = participantes[m]
				if r and info then
					for o, oi in pairs(participantes) do
						if oi.lado ~= info.lado and not s.acertados[o] and o.Parent then
							local ro = raiz(o)
							local cobrador = partida.cobranca and partida.cobranca.m == o
							if ro and not cobrador and (ro.Position - r.Position).Magnitude < 5 then
								s.acertados[o] = true
								local porTras = flat(r.CFrame.LookVector):Dot(flat(ro.CFrame.LookVector)) > 0.55
								-- pegou a bola antes? o pe da frente chega na bola primeiro
								local pe = r.Position + flat(r.CFrame.LookVector) * 3
								local naBola = s.tocouBola or (dono == o and flat(bola.Position - pe).Magnitude < 2.8)
								if naBola then s.tocouBola = true end
								-- falta: acertou o jogador antes da bola, ou chegou por tras
								if not faltaPendente and (not naBola or porTras) then
									faltaPendente = { autor = m, vitima = o, pos = ro.Position }
								end
								if dono == o then
									novoChute(o, flat(r.CFrame.LookVector) * 32 + Vector3.new(0, 6, 0))
									partida.ultimoToque = m
								end
								derrubar(o, 1.6)
							end
						end
					end
					-- carrinho na bola solta tambem tira ela
					if not dono and not s.tocouBola and (bola.Position - r.Position).Magnitude < 4.5 then
						s.tocouBola = true
						novoChute(m, flat(r.CFrame.LookVector) * 40 + Vector3.new(0, 5, 0))
						partida.ultimoToque = m
					end
				end
			end
		end

		-- trombadas e boladas: quem leva cai molenga (estilo Futebol Fisica)
		local lista = {}
		for m in pairs(participantes) do
			local r = raiz(m)
			local cobrador = partida.cobranca and partida.cobranca.m == m
			if r and m.Parent and not cobrador and not emRagdoll(m) and (quedaAte[m] or 0) < agora then
				table.insert(lista, { m = m, r = r, v = r.AssemblyLinearVelocity })
			end
		end
		for i = 1, #lista do
			local A = lista[i]
			for j = i + 1, #lista do
				local B = lista[j]
				local d = B.r.Position - A.r.Position
				local dist = flat(d).Magnitude
				if dist < 3.4 and dist > 0.01 then
					local dir = flat(d).Unit
					local va = flat(A.v):Dot(dir)   -- A indo em direcao a B
					local vb = -flat(B.v):Dot(dir)  -- B indo em direcao a A
					if va + vb > 27 then
						local quem = {}
						if va + vb > 38 then
							quem = { { B, dir * va }, { A, -dir * vb } }
						elseif va >= vb then
							quem = { { B, dir * va } }
						else
							quem = { { A, -dir * vb } }
						end
						for _, q in ipairs(quem) do
							local alvo, empurrao = q[1], q[2]
							local autor = (alvo == B) and A or B
							local ia, iv = participantes[autor.m], participantes[alvo.m]
							if ia and iv and ia.lado ~= iv.lado and dono == alvo.m and not faltaPendente
								and flat(autor.v).Magnitude > 1
								and flat(autor.v).Unit:Dot(flat(alvo.r.CFrame.LookVector)) > 0.55 then
								faltaPendente = { autor = autor.m, vitima = alvo.m, pos = alvo.r.Position }
							end
							quedaAte[alvo.m] = agora + 3
							derrubar(alvo.m, 1.2)
							alvo.r.AssemblyLinearVelocity = empurrao * 0.9 + Vector3.new(0, 14, 0)
						end
					end
				end
			end
		end
		if not dono and not bola.Anchored then
			local vb = bola.AssemblyLinearVelocity
			if vb.Magnitude > 75 then
				for _, A in ipairs(lista) do
					if agora - (ultimoChute[A.m] or 0) > 0.6 and (bola.Position - A.r.Position).Magnitude < 3.2 then
						local info = participantes[A.m]
						if info and not info.gk then
							quedaAte[A.m] = agora + 3
							derrubar(A.m, 1.0)
							A.r.AssemblyLinearVelocity = vb.Unit * 30 + Vector3.new(0, 12, 0)
						end
					end
				end
			end
		end

		if faltaPendente then
			local f = faltaPendente
			faltaPendente = nil
			marcarFalta(f.autor, f.vitima, f.pos)
		end

		local bp = bola.Position
		-- gol?
		if math.abs(bp.X) > HALF_L + 1.2 and math.abs(bp.Z) < C.GOAL_W / 2 and bp.Y < CHAO + C.GOAL_H then
			if dono then soltarBola(Vector3.zero) end
			gol(bp.X > 0 and 1 or 2)
		end
		-- lateral / linha de fundo (gol tem prioridade acima)
		if partida.estado == "jogando" and not partida.cobranca then
			local foraLado = math.abs(bp.Z) > HALF_W + 0.6
			local naBoca = math.abs(bp.Z) < C.GOAL_W / 2 and bp.Y < CHAO + C.GOAL_H
			local foraFundo = math.abs(bp.X) > HALF_L + 0.6 and not naBoca
			if foraLado or foraFundo then
				bolaFora(bp, foraFundo and not foraLado or (foraFundo and math.abs(bp.X) - HALF_L > math.abs(bp.Z) - HALF_W))
			end
		end
		-- bola fora do estadio: volta pro meio
		if bp.Y < -20 or math.abs(bp.X) > HALF_L + 30 or math.abs(bp.Z) > HALF_W + 30 or bp.Y > 400 then
			colocarBola(Vector3.new(0, CHAO + 8, 0))
			soltarBola(Vector3.zero)
		end
	end
	if partida then atualizarCobranca(agora) end
	controleAutomatico()
	verificarPosse()

	-- relogio
	if partida and partida.estado == "jogando" then
		partida.acumulado = partida.acumulado + dt
		if partida.acumulado >= C.SEG_POR_MINUTO then
			partida.acumulado = partida.acumulado - C.SEG_POR_MINUTO
			partida.minuto = partida.minuto + 1
			if partida.minuto == 45 and not partida.intervaloFeito then
				partida.intervaloFeito = true
				partida.estado = "intervalo"
				mensagem("INTERVALO", C.INTERVALO_SEG)
				task.delay(C.INTERVALO_SEG, function()
					if partida and partida.estado == "intervalo" then pontapeInicial(2) end
				end)
			elseif partida.minuto >= 90 then
				terminarPartida()
			end
			enviarPlacar()
		end
	end

	-- IA
	tIA = tIA + dt
	if tIA >= 0.15 and partida and (partida.estado == "jogando") then
		for m, info in pairs(participantes) do
			if info.bot and m.Parent then
				local ok, err = pcall(iaBot, m, info, tIA)
				if not ok then warn("[LWF] IA: " .. tostring(err)) end
			end
		end
		tIA = 0
	end

	-- fila de partidas
	tFila = tFila + dt
	if tFila >= 1 then
		tFila = 0
		local podeComecar = not partida or (podeTeleportar and not ehSala)
		if podeComecar then
			local comecar = partida and mandarPartidaParaSala or iniciarPartida
			-- confere se os clubes da fila ainda tem gente suficiente
			for i = #fila, 1, -1 do
				local c = clubs[fila[i]]
				if #c.linha < C.MIN_LINHA then
					c.buscando = false
					table.remove(fila, i)
				end
			end
			if #fila >= 2 then
				local a, b = table.remove(fila, 1), table.remove(fila, 1)
				comecar(a, b, false)
			elseif #fila == 1 and agora - clubs[fila[1]].buscaDesde >= C.ESPERA_BOT_SEG then
				local a = table.remove(fila, 1)
				local opcoes = {}
				for _, t in ipairs(C.Times) do
					if t.id ~= a then table.insert(opcoes, t.id) end
				end
				comecar(a, opcoes[math.random(1, #opcoes)], true)
			end
		end
	end

	tEstado = tEstado + dt
	if tEstado >= 3 then
		tEstado = 0
		enviarEstadoTodos()
	end
end)

-- telao: texto inicial
task.defer(function()
	for _, nome in ipairs({ "TelaoNorte", "TelaoSul" }) do
		local tel = workspace:FindFirstChild(nome, true)
		if tel and tel:IsA("BasePart") then
			local gui = Instance.new("SurfaceGui")
			gui.Name = "PlacarGui"
			gui.Face = Enum.NormalId.Front
			gui.CanvasSize = Vector2.new(800, 280)
			local txt = Instance.new("TextLabel")
			txt.Name = "Texto"
			txt.Size = UDim2.fromScale(1, 1)
			txt.BackgroundColor3 = Color3.fromRGB(16, 24, 38)
			txt.TextColor3 = Color3.fromRGB(255, 255, 255)
			txt.Font = Enum.Font.GothamBlack
			txt.TextScaled = true
			txt.Text = C.NOME_JOGO
			txt.Parent = gui
			gui.Parent = tel
		end
	end
	local placa = workspace:FindFirstChild("PlacaLobby", true)
	if placa and placa:IsA("BasePart") then
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.CanvasSize = Vector2.new(1000, 250)
		local txt = Instance.new("TextLabel")
		txt.Size = UDim2.fromScale(1, 1)
		txt.BackgroundColor3 = Color3.fromRGB(16, 24, 38)
		txt.TextColor3 = Color3.fromRGB(242, 183, 5)
		txt.Font = Enum.Font.GothamBlack
		txt.TextScaled = true
		txt.Text = "LEAGUE WORLD FOOTBALL"
		txt.Parent = gui
		gui.Parent = placa
	end
	colocarBola(Vector3.new(0, CHAO + 1.2, 0))
end)

game:BindToClose(function()
	for _, plr in ipairs(Players:GetPlayers()) do salvarJogador(plr) end
	task.wait(2)
end)
