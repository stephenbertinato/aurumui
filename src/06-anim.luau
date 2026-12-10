-- Motion.
--
-- One RenderStepped connection drives every animation in the library. Two
-- primitives: a spring (critically damped by default) and a timed ease. Both
-- write only Position, Size or a transparency property on instances that
-- already exist. Nothing is cloned and no tree is rebuilt per frame.

local Anim = {
	tracks = {},
	order = {},
	connection = nil,
	frames = 0,
}

local Ease = {
	linear = function(t)
		return t
	end,
	out = function(t)
		local inverse = 1 - t
		return 1 - inverse * inverse * inverse
	end,
	easeIn = function(t)
		return t * t * t
	end,
	inOut = function(t)
		if t < 0.5 then
			return 4 * t * t * t
		end
		local shifted = -2 * t + 2
		return 1 - shifted * shifted * shifted / 2
	end,
}

local function easeFor(name)
	if name == "in" then
		return Ease.easeIn
	end
	return Ease[name] or Ease.out
end

local Kind = {}

Kind.number = {
	add = function(a, b, scale)
		return a + b * scale
	end,
	diff = function(a, b)
		return a - b
	end,
	magnitude = function(value)
		return math.abs(value)
	end,
	lerp = function(a, b, t)
		return a + (b - a) * t
	end,
	snap = 0.002,
}

Kind.UDim2 = {
	add = function(a, b, scale)
		return UDim2.new(
			a.X.Scale + b.X.Scale * scale,
			a.X.Offset + b.X.Offset * scale,
			a.Y.Scale + b.Y.Scale * scale,
			a.Y.Offset + b.Y.Offset * scale
		)
	end,
	diff = function(a, b)
		return UDim2.new(a.X.Scale - b.X.Scale, a.X.Offset - b.X.Offset, a.Y.Scale - b.Y.Scale, a.Y.Offset - b.Y.Offset)
	end,
	magnitude = function(value)
		return math.abs(value.X.Offset)
			+ math.abs(value.Y.Offset)
			+ math.abs(value.X.Scale) * 100
			+ math.abs(value.Y.Scale) * 100
	end,
	lerp = function(a, b, t)
		return UDim2.new(
			a.X.Scale + (b.X.Scale - a.X.Scale) * t,
			a.X.Offset + (b.X.Offset - a.X.Offset) * t,
			a.Y.Scale + (b.Y.Scale - a.Y.Scale) * t,
			a.Y.Offset + (b.Y.Offset - a.Y.Offset) * t
		)
	end,
	snap = 0.15,
}

Kind.Vector2 = {
	add = function(a, b, scale)
		return Vector2.new(a.X + b.X * scale, a.Y + b.Y * scale)
	end,
	diff = function(a, b)
		return Vector2.new(a.X - b.X, a.Y - b.Y)
	end,
	magnitude = function(value)
		return math.abs(value.X) + math.abs(value.Y)
	end,
	lerp = function(a, b, t)
		return Vector2.new(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t)
	end,
	snap = 0.15,
}

local function kindFor(value)
	local valueKind = typeof(value)
	if Kind[valueKind] then
		return Kind[valueKind]
	end
	return Kind.number
end

local function disconnectIfIdle()
	if #Anim.order > 0 then
		return
	end
	if Anim.connection then
		local connection = Anim.connection
		Anim.connection = nil
		pcall(connection.Disconnect, connection)
	end
end

local function removeTrack(track)
	Anim.tracks[track.key] = nil
	for index = #Anim.order, 1, -1 do
		if Anim.order[index] == track then
			table.remove(Anim.order, index)
			break
		end
	end
end

local function finish(track)
	removeTrack(track)
	if track.onDone then
		local ok, err = pcall(track.onDone)
		if not ok then
			warn("[AurumUI] animation callback failed: " .. tostring(err))
		end
	end
end

