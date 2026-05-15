-- src/client/Services/HudController.luau
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local HudGui = player.PlayerGui:WaitForChild("Hud"):WaitForChild("HudGui")
local PlantsLabel = HudGui:WaitForChild("PlantsLabel")

local Networker = require(game.ReplicatedStorage.Packages.Networker)

local HudController = {}

-- A função que o servidor vai chamar
function HudController:updatePlants(newValue)
	print("Plants atualizado: " .. tostring(newValue))
	-- Atualize sua UI aqui:
	PlantsLabel.Text = tostring(newValue)
end

-- Você precisa de uma função de inicialização para registrar o networker
function HudController:init()
	-- Registra o client na tag "CollectService", passando o contexto (self) e as funções permitidas
	self.networker = Networker.client.new("HudService", self)
end

return HudController
