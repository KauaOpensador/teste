local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

-- Bibliotecas e Configurações
local DataService = require(ReplicatedStorage.Packages.DataService).server
local Networker = require(ReplicatedStorage.Packages.Networker)
local toolSettings = require(ReplicatedStorage.Shared.GameConfig.toolsConfig.toolSettings)
local toolsPatterns = require(ReplicatedStorage.Shared.GameConfig.toolsConfig.toolsPatterns)

local fieldsFolder = workspace:WaitForChild("Fields")

local CollectService = {}

-- Tabelas de Estado
local partsToRegenerate = {}
local lastCollect = {}

------------------------------------------------------------------------------------
--== FUNÇÕES AUXILIARES ==--
------------------------------------------------------------------------------------

local function getToolSpeed(toolName)
	local config = toolSettings[toolName]
	return config and config.CollectSpeed or 1
end

local function getFieldNear(character)
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not rootPart then
		return nil
	end

	for _, field in pairs(fieldsFolder:GetDescendants()) do
		if field:IsA("BasePart") then
			local distance = (rootPart.Position - field.Position).Magnitude
			if distance <= 7 then
				return field
			end
		end
	end
	return nil
end

------------------------------------------------------------------------------------
--== LOOP DE REGENERAÇÃO ==--
------------------------------------------------------------------------------------
task.spawn(function()
	print("[Regeneração] Loop iniciado!")
	while true do
		task.wait(1)
		local now = os.clock()

		for i = #partsToRegenerate, 1, -1 do
			local data = partsToRegenerate[i]

			if now - data.lastRegen >= 5 then
				local sizeY = data.part.Size.Y + 0.25
				print(
					"[Regeneração] "
						.. data.part.Name
						.. " → SizeY: "
						.. string.format("%.2f", data.part.Size.Y)
						.. " → "
						.. string.format("%.2f", sizeY)
				)

				if sizeY >= 2.5 then
					sizeY = 2.5
					table.remove(partsToRegenerate, i)
					print(
						"[Regeneração] "
							.. data.part.Name
							.. " regenerou completamente! Removida da tabela. Parts restantes: "
							.. #partsToRegenerate
					)
				else
					data.lastRegen = now
					print("[Regeneração] Parts aguardando regeneração: " .. #partsToRegenerate)
				end

				data.part.Size = Vector3.new(data.part.Size.X, sizeY, data.part.Size.Z)
				data.part.Position = Vector3.new(data.part.Position.X, sizeY / 2, data.part.Position.Z)
			end
		end
	end
end)

------------------------------------------------------------------------------------
--== FUNÇÃO PRINCIPAL (EXPOSTA AO CLIENTE) ==--
------------------------------------------------------------------------------------
function CollectService:requestCollect(player, toolName)
	print("[CollectService] requestCollect chamado por: " .. player.Name .. " | Tool: " .. tostring(toolName))

	-- 1. Validações Básicas
	if not player or not player.Character or not toolName then
		warn("[CollectService] Validação falhou! player=" .. tostring(player) .. " toolName=" .. tostring(toolName))
		return
	end

	-- 2. Trava de Segurança (Cooldown no Servidor)
	local now = os.clock()
	local lastTime = lastCollect[player.UserId] or 0
	local toolSpeed = getToolSpeed(toolName)
	local timeSinceLast = now - lastTime

	if timeSinceLast < (toolSpeed * 0.9) then
		print(
			"[CollectService] Cooldown ativo para "
				.. player.Name
				.. " | Faltam: "
				.. string.format("%.2f", (toolSpeed * 0.9) - timeSinceLast)
				.. "s"
		)
		return
	end
	lastCollect[player.UserId] = now
	print("[CollectService] Cooldown OK | ToolSpeed: " .. toolSpeed .. "s")

	-- 3. Verificação de Posição
	local field = getFieldNear(player.Character)
	if not field then
		warn("[CollectService] " .. player.Name .. " não está perto de nenhuma Field!")
		return
	end
	print("[CollectService] Field encontrada: " .. field.Name .. " | Parent: " .. field.Parent.Name)

	-- 4. Busca Configurações da Tool
	local config = toolSettings[toolName]
	local pattern = config and toolsPatterns[config.CollectPattern]
	if not config or not pattern then
		warn("[CollectService] Config ou Pattern não encontrado para: " .. tostring(toolName))
		return
	end
	print(
		"[CollectService] Config OK | CollectPower: "
			.. config.CollectPower
			.. " | CollectAmount: "
			.. config.CollectAmount
			.. " | Pattern: "
			.. config.CollectPattern
	)

	----------------------------------------------
	--== LÓGICA DE COLETA (RAYCAST) ==--
	----------------------------------------------
	local rootPart = player.Character.HumanoidRootPart
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { fieldsFolder }

	local origin = rootPart.Position
	local direction = Vector3.new(0, -10, 0)
	local totalCollected = 0

	local result = workspace:Raycast(origin, direction, params)

	if result then
		print(
			"[Raycast] Part central acertada: "
				.. result.Instance.Name
				.. " | Posição: "
				.. tostring(result.Instance.Position)
		)
		local centerPos = result.Instance.Position
		local _, yRotation, _ = rootPart.CFrame:ToEulerAnglesYXZ()
		local rotation = CFrame.Angles(0, yRotation, 0)

		local partsHit = 0
		local partsSkipped = 0

		for _, offset in pairs(pattern) do
			local rotatedOffset = rotation:VectorToWorldSpace(offset)
			local targetPos = centerPos + rotatedOffset

			local offsetOrigin = Vector3.new(targetPos.X, origin.Y, targetPos.Z)
			local offsetResult = workspace:Raycast(offsetOrigin, direction, params)

			if offsetResult then
				local partToCollect = offsetResult.Instance

				if partToCollect.Size.Y <= 0.2 then
					partsSkipped += 1
					print("[Raycast] " .. partToCollect.Name .. " ignorada! SizeY mínimo atingido (0.2)")
					continue
				end

				local newSizeY = partToCollect.Size.Y - config.CollectPower
				if newSizeY <= 0.1 then
					newSizeY = 0.1
				end

				partToCollect.Size = Vector3.new(partToCollect.Size.X, newSizeY, partToCollect.Size.Z)
				partToCollect.Position = Vector3.new(partToCollect.Position.X, newSizeY / 2, partToCollect.Position.Z)

				partsHit += 1
				print(
					"[Raycast] Coletando: "
						.. partToCollect.Name
						.. " | Novo SizeY: "
						.. string.format("%.2f", newSizeY)
				)

				-- Gerenciamento de Regeneração
				local existingData = nil
				for _, data in pairs(partsToRegenerate) do
					if data.part == partToCollect then
						existingData = data
						break
					end
				end

				if existingData then
					existingData.lastRegen = now
					print("[Regeneração] Timer resetado para: " .. partToCollect.Name)
				else
					table.insert(partsToRegenerate, {
						part = partToCollect,
						lastRegen = now,
					})
					print(
						"[Regeneração] "
							.. partToCollect.Name
							.. " adicionada à fila. Total na fila: "
							.. #partsToRegenerate
					)
				end

				totalCollected += config.CollectAmount
			else
				print("[Raycast] Nenhuma part encontrada no offset: " .. tostring(offset))
			end
		end

		print("[CollectService] Parts coletadas: " .. partsHit .. " | Parts ignoradas: " .. partsSkipped)
	else
		warn("[Raycast] Raycast central não acertou nenhuma Field! Jogador no ar ou fora da field?")
	end

	-- 5. Salvamento de Dados e Feedback UI
	if totalCollected > 0 then
		print("[CollectService] Total coletado: " .. totalCollected .. " plants")
		local updatedPlants = DataService:update(player, { "Plants" }, function(current)
			return (current or 0) + totalCollected
		end)
		print("[CollectService] " .. player.Name .. " agora possui: " .. tostring(updatedPlants) .. " plants")
		self.hudNetworker:fire(player, "updatePlants", updatedPlants)
	else
		print("[CollectService] Nada coletado nessa chamada.")
	end
end

------------------------------------------------------------------------------------
--== INIT ==--
------------------------------------------------------------------------------------
function CollectService:init()
	print("[CollectService] Inicializando...")
	self.networker = Networker.server.new("CollectService", self, {
		self.requestCollect,
	})
	self.hudNetworker = Networker.server.new("HudService", self, {})
	print("[CollectService] Networkers registrados!")

	Players.PlayerRemoving:Connect(function(player)
		lastCollect[player.UserId] = nil
		print("[CollectService] Dados de cooldown limpos para: " .. player.Name)
	end)
end

return CollectService
