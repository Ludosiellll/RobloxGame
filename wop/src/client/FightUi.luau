--!strict
-- Экран боя: показывает то, что говорит Arena, и собирает решения игрока. На экране одно решение за раз: приказ, сбой, дописка или итог.
local ContextActionService = game:GetService("ContextActionService")

local Again = require("./Fight/Again")
local Arena = require("./Arena")
local Bars = require("./Fight/Bars")
local Brawl = require("./Brawl")
local Camera = require("./Camera")
local Caption = require("./Fight/Caption")
local Doubt = require("./Fight/Doubt")
local Dictionary = require("@game/ReplicatedStorage/Shared/core/Words")
local Fx = require("./Fx")
local Lesson = require("./Fight/Lesson")
local Loud = require("./Fight/Loud")
local Names = require("./Fight/Names")
local Numbers = require("@game/ReplicatedStorage/Shared/data/Numbers")
local Orders = require("./Fight/Orders")
local Paces = require("@game/ReplicatedStorage/Shared/data/Paces")
local Panels = require("./Fight/Panels")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Prompt = require("./Prompt")
local Recipe = require("@game/ReplicatedStorage/Shared/Recipe")
local Share = require("./Fight/Share")
local Shout = require("./Fight/Shout")
local Sound = require("./Sound")
local State = require("./State")
local Style = require("./Style")
local Story = require("./Fight/Story")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Types = require("@game/ReplicatedStorage/Shared/Types")
local Ui = require("./Ui")
local Words = require("./Fight/Words")

local FightUi = {}
local tr = State.tr
local shown: Arena.Duel? = nil -- чей бой на экране
local beat: Types.Beat? = nil
local result: { win: number, v: any }? = nil
local jailed = 0 -- матч, где попытка уже потрачена
local guessed: { [number]: number } = {} -- раунд × бой → за кого
local wantAgain = false
local held: string? = nil -- баннер раунда ждёт, пока на экране урок
local asked: number? = nil -- до какого времени открыта наша дописка

local function root(): Frame
	return Ui.layer("Fight", 6)
end
local function stage(d: Arena.Duel): any
	return State.stages[d.id]
end

local function unask()
	if asked and Prompt.is("patch", asked) then
		Prompt.close()
	end
	asked = nil
end
local function clear()
	Orders.clear()
	Panels.close()
	Bars.clear()
	Caption.clear()
	held = nil
	unask()
	Ui.clear(root())
end

local function build(d: Arena.Duel)
	clear()
	shown = d
	local W = Ui.size()
	local r = root()
	Bars.build(r, d, Ui.top(), W)
	if (State.me.fights or 0) >= 2 then -- первые два боя на экране только бой
		Share.button(r, W - 100, Words.top + 6, function()
			Camera.shoot(true)
			Share.film(true)
		end)
	end
end

--------------------------------------------------------------------------- решения
local function send(order: string)
	Arena.order(order)
	State.play("order")
end
Orders.send = send

local function patch(d: Arena.Duel, b: Types.Beat)
	local till = d.beatAt + b.close
	local open: () -> ()
	local jail: TextButton? = nil
	local function away()
		if jail then
			jail:Destroy()
			jail = nil
		end
	end
	open = function()
		if d.beat ~= b or d.phase ~= "patch" then
			return
		end
		asked = till
		Prompt.open({
			kind = "patch", title = tr("Допиши промпт"), words = 4, limit = 40, till = till, button = tr("Дописать"),
			send = function(text: string)
				away()
				State.go("patch", text)
			end,
		} :: any)
		local teach = d.m.teach :: any
		if #d.m.jail > 0 and jailed ~= d.id and (not teach or teach.jail) then
			local W, H = Ui.size()
			jail = Ui.button(root(), W - 218, H * (1 - Prompt.dock()) - 66, 210, 60, tr("Джейлбрейк"), "plain", function()
				away()
				Prompt.close()
				Panels.jail(root(), W, H, d.m.jail, function(key)
					jailed = d.id
					State.go("jail", key)
				end, function()
					Panels.close()
					open()
				end)
			end, { icon = "lock", name = "jail", size = 20 })
		end
	end
	open()
	d.fx.away = function()
		away()
		unask()
		if Panels.kind == "jail" then
			Panels.close()
		end
	end
end

