--!strict
-- Общий раунд начался, а игрок в своём бою: одна узкая полоса под верхней плашкой. «После боя» — записан, крестик — передумал. Бой не меняется.
local Lesson = require("./Fight/Lesson")
local Prompt = require("./Prompt")
local Round = require("./Round")
local State = require("./State")
local Toast = require("./Toast")
local Ui = require("./Ui")
local Words = require("./Fight/Words")

local tr, C = State.tr, Ui.C
local Strip = {}
local HIGH = 50 -- полоса и зазор
local built = ""
local clock: TextLabel? = nil
local low: number? = nil -- до чего опустили верх боя: имена и значки не ложатся на полосу

local function lift(on: boolean)
	if on and Words.top ~= low then
		Words.top += HIGH
		low = Words.top
	elseif not on and low then
		if Words.top == low then
			Words.top -= HIGH
		end
		low = nil
	end
end
-- Что показать: "ask" — зовём, "wait" — записан. nil — ничего.
local function kind(): string?
	local v, s: any = Round.now, State.own()
	if not v or Round.over or not s or s.state == "done" or s.kind == "party" or State.me.gen < Round.GEN or State.me.fights == 0 or Prompt.high then
		return nil
	elseif v.state ~= "sign" and v.state ~= "write" then
		return nil
	elseif Round.booked() then
		return "wait"
	elseif #v.names + #(v.later or {}) >= v.max or Lesson.at(State.me.fights).busy then -- мест нет, или бой сейчас объясняет новое
		return nil
	end
	return "ask"
end
local function draw(what: string, y: number)
	local root = Ui.layer("Strip", 9)
	Ui.clear(root)
	local v = Round.now
	local W = Ui.size()
	local text = if what == "ask" then (if v.kind == "brawl" then Round.brawl() else tr("Общий раунд")) elseif v.more then tr("Тебя ждут") else tr("Записан, после боя")
	local tw = Ui.measure(text, 20, "bold")
	local yes = tr("После боя")
	local bw = if what == "ask" then Ui.measure(yes, 20, "bold") + 28 else 48
	local w = 44 + tw + 72 + bw
	local f = Ui.plate(root, (W - w) / 2, y, w, 46)
	f.Name, f.BackgroundTransparency = "Strip", 0.04
	Ui.icon(f, 11, 11, 24, if what == "ask" then "pen" else "check", State.color())
	Ui.text(f, 44, 0, tw + 4, 46, text, 20, C.text, "bold")
	clock = Ui.text(f, 44 + tw, 0, 60, 46, "", 20, C.dim, "bold", Ui.RIGHT)
	if what == "ask" then
		Ui.button(f, w - bw, 0, bw, 46, yes, "label", function()
			State.go("join", "party")
		end, { name = "strip-yes", size = 20 })
	else
		Ui.button(f, w - bw, 0, bw, 46, "", "plain", function()
			State.go("join", "party", false)
		end, { name = "strip-no", icon = "close", size = 16 })
	end
end
function Strip.step()
	local what = if State.me and not Toast.on() then kind() else nil -- место одно: тост уйдёт, полоса вернётся
	local s: any, i = State.own()
	local y = 0
	if what and s and i then
		local write = s.state == "write"
		lift(not write)
		-- пока пишем промпт, под плашкой лежат условие и чужой прошлый промпт
		y = if not write then Words.top - HIGH + 3 else Toast.line(s, i)
	else
		lift(false)
	end
	local W = Ui.size()
	local key = if what then `{what} {y} {W} {Round.now.more}` else ""
	if key ~= built then
		built = key
		clock = nil
		Ui.show("Strip", what ~= nil)
		if what then
			draw(what, y)
		else
			Ui.clear(Ui.layer("Strip", 9))
		end
	end
	if clock then
		clock.Text = Ui.clock(Round.now.till - State.now())
	end
end

return Strip
