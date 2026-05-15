--Vector3.new(0, 0, 0),   -- centro
--Vector3.new(1, 0, 0),   -- direita
--Vector3.new(-1, 0, 0),  -- esquerda
--Vector3.new(0, 0, 1),   -- frente
--Vector3.new(0, 0, -1),  -- atrás

local CollectPatterns = {
	["HoePattern"] = {
		Vector3.new(0, 0, 0), -- centro
		Vector3.new(0, 0, -4), -- frente
	},
}

return CollectPatterns
