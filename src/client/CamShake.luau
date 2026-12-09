--!strict
-- Camera shake. Random jitter by default; give it a direction and it becomes a punch:
-- the camera is knocked along that direction and springs back, with a little jitter on top
-- (so a shot smashing into the net shoves the view the way the ball was travelling).
--   CamShake.Shake(power, duration, dir?)
--   CamShake.Offset() -> Vector3   this frame's offset, added by Main's camera step
local CamShake = {}

local untilT = 0
local power = 0
local duration = 0.001
local punchDir: Vector3? = nil
local punchAt = 0
local punchPower = 0

function CamShake.Shake(p: number, dur: number, dir: Vector3?)
	local now = os.clock()
	-- A weaker shake never cuts a stronger one short
	if now < untilT and p < power * ((untilT - now) / duration) then
		if not dir then
			return
		end
	else
		power = p
		duration = math.max(dur, 0.001)
		untilT = now + dur
	end
	if dir and dir.Magnitude > 1e-3 then
		punchDir = dir.Unit
		punchAt = now
		punchPower = p
	end
end

function CamShake.Offset(): Vector3
	local now = os.clock()
	local offset = Vector3.zero
	if now < untilT then
		-- Fades out over the shake instead of stopping dead
		local k = (untilT - now) / duration
		offset = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * power * math.sqrt(k)
	end
	if punchDir then
		local t = now - punchAt
		if t > 1.2 then
			punchDir = nil
		else
			-- Knocked forward hard, then a damped spring back
			local d = punchPower * 1.6 * math.exp(-5 * t) * math.sin(t * 22 + 0.25)
			offset += punchDir * d + Vector3.new(0, -0.35 * d, 0)
		end
	end
	return offset
end

return CamShake
