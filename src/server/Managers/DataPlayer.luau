local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataService = require(ReplicatedStorage.Packages.DataService).server
local DataTemplate = require(ReplicatedStorage.Shared.GameConfig.DataTemplate)

DataService:init({
	template = DataTemplate,
	profileStoreIndex = "Public",
	useMock = true,
})

DataService:onPlayerInit(function(player, data)
	warn("✅ O SISTEMA ESTÁ VIVO!")
	print("o jogador: " .. player.Name .. "Possui " .. data.Coins)
end)
return DataService
