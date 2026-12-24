--!strict
-- ИИ-напарник говорит: реплики из data/Lines над ядром на полке. Одна за раз, не чаще раза в двадцать секунд и только когда игрок на базе.
local UserInputService = game:GetService("UserInputService")

local Gain = require("./Gain")
local Lines = require("@game/ReplicatedStorage/Shared/data/Lines")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe") :: any
local State = require("./State")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local Talk = {}
local REST, WAIT, NEAR = 20, 40, 62 -- отдых между репликами, сколько живёт повод, дальше стольких стадов не слышно
local LEVEL: { [string]: number } = { bored = 1, morning = 2, part = 3, heat = 4, win = 5, lose = 5, glitch = 6, word = 7 }

local want: { kind: string, word: string?, till: number }? = nil
local rest, idle = 0, 0
local last: string? = nil
local bubble: { frame: Frame, tail: Frame, label: TextLabel, at: CFrame, w: number, h: number, t: number, n: number, life: number }? = nil
Talk.kind = nil :: string? -- о чём говорит сейчас
Talk.nod = 0 -- насколько ядро подпрыгнуло: его двигает Base

function Talk.about(kind: string, word: string?)
	if not want or LEVEL[kind] >= LEVEL[want.kind] then
		want = { kind = kind, word = word, till = State.now() + WAIT }
	end
end

-- Строки по ширине, чтобы пузырь был ровно по тексту.
local function wrap(text: string, w: number): (number, number)
	local lines, widest, line = 1, 0, ""
	for _, word in text:split(" ") do
		local try = if line == "" then word else line .. " " .. word
		if line ~= "" and Ui.measure(try, 15, "mono") > w then
			lines += 1
			line = word
		else
			line = try
		end
		widest = math.max(widest, Ui.measure(line, 15, "mono"))
	end
	return lines, math.min(w, widest)
end
local function hush()
	if bubble then
		bubble.frame:Destroy()
		bubble = nil
	end
	Talk.kind, Talk.nod = nil, 0
end
-- Пузырь держится над ядром, но не залезает под записку, полосу сверху и кнопки снизу.
local function follow()
	local b = bubble
	if not b then
		return
	end
	local p = workspace.CurrentCamera:WorldToViewportPoint(b.at.Position)
	local k = Ui.unit()
	local W, H = Ui.size()
	local root = b.frame.Parent :: Frame
	local px, py = (p.X - root.AbsolutePosition.X) / k, (p.Y - root.AbsolutePosition.Y) / k
	if p.Z < 0 then
		px, py = W / 2, 0
	end
	local x = math.clamp(px - b.w / 2, 12, math.max(12, W - 244 - b.w))
	local y = math.clamp(py - b.h - 8, 64, math.max(64, H - 170 - b.h))
	b.frame.Position = UDim2.fromOffset(x, y)
	b.tail.Position = UDim2.fromOffset(math.clamp(px - x, 16, b.w - 16) - 6, b.h - 6)
	b.tail.Visible = p.Z > 0 and py > y + b.h - 4 and px > x and px < x + b.w
end
local function say(kind: string, word: string?, at: CFrame)
	hush()
	local me = State.me
	local line = Lines.pick(me.ai, kind, me.gen, math.random(), last)
	last = line
	local text = tr(line, { w = word or "" })
	local lines, w = wrap(text, 250)
	local W, H = w + 26, lines * 19 + 16
	local root = Ui.layer("Voice", 4)
	local f = Ui.frame(root, 0, 0, W, H, C.label, 5, { Name = "Bubble" })
	local tail = Ui.frame(f, W / 2 - 6, H - 6, 12, 12, C.label, 1, { Rotation = 45, Name = "Tail" })
	Ui.frame(f, 0, 0, 5, H, State.color(), 3)
	local l = Ui.text(f, 15, 0, w + 6, H, text, 15, C.ink, "mono", { TextWrapped = true, Name = "Line", MaxVisibleGraphemes = 0 })
	bubble = { frame = f, tail = tail, label = l, at = at, w = W, h = H, t = 0, n = utf8.len(text) or #text, life = 2.6 + #text * 0.028 }
	follow()
	Talk.kind = kind
	State.play("card", 1.3, 0.35)
end

function Talk.step(dt: number)
	rest -= dt
	idle += dt
	local free = State.screen == "base" and os.clock() > Gain.quiet and State.me ~= nil and State.me.busy ~= "boss" and State.me.busy ~= "tour"
	local b = bubble
	if b then
		b.t += dt
		if not free or b.t > b.life then
			hush()
		else
			b.label.MaxVisibleGraphemes = math.floor(b.t * 42)
			follow()
			Talk.nod = if b.t * 42 < b.n then math.abs(math.sin(b.t * 13)) * 0.12 else 0
		end
	end
	local w = want
	if w and w.till < State.now() then
		want = nil
	elseif free and State.me.ai and State.mine and State.me.fights > 2 then -- в первые минуты говорит только подсказка
		if idle > 100 then
			idle = 0
			Talk.about("bored")
		elseif w and not bubble and rest <= 0 then
			local at = Places.plot(State.mine) * Places.core(3) * CFrame.new(0, 1.1, 0)
			if (workspace.CurrentCamera.CFrame.Position - at.Position).Magnitude < NEAR then
				want, rest = nil, REST
				say(w.kind, w.word, at)
			end
		end
	end
end

function Talk.start()
	UserInputService.InputBegan:Connect(function()
		idle = 0
	end)
	local met, hot = false, false
	State.onChange(function()
		local me = State.me
		if not me or not me.ai then
			return
		end
		local now = me.base.heat > me.base.cool
		if now and not hot and met then
			Talk.about("heat")
		end
		hot = now
		if not met then
			met = true
			if me.fights > 0 then
				Talk.about("morning")
			end
		end
	end)
	-- свой матч: незнакомое слово и сбой помним до возвращения на базу
	local own: { id: number, side: number }? = nil
	Net.get("Match").OnClientEvent:Connect(function(what: string, a: any, b: any)
		if what == "open" and type(a) == "table" then
			for i, r in { a.a, a.b } do
				if r.user == State.user and not r.ghost then
					own = { id = a.id, side = i }
					local strange = Recipe.build(r).unknown
					if strange then
						Talk.about("word", strange)
					end
				end
			end
		elseif own and own.id == a then
			local side = own.side
			if what == "beat" and b.glitch then
				for _, g in b.glitch do
					if g.who == side or g.who == 0 then
						Talk.about("glitch")
					end
				end
			elseif what == "over" and b.done then
				Talk.about(if b.win == side then "win" else "lose")
				if want then
					want.till = State.now() + WAIT + 20
				end
				own = nil
			end
		end
	end)
end

return Talk