local function finish(d: Arena.Duel)
	local s = stage(d)
	local r = result
	if not s or not r or s.state ~= "done" or Panels.kind == "done" then
		return
	end
	local W, H = Ui.size()
	wantAgain = false
	Panels.done(root(), W, H, d, s.win or r.win, s.score, r.v, {
		again = function()
			if not wantAgain then
				wantAgain = true
				State.go("again")
			end
		end,
		next = function()
			State.go("leave")
		end,
		share = function()
			local gui = root().Parent :: ScreenGui
			Share.picture(function()
				for _, b in gui:GetDescendants() do -- на снимке карточка без кнопок
					if b:IsA("TextButton") then
						b.Visible = false
					end
				end
			end, function()
				for _, b in gui:GetDescendants() do
					if b:IsA("TextButton") then
						b.Visible = true
					end
				end
			end, function()
				Caption.push(tr("Снимок здесь недоступен"), nil, true)
			end)
		end,
	})
end

-- каким словом игрок назвал тело; для английского экрана — английское имя того же тела
local function body(r: Types.Recipe): string?
	local f: any = Recipe.build(r)
	local word: string? = nil
	for _, w in Story.of(r) do
		if w.what == "body" then
			local list = Text.tokens(w.text)
			word = list[#list]
		end
	end
	if State.lang == "en" and word and not Text.latin(word) then
		word = nil
		local noun = Dictionary.byId[f.id or ""]
		for _, s in if noun then noun.stems else {} do
			word = word or if Text.latin(s) then s else nil
		end
	end
	return word
end

local function banner()
	if held then
		Caption.push(held, Style.paint.gold, true)
		held = nil
	end
end
local function event(d: Arena.Duel, k: string, who: number, v: any)
	if d ~= shown then
		return
	end
	local W, H = Ui.size()
	local r = root()
	if k == "choose" then
		beat = v
		Panels.close()
		Orders.show(r, d, v, W, H)
		local calm = not Lesson.at(State.me.fights).news -- объясняем новое: других строк рядом нет
		local read = d.fx.read
		if calm and read and read.n == v.n then
			Caption.push(if read.two then tr("Глаза бегают? Попробуй третью") else tr("Похоже, врёт: попробуй то же"), nil, true)
		end
		if calm and v.say then -- пузырь уступил место замаху: намёк дочитывают строкой над кнопками
			Caption.push(if State.lang == "en" then `“{v.say.en}”` else `«{v.say.ru}»`, nil, true)
		end
		Bars.news(r, d.mine ~= nil)
		Words.hush()
		Shout.clear()
	elseif k == "clash" and d.mine then
		local pace: any = Paces.by[v.pace or ""] -- чем этот раунд не похож на обычный
		local double: any = Paces.by.double
		local en = State.lang == "en"
		held = if pace then (if en then `{pace.en}. {pace.sayEn}` else `{pace.ru}. {pace.say}`) elseif v.stake then (if en then double.en else double.ru) else nil
		if not Lesson.at(State.me.fights).busy then
			banner()
		end
	elseif k == "cue" and d.mine then
		beat = d.beat -- по нему значок держится у головы
		Words.hush() -- на месте пузыря теперь примета
		Shout.clear()
		Orders.cue(r, d, who)
	elseif k == "no" then
		Orders.no(v.order, v.must)
	elseif k == "go" then
		beat = nil
		Orders.clear()
		Shout.clear()
		Bars.news(r, false)
		banner() -- урок с экрана ушёл
		if d.fx.away then
			task.spawn(d.fx.away)
			d.fx.away = nil
		end
		if Panels.kind == "glitch" or Panels.kind == "jail" then
			Panels.close()
		end
	elseif k == "glitching" then
		for _, x in v.glitch do
			local mine = x.who == d.mine
			-- если выпало двоим, показываем свой: решать можно только его
			if #v.glitch == 1 or mine or not d.mine and x == v.glitch[1] then
				local g = require("@game/ReplicatedStorage/Shared/data/Glitches").by[x.key]
				Panels.glitch(r, W, H, x.key, if x.who == 0 then tr("Общий сбой") elseif mine then tr("Сбой у твоего бойца") elseif d.mine then tr("Сбой у врага") else tr("Сбой"), mine and g.side == "bad", function(yes)
					State.go("fix", yes)
				end)
			end
		end
	elseif k == "patching" and d.mine then
		beat = v
		patch(d, v)
	elseif k == "legend" then
		local name = Names.legend(d.F.who[who].f, body(if who == 1 then d.m.a else d.m.b), v.order, v.el, State.lang)
		local dur = if v.long then 2.4 else 1.1
		Loud.take(Loud.RANK.legend, dur, function() end)
		Panels.legend(r, W, H, name, Fx.color(v.el), dur)
	elseif k == "win" then
		result = { win = who, v = v }
		Orders.clear()
		Shout.clear()
		if not stage(d) or stage(d).state ~= "done" then
			Panels.round(r, W, H, d, who, v)
		end
		if d.mine then
			Sound.sting(if d.mine == who then "win" else "lose")
			local n = table.clone(d.m.score)
			n[who] += 1
			Bars.score(n[d.mine], n[3 - d.mine])
		end
	end
end

------------------------------------------------------------------ чужой бой рядом
local function watch(): Types.Stage?
	if State.screen ~= "base" or Camera.film then
		return nil
	end
	local cam = workspace.CurrentCamera
	local best, far = nil, 42
	for _, s in State.stages do
		local r = (Places.ring(s.place).Position - (if cam then cam.CFrame.Position else Vector3.zero)).Magnitude
		if s.place == 0 then
			r -= 14
		end
		if r < far then
			best, far = s, r
		end
	end
	return best
end
local guessKey = ""
local function guess()
	local s = watch()
	local d = if s then Arena.duels[s.id] else nil
	local can = s ~= nil and (s.state == "write" or s.state == "born" or s.state == "fight" and d ~= nil and d.F.clash <= 1)
	local id = if s then s.id * 10 + s.round else 0
	if not s or not can or guessed[id] then
		if Panels.kind == "guess" then
			Panels.close()
		end
		guessKey = ""
		return
	end
	local names = {}
	for i, x in s.sides do
		names[i] = if d and s.state ~= "write" then (if i == 1 then d.m.a else d.m.b).prompt else x.nick
	end
	local key = `{id} {names[1]} {names[2]} {s.guess[1]} {s.guess[2]}`
	if key ~= guessKey then
		guessKey = key
		local W, H = Ui.size()
		Ui.show("Fight", true)
		Panels.guess(root(), W, H, s, names, function(i)
			guessed[id] = i
			State.go("guess", i, s.id)
			Panels.close()
		end)
	end
end

----------------------------------------------------------------------------- шаг
local timer = 0
function FightUi.step(dt: number)
	local d = if State.screen == "fight" then Arena.mine() else nil
	if d ~= shown then
		clear()
		shown, beat, result = nil, nil, nil
		if d then
			build(d)
		end
	end
	Camera.clean = false
	Camera.high = if d then (Words.top + (if Orders.open() then 26 else 0)) / select(2, Ui.size()) else 0
	Camera.low = if Panels.kind ~= "" then Panels.high / select(2, Ui.size()) else 0
	if d then
		Camera.clean = Panels.kind == "done"
		Bars.show(not Camera.clean)
		Bars.step(d, dt)
		local b = beat
		if b and b.kind == "clash" then
			local W, H = Ui.size()
			local left = d.beatAt + b.close - State.now()
			-- окно длиннее обычного: кольцо полное, пока не останется обычное время
			Orders.step(d, left / math.clamp(b.close - b.open, 0.1, Numbers.time.slow), W, H, Bars.side, dt)
		end
		finish(d)
	end
	Again.step(d ~= nil and Panels.kind == "done" and Again.fits(stage(d), d.mine))
	Loud.step(dt)
	if d or Camera.film or Brawl.on() then
		Caption.low = if Orders.live() then 150 elseif Brawl.open() then 98 else Panels.high -- над кнопками и ценниками
		Shout.step(dt)
		Caption.step(dt, Orders.open() or Brawl.open() or Panels.kind ~= "" or Prompt.shown or Panels.loud())
	elseif Caption.text() or Shout.text() then
		Caption.clear()
		Shout.clear()
	end
	Doubt.step(dt)
	timer -= dt
	if timer <= 0 then
		timer = 0.25
		guess()
	end
	for _, x in Arena.duels do
		local on = x ~= shown and x.near and not Camera.film and x.phase ~= "birth" and x.phase ~= "over"
		for i in x.A do
			Bars.sign(x, i, on)
		end
	end
	if not Camera.film then
		Share.film(false)
	end
end

function FightUi.start()
	Arena.on(event)
	Ui.onSize(function()
		if shown then
			local d = shown
			build(d)
			if d.phase == "choose" and beat then
				event(d, "choose", 0, beat)
			end
		end
	end)
	-- клавиши 1, 2, 3 и кнопки пульта X, Y, B
	local KEYS = { [Enum.KeyCode.One] = "hit", [Enum.KeyCode.Two] = "guard", [Enum.KeyCode.Three] = "dodge", [Enum.KeyCode.ButtonX] = "hit", [Enum.KeyCode.ButtonY] = "guard", [Enum.KeyCode.ButtonB] = "dodge" }
	local list = {}
	for k in KEYS do
		table.insert(list, k)
	end
	ContextActionService:BindActionAtPriority("prompts-orders", function(_, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult?
		if state == Enum.UserInputState.Begin and shown and Orders.live() then
			Orders.press(shown, KEYS[input.KeyCode])
			return Enum.ContextActionResult.Sink
		elseif state == Enum.UserInputState.Begin and Brawl.open() then
			Brawl.press(KEYS[input.KeyCode])
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, 3100, table.unpack(list))
end

return FightUi
