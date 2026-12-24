--!strict
-- Свой ИИ на своей клавиатуре: слушает, советует, пишет код. При первом входе стоят оба — выбирай.
local Fx = require("./Fx")
local Mascots = require("@game/ReplicatedStorage/Shared/Mascots")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Puppet = require("./Puppet")
local Sound = require("./Sound")

local Hero = {}
type Spot = { pup: Puppet.Puppet, x: number, z: number, yaw: number, vy: number, act: number, hurt: number, look: string }
local spots: { [number]: Spot } = {}
local base = 1

local function put(i: number, look: string, ai: string, skin: string, up: any, version: number, x: number, z: number, yaw: number)
	local s = spots[i]
	if s and s.look == look then
		s.x, s.z, s.yaw = x, z, yaw
		return
	end
	if s then
		Puppet.destroy(s.pup)
	end
	local p = Puppet.new(Mascots.make(ai, skin, up, version), Places.list[base].unit, Fx.folder, true)
	p.mood.y = if s then 0.6 else 6 + i
	spots[i] = { pup = p, x = x, z = z, yaw = yaw, vy = 0, act = 0, hurt = 0, look = look }
end

function Hero.hide()
	for i, s in spots do
		Puppet.destroy(s.pup)
		spots[i] = nil
	end
	Fx.say("hero")
end
local NONE = { context = 0, size = 0, training = 0, gpu = 0 }
function Hero.pick(at: number)
	base = at
	put(1, "gpd", "gpd", "own", NONE, 1, -2.7, 0, 0.12)
	put(2, "claw", "claw", "own", NONE, 1, 2.7, 0, -0.12)
end
function Hero.show(at: number, me: any, work: boolean)
	base = at
	if spots[2] then
		Puppet.destroy(spots[2].pup)
		spots[2] = nil
	end
	put(1, `{me.ai} {me.skin} {me.up.size} {me.up.training} {me.version}`, me.ai, me.skin, me.up, me.version, 0, if work then -3.05 else 0, 0.05)
end

function Hero.say(text: string?, life: number?)
	local s = spots[1]
	if s and text then
		Fx.say("hero", Places.point(Places.list[base], s.x, 3.2, s.z), text, life)
	else
		Fx.say("hero")
	end
end
function Hero.act()
	if spots[1] then
		spots[1].act = 0.25
	end
end
function Hero.hurt()
	if spots[1] then
		spots[1].hurt = 0.35
	end
end
function Hero.jump()
	if spots[1] then
		spots[1].vy = 6
		spots[1].pup.mood.y = 0.01
	end
end

function Hero.step(t: number, dt: number)
	local place = Places.list[base]
	for i, s in spots do
		local m = s.pup.mood
		if m.y > 0 or s.vy > 0 then
			s.vy -= 30 * dt
			m.y += s.vy * dt
			if m.y <= 0 then
				if s.vy < -8 then
					Sound.play("thud", 1.1)
				end
				m.y, s.vy, m.squash = 0, 0, 1
				for k = 0, 7 do
					Fx.press(base, s.x + math.cos(k) * 1.1, s.z + math.sin(k) * 1.1, 0.34)
				end
			end
		end
		m.squash += (0 - m.squash) * math.min(1, dt * 7)
		s.act, s.hurt = math.max(0, s.act - dt), math.max(0, s.hurt - dt)
		m.act += ((if s.act > 0 then 1 else 0) - m.act) * math.min(1, dt * 20)
		m.hurt += ((if s.hurt > 0 then 1 else 0) - m.hurt) * math.min(1, dt * 18)
		Puppet.pose(s.pup, place.at * CFrame.new(s.x * place.unit, 0, s.z * place.unit) * CFrame.Angles(0, s.yaw, 0), t + i * 1.7, dt)
		if i == 1 then
			Fx.sayAt("hero", Places.point(place, s.x, 0, s.z) + Vector3.new(0, s.pup.height + (0.4 + m.y) * place.unit, 0))
		end
	end
end

return Hero
