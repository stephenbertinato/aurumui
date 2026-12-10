-- Paint: the one place that turns a palette role into a property value.
--
-- Every themed instance registers a binding here. `Theme.apply` swaps the
-- palette and calls Paint.refresh(), so a live window is repainted without a
-- rebuild. A component can override a role for its subtree with SetColor.
--
-- Bindings survive the instance: a destroyed instance is dropped on refresh.

Paint = Paint or {}
Paint._bindings = Paint._bindings or {}
Paint._overrides = Paint._overrides or setmetatable({}, { __mode = "k" })
Paint._refreshHooks = Paint._refreshHooks or {}

local FALLBACK = Color3.fromRGB(255, 0, 128)

function Paint.color(role)
	local color = Theme.Color[role]
	if color ~= nil and color.R ~= nil and color.G ~= nil and color.B ~= nil then
		return color
	end
	warn("[AurumUI] unknown theme role: " .. tostring(role))
	return FALLBACK
end

local function overrideFor(instance, role)
	local node = instance
	local depth = 0
	while node and depth < 16 do
		local map = Paint._overrides[node]
		if map and map[role] then
			return map[role]
		end
		node = node.Parent
		depth = depth + 1
	end
	return nil
end

local function evaluate(binding)
	local role = binding.role
	if type(role) == "function" then
		local ok, result = pcall(role)
		if not ok then
			return FALLBACK
		end
		role = result
	end
	if type(role) ~= "string" then
		return nil
	end
	local override = overrideFor(binding.inst, role)
	if override then
		return override
	end
	return Paint.color(role)
end

local function apply(binding)
	local color = evaluate(binding)
	if color == nil then
		return
	end
	local ok = pcall(function()
		binding.inst[binding.prop] = color
	end)
	if not ok then
		binding.dead = true
	end
end

function Paint.bind(instance, property, role, _alpha)
	if instance == nil then
		return nil
	end
	local binding = {
		inst = instance,
		prop = property,
		role = role,
	}
	table.insert(Paint._bindings, binding)
	apply(binding)
	return binding
end

-- Alias used at call sites where a value is being re-themed.
function Paint.set(instance, property, role)
	return Paint.bind(instance, property, role)
end

function Paint.role(instance, property, role)
	local binding = Paint.bind(instance, property, role)
	return binding
end

function Paint.override(root, role, color)
	if root == nil then
		return
	end
	local map = Paint._overrides[root]
	if map == nil then
		map = {}
		Paint._overrides[root] = map
	end
	map[role] = color
	Paint.refresh()
end

function Paint.clearOverrides(root)
	if root == nil then
		return
	end
	Paint._overrides[root] = nil
	Paint.refresh()
end

function Paint.onRefresh(handler)
	if type(handler) == "function" then
		table.insert(Paint._refreshHooks, handler)
	end
	return handler
end

function Paint.refresh()
	local kept = {}
	for _, binding in ipairs(Paint._bindings) do
		local instance = binding.inst
		local parent = instance and instance.Parent
		if binding.dead or instance == nil or (parent == nil and instance.ClassName ~= "ScreenGui") then
			-- Dropped: the instance is gone.
		else
			table.insert(kept, binding)
			apply(binding)
		end
	end
	Paint._bindings = kept
	for _, hook in ipairs(Paint._refreshHooks) do
		pcall(hook)
	end
end

-- Remove bindings rooted in an instance that is about to be destroyed. Rarely
-- needed (Refresh prunes), but it keeps the list small for long sessions.
function Paint.dropSubtree(root)
	local kept = {}
	for _, binding in ipairs(Paint._bindings) do
		local node = binding.inst
		local keep = true
		while node do
			if node == root then
				keep = false
				break
			end
			node = node.Parent
		end
		if keep then
			table.insert(kept, binding)
		end
	end
	Paint._bindings = kept
end

-- Full teardown. Only call this after the instances are destroyed.
function Paint.clear()
	Paint._bindings = {}
	Paint._overrides = setmetatable({}, { __mode = "k" })
	Paint._refreshHooks = {}
end
