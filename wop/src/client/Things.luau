--!strict
-- Предметы базы и крыши как меню: что сейчас можно нажать и что откроется.
local Base = require("./Base")
local Guide = require("./Guide")
local Hud = require("./Hud")
local Next = require("./Next")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Plans = require("./Plans")
local Spots = require("./Spots")
local State = require("./State")
local Ui = require("./Ui")

local tr = State.tr
local Things = {}

local EMPTY: { [string]: string } = { compute = "Поставить компьютер", power = "Поставить питание", cool = "Поставить охлаждение", decor = "Украсить" }
local function page(name: string, arg: any?): () -> ()
	return function()
		Hud.open(name, arg)
	end
end
local function base(me: any, mine: number)
	local plot = Places.plot(mine)
	local function at(name: string, up: number, on: boolean, text: string, icon: string, press: () -> (), sub: (() -> string?)?)
		local cf = if name == "desk" then Places.desk() else Places.spot(name)
		Spots.set(name, if on then { at = plot * cf * CFrame.new(0, up, 0.6), text = text, icon = icon, press = press, sub = sub, reach = 8 } else nil)
	end
	local known = me.fights > 0
	at("desk", 4, known, "Обучение", "learn", page("train"), function()
		return if me.train then tr("поколение {n}", { n = me.gen + 1 }) else nil
	end)
	at("terminal", 4, known, "Новый этаж", "floor", page("floor"))
	at("board", 0, me.fights > 1, "Лестница", "ladder", page("ladder"))
	at("chest", 2.4, known, "Забрать токены", "bag", function()
		State.go("collect")
	end, function()
		return "+" .. Ui.num(me.base.bank)
	end)
	at("cage", 4, me.gen >= 3 or me.prisoner ~= nil, "Клетка", "cage", page("cage"))
	at("guard", 4, #me.album > 0, "Охранник", "guard", page("album", "guard"))
	local ripe = me.night ~= nil and me.night.till <= State.now()
	at("night", 4, me.night ~= nil or me.nightPick ~= nil or me.gen >= 4, if ripe then "Сдёрни ткань" else "Ночная учёба", "moon", function()
		if ripe then
			State.go("wake")
		else
			Hud.open("night")
		end
	end)
	local empty = Base.empty()
	for kind, text in EMPTY do
		local id = empty[kind]
		local on = id and (kind == "compute" or next(me.base.slots) ~= nil)
		local s = if id then Places.parse(id) :: any else nil
		Spots.set("empty-" .. kind, if on and s then { at = plot * Places.slot(s.floor, s.kind, s.n) * CFrame.new(0, 3, 1), text = text, icon = (if kind == "decor" then "star" else kind) :: string, press = if kind == "compute" and Next.first() then function()
			Next.go()
		end else page("buy", id), reach = 7 } else nil)
	end
	for _, id in Places.slots(6) do
		local item = me.base.slots[id]
		local s = Places.parse(id) :: any
		Spots.set("slot-" .. id, if item and s.kind ~= "decor" and Hud.improves(id) then { at = plot * Places.slot(s.floor, s.kind, s.n) * CFrame.new(0, 3, 1), text = "Улучшить", icon = "up", press = page("buy", id), reach = 5 } else nil)
	end
	Plans.sync()
end
function Things.place()
	local me, mine = State.me, State.mine
	if not me or not me.ai then
		return
	elseif mine then
		base(me, mine)
	end
	-- кольцо соседа: зову на бой хозяина
	for i = 1, Places.PLOTS do
		local v = State.plots[i]
		Spots.set("call-" .. i, if v and i ~= mine and v.ai and Guide.allows("friend") then { at = Places.ring(i) * CFrame.new(0, 3, 0), text = tr("Вызвать: {n}", { n = v.nick }), icon = "fight", press = function()
			State.go("challenge", v.user)
		end, reach = 10 } else nil)
	end
	local y = State.yard
	local d: CFrame? = if y and y.dealer then Places.dealers[y.dealer] else nil
	Spots.set("dealer", if d then { at = d * CFrame.new(0, 4, 2), text = "Торговец", icon = "shadow", press = page("dealer"), reach = 12 } else nil)
	Spots.set("pad", if Guide.allows("duel") then { at = Places.ring(0) * CFrame.new(0, 4, 0), text = "Бой с человеком", icon = "fight", press = function()
		State.go("queue", true)
	end, reach = 20 } else nil)
end

return Things