local function stepTrack(track, dt)
	if track.destroyed or not track.inst then
		removeTrack(track)
		return
	end

	if track.mode == "timed" then
		track.elapsed = track.elapsed + dt
		local alpha = track.duration > 0 and math.min(track.elapsed / track.duration, 1) or 1
		track.value = track.kind.lerp(track.from, track.target, track.ease(alpha))
		if alpha >= 1 then
			track.value = track.target
		end
		pcall(function()
			track.inst[track.prop] = track.value
		end)
		if alpha >= 1 then
			finish(track)
		end
		return
	end

	local remaining = track.kind.diff(track.target, track.value)
	local remainingSize = track.kind.magnitude(remaining)
	if remainingSize < track.kind.snap and track.kind.magnitude(track.velocity) < track.kind.snap then
		track.value = track.target
		pcall(function()
			track.inst[track.prop] = track.value
		end)
		finish(track)
		return
	end

	-- Semi-implicit Euler with fixed substeps keeps stiff springs stable.
	-- a = (k * (target - value) - c * velocity) / mass
	local substeps = math.max(1, math.ceil(dt / 0.008))
	local h = dt / substeps
	local stiffness = track.stiffness / track.mass
	local damping = (2 * math.sqrt(track.stiffness * track.mass) * track.damping) / track.mass
	for _ = 1, substeps do
		local delta = track.kind.diff(track.target, track.value)
		local zero = track.kind.diff(track.value, track.value)
		local acceleration = track.kind.add(zero, delta, stiffness)
		acceleration = track.kind.add(acceleration, track.velocity, -damping)
		track.velocity = track.kind.add(track.velocity, acceleration, h)
		track.value = track.kind.add(track.value, track.velocity, h)
	end

	pcall(function()
		track.inst[track.prop] = track.value
	end)
end

local function onFrame(_, dt)
	Anim.frames = Anim.frames + 1
	if type(dt) ~= "number" or dt <= 0 then
		dt = 1 / 60
	end
	dt = math.min(dt, 1 / 15)

	for index = #Anim.order, 1, -1 do
		local track = Anim.order[index]
		if track then
			stepTrack(track, dt)
		end
	end

	disconnectIfIdle()
end

local function ensureConnection()
	if Anim.connection then
		return
	end
	Anim.connection = Util.service("RunService").RenderStepped:Connect(onFrame)
end

function Anim.spring(key, inst, prop, target, spec, onDone)
	spec = spec or Theme.Motion.spring
	local mode = kindFor(target)
	local existing = Anim.tracks[key]
	if existing and existing.mode == "spring" and existing.inst == inst and existing.prop == prop then
		existing.target = target
		existing.stiffness = spec.stiffness or existing.stiffness
		existing.damping = spec.damping or existing.damping
		existing.mass = spec.mass or existing.mass
		existing.onDone = onDone or existing.onDone
		return existing
	end

	local current = inst[prop]
	if current == nil or typeof(current) ~= typeof(target) then
		current = target
	end
	local track = {
		key = key,
		inst = inst,
		prop = prop,
		mode = "spring",
		kind = mode,
		value = current,
		velocity = mode.add(current, current, 0),
		target = target,
		stiffness = spec.stiffness or Theme.Motion.spring.stiffness,
		damping = spec.damping or Theme.Motion.spring.damping,
		mass = spec.mass or Theme.Motion.spring.mass,
		onDone = onDone,
	}
	if existing then
		removeTrack(existing)
	end
	Anim.tracks[key] = track
	table.insert(Anim.order, track)
	ensureConnection()
	return track
end

function Anim.to(key, inst, prop, target, duration, ease, onDone)
	local mode = kindFor(target)
	local existing = Anim.tracks[key]
	if existing then
		removeTrack(existing)
	end
	local current = inst[prop]
	if current == nil or typeof(current) ~= typeof(target) then
		current = target
	end
	local track = {
		key = key,
		inst = inst,
		prop = prop,
		mode = "timed",
		kind = mode,
		from = current,
		value = current,
		target = target,
		duration = math.max(duration or Theme.Motion.hover, 0),
		elapsed = 0,
		ease = easeFor(ease),
		onDone = onDone,
	}
	Anim.tracks[key] = track
	table.insert(Anim.order, track)
	ensureConnection()
	return track
end

-- A spring that settles to a fixed duration is wrong; a timed ease that claims
-- to be a spring is also wrong. Use spring for physical feedback and to() for
-- fades and reveals. Both live on the same clock.
function Anim.cancel(key)
	local track = Anim.tracks[key]
	if track then
		removeTrack(track)
	end
	disconnectIfIdle()
end

function Anim.cancelPrefix(prefix)
	for index = #Anim.order, 1, -1 do
		local track = Anim.order[index]
		if track and track.key and track.key:sub(1, #prefix) == prefix then
			removeTrack(track)
		end
	end
	disconnectIfIdle()
end

function Anim.clear()
	for index = #Anim.order, 1, -1 do
		local track = Anim.order[index]
		if track then
			removeTrack(track)
		end
	end
	disconnectIfIdle()
end

function Anim.isRunning(key)
	return Anim.tracks[key] ~= nil
end
