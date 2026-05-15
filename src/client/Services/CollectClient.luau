local Players = game:GetService("Players")
local player = Players.LocalPlayer
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Networker = require(ReplicatedStorage.Packages.Networker)
local toolsConfig = require(ReplicatedStorage.Shared.GameConfig.toolsConfig.toolSettings)

local CollectClient = {}

local mouse = player:GetMouse()

function CollectClient.CollectSystem()
	local fireCount = 0
	local networker = Networker.client.new("CollectService", CollectClient)

	local function CollectSys(character)
		local humanoid = character:WaitForChild("Humanoid")

		character.ChildAdded:Connect(function(itemEquipped)
			if itemEquipped:IsA("Tool") then
				local animation = Instance.new("Animation")
				animation.AnimationId = "rbxassetid://74011660763788"
				local animationTrack = humanoid:LoadAnimation(animation)

				-- ✅ busca a config da tool pelo nome
				local config = toolsConfig[itemEquipped.Name]
				local toolSpeed = config and config.CollectSpeed or 1

				local db = false
				local isMouseDown = false
				local isHolding = false
				local HOLD_THRESHOLD = 0.2

				local Button1Down
				local Button1Up

				Button1Down = mouse.Button1Down:Connect(function()
					if db then
						return
					end

					isMouseDown = true
					db = true
					isHolding = false

					task.wait(HOLD_THRESHOLD)

					if isMouseDown then
						isHolding = true
					end

					repeat
						animationTrack:Stop()
						animationTrack:Play()
						animationTrack.Stopped:Wait()
						fireCount += 1
						print("[CollectClient] fireCount=", fireCount)
						networker:fire("requestCollect", itemEquipped.Name)
						print("Aviso mandado")
						task.wait(toolSpeed) -- ✅ usa a velocidade da tool
					until not isHolding

					db = false
				end)

				Button1Up = mouse.Button1Up:Connect(function()
					isMouseDown = false
					isHolding = false
				end)

				itemEquipped.Unequipped:Connect(function()
					isMouseDown = false
					isHolding = false
					db = false
					animationTrack:Stop()
					Button1Down:Disconnect()
					Button1Up:Disconnect()
				end)
			end
		end)
	end

	if player.Character then
		CollectSys(player.Character)
	end
	player.CharacterAdded:Connect(CollectSys)
end

return CollectClient
