function clamp(value, mi, ma)
	if value < mi then value = mi end
	if value > ma then value = ma end
	return value
end

function deepcopy(orig)
	local orig_type = type(orig)
	local copy
	if orig_type == "table" then
		copy = {}
		for orig_key, orig_value in next, orig, nil do
			copy[deepcopy(orig_key)] = deepcopy(orig_value)
		end
		setmetatable(copy, deepcopy(getmetatable(orig)))
	else
		copy = orig
	end
	return copy
end

function rnd(mi, ma)
	return math.random(0, 1000) / 1000 * (ma - mi) + mi
end

function rndVec(length)
	local v = VecNormalize(Vec(math.random(-100, 100), math.random(-100, 100), math.random(-100, 100)))
	return VecScale(v, length)
end

function VecDotProduct(a, b)
	return a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
end

function VecCrossProduct(a, b)
	return Vec(
		a[2] * b[3] - a[3] * b[2],
		a[3] * b[1] - a[1] * b[3],
		a[1] * b[2] - a[2] * b[1]
	)
end

function IsValidVec3(value)
	if value == nil then
		return false
	end
	for i=1, 3 do
		local component = tonumber(value[i])
		if component == nil or component ~= component then
			return false
		end
	end
	return true
end

function CountTableEntries(value)
	local count = 0
	if value == nil then
		return count
	end
	for key, item in pairs(value) do
		count = count + 1
	end
	return count
end
