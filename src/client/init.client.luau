local Services = game.StarterPlayer.StarterPlayerScripts.Client.Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataService = require(ReplicatedStorage.Packages.DataService).client

DataService:init()

local HudController = require(script.Services.HudController)
local CollectClient = require(Services.CollectClient)

CollectClient.CollectSystem()
warn("Começou CollectClient")

require(Services.HudController)

HudController:init()