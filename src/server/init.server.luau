local CollectService = require(script.Managers.CollectService)
local Managers = script:WaitForChild("Managers")

require(Managers.DataPlayer)
print("🚀 Servidor iniciado e DataService ligado com sucesso!")

require(Managers.CollectService)
CollectService:init()
