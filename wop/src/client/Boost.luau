--!strict
-- Купленное из запаса: «Снова на босса», своё слово боссу, дождь из своего слова. Кнопки в бою с боссом и сами слова в мире.
local Players = game:GetService("Players")

local Goods = require("@game/ReplicatedStorage/Shared/data/Goods")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Prompt = require("./Prompt")
local State = require("./State")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local Boost = {}

-- Слово для босса или дождя: одно поле, набранное не пропадает.
local draft: { [string]: string } = {}
function Boost.write(key: string)
	Prompt.open({ kind = "patch", title = tr(Goods.by[key].name), words = 1, limit = 24, text = draft[key], button = tr("Готово"), send = function(text: string)
		draft[key] = text
		State.go("use", key, text)
	end, back = function() end } :: any)
end
-- Есть в запасе — тратим, нет — покупаем.
function Boost.use(key: string)
	if ((State.me.credits or {})[key] or 0) < 1 then
		State.go("shop", key)
	elseif key == "bossback" then
		State.go("use", key)
	else
		Boost.write(key)
	end
end

------------------------------------------------------------------- кнопки у босса
local function offer(key: string): string?
	local n = (State.me.credits or {})[key] or 0
	if n > 0 then
		return tr("уже куплено")
	end
	local g = State.me.goods[key]
	return if g then `\u{E002}{g.price}` else nil -- нет номера товара — кнопки нет
end
local built = ""
local function buttons()
	local me = State.me
	local boss = State.yard and State.yard.boss :: any
	local on = me ~= nil and boss ~= nil and me.busy == "boss" and State.screen == "base" and not Prompt.shown and (boss.state == "gather" or boss.state == "write" or boss.state == "fight")
	local lying = on and table.find(boss.down or {}, State.user) ~= nil
	local back, word = if lying then offer("bossback") else nil, if on and not boss.word then offer("bossword") else nil
	local W, H = Ui.size()
	local key = if on then `{back} {word} {W} {H}` else ""
	if key == built then
		return
	end
	built = key
	local root = Ui.layer("Boost", 7)
	Ui.clear(root)
	if not on then
		return
	end
	-- слева снизу: справа прыжок, посередине поле для промпта
	local y = H - 70
	if word then
		Ui.button(root, 12, y, 220, 60, tr("Слово боссу"), "plain", function()
			Boost.use("bossword")
		end, { icon = "pen", sub = word, name = "bossword", size = 20 })
		y -= 68
	end
	if back then
		Ui.button(root, 12, y, 220, 60, tr("Встать снова"), "main", function()
			Boost.use("bossback")
		end, { icon = "up", sub = back, name = "bossback", size = 20 })
	end
end

------------------------------------------------------------------- слова в мире
type Drop = { part: Part, y: number, v: number, sway: number }
local drops: { Drop } = {}
local shown = ""
local clock = 0
local folder = Instance.new("Folder")
folder.Name = "Words"

local function sticker(text: string, size: number, reach: number): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency, p.Size = true, false, false, false, false, 1, Vector3.one
	-- размер в стадах: вблизи крупно, издалека мелко, как настоящая вещь
	local w = Ui.measure(text, 40, "mono") + 40
	local g = Ui.make("BillboardGui", p, { Name = "Word", Size = UDim2.fromScale(size * w / 64, size), LightInfluence = 0.3, MaxDistance = reach, Adornee = p })
	local f = Ui.make("Frame", g, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.label, BorderSizePixel = 0, Name = "Paper" })
	Ui.make("TextLabel", f, { Size = UDim2.fromScale(0.9, 0.74), Position = UDim2.fromScale(0.05, 0.13), BackgroundTransparency = 1, Text = text, TextScaled = true, FontFace = Ui.face("", "body").font, TextColor3 = C.ink })
	p.Parent = folder
	return p
end
local function reset(d: Drop, high: number)
	local a, r = math.random() * math.pi * 2, math.sqrt(math.random()) * 42
	d.y, d.v, d.sway = high, 7 + math.random() * 5, math.random() * 6
	d.part.Position = Vector3.new(math.cos(a) * r, high, math.sin(a) * r)
end
local function rain(dt: number)
	local r = State.yard and State.yard.rain :: any
	local text = if r and r.till > State.now() and State.screen ~= "pick" then r.text else ""
	if text ~= shown then
		shown = text
		for _, d in drops do
			d.part:Destroy()
		end
		table.clear(drops)
		if text ~= "" then
			State.told("say", tr("Дождь из слова «{w}» от {n}", { n = r.nick, w = text }), "spark")
			for i = 1, 22 do
				local d: Drop = { part = sticker(text, 1.5, 150), y = 0, v = 0, sway = 0 }
				reset(d, 14 + i * 1.8)
				table.insert(drops, d)
			end
		end
	end
	for _, d in drops do
		d.y -= d.v * dt
		if d.y < 0.6 then
			reset(d, 46 + math.random() * 8)
		end
		local p = d.part.Position
		d.part.Position = Vector3.new(p.X + math.sin(clock * 1.7 + d.sway) * dt * 1.6, d.y, p.Z)
	end
end
-- слово, которое носит босс: табличка у него в ногах
local worn: Part? = nil
local wornKey = ""
local function wear()
	local b = State.yard and State.yard.boss :: any
	local w = if b and b.state ~= "won" and b.state ~= "lost" then b.word else nil
	local key = if w then w.text .. w.nick else ""
	if key ~= wornKey then
		wornKey = key
		if worn then
			worn:Destroy()
			worn = nil
		end
		if w then
			worn = sticker(w.text, 2.6, 220)
			State.told("say", tr("Босс теперь носит слово «{w}» от {n}", { n = w.nick, w = w.text }), "pen")
		end
	end
	if worn then
		worn.CFrame = Places.ring(0) * CFrame.new(0, 2.6 + math.sin(clock * 2) * 0.15, 5.5)
	end
end

function Boost.start()
	folder.Parent = workspace
	Players.LocalPlayer:WaitForChild("PlayerGui")
end
function Boost.step(dt: number)
	clock += dt
	if Prompt.is("poster") and State.screen ~= "page" then
		Prompt.close() -- страницу плаката закрыли
	end
	buttons()
	rain(dt)
	wear()
end

return Boost
