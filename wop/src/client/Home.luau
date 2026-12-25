--!strict
-- Экран базы: токены снизу слева, поколение сверху, лавка и меню справа, записка на скотче, таблички болельщиков с боем. Чисел не больше трёх.
local UserInputService = game:GetService("UserInputService")

local Gain = require("./Gain")
local Guide = require("./Guide")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Round = require("./Round")
local State = require("./State")
local Style = require("./Style")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local Home = {}
local base = Ui.layer("Base", 5)
local home = Ui.frame(base, 0, 0, 0, 0, nil, nil, { Name = "Home", Size = UDim2.fromScale(1, 1) })
local ticks: { () -> () } = {}
Home.open = function(_name: string, _arg: any?) end -- ставит Hud
Home.ad = nil :: number? -- сколько токенов даст ролик; ставит Reach
Home.watch = function() end
Home.story = function()
	State.go("story")
end

local function press(name: string, ...: any): () -> ()
	local args = table.pack(...)
	return function()
		State.go(name, table.unpack(args, 1, args.n))
	end
end

-- Свободное место под питание или охлаждение: туда и ведёт предупреждение.
local function room(kind: string): string?
	for _, id in Places.slots(State.me.base.floors) do
		if (Places.parse(id) :: any).kind == kind and not State.me.base.slots[id] then
			return id
		end
	end
	return nil
end

local function bench(H: number): number
	-- снизу слева: токены. Копилка и беда с базой — кнопками над ними, без чисел
	local me = State.me
	local b = me.base
	local w = math.max(150, 72 + Ui.measure(Ui.num(me.tokens), 32, "black") + 14)
	local f = Ui.board(home, 10, H - 74, w, 66, "card", { name = "Bench", tilt = -1.6 })
	Ui.toy(f, -4, -2, 70, "coins")
	Gain.wallets.base = Ui.text(f, 68, 0, w - 72, 62, Ui.num(math.max(0, Gain.shown)), 32, C.ink, "black", { Name = "tokens" })
	Gain.goal = Vector2.new(42, H - 41)
	local y = H - 138
	if not me.guest and b.cap > 0 and b.bank >= b.cap * 0.12 and b.bank >= 20 then
		Ui.button(home, 12, y, 158, 60, tr("Забрать"), "plain", press("collect"), { icon = "bag", name = "collect", paint = "green", size = 24 })
		y -= 64
	end
	if Home.ad then -- сказано всё сразу: что сделать и что за это будет
		local text = tr("Посмотри рекламу: +{n} к токенам", { n = Ui.num(Home.ad) })
		Ui.button(home, 12, y, 84 + Ui.measure(text, 20, "bold"), 60, text, "plain", function()
			Home.watch()
		end, { icon = "bag", name = "ad", size = 20 })
		y -= 64
	end
	local bad = if b.watts > b.power then "power" elseif b.heat > b.cool then "cool" else nil
	if bad and not me.guest then
		local text = if bad == "power" then tr("Мало света") else tr("Жарко")
		Ui.button(home, 12, y, 76 + Ui.measure(text, 22, "bold"), 60, text, "plain", function()
			local id = room(bad)
			Home.open(if id then "buy" else "floor", id)
		end, { icon = if bad == "power" then "power" else "heat", name = "warn", paint = "orange", size = 22 })
	end
	return 12 + math.max(w, if y < H - 138 then 158 else 0) + 8
end

local function generation(): number
	-- сверху: поколение и полоса обучения. Нажал — страница обучения
	local me = State.me
	local x = Ui.top()
	local w = 212
	local calls = me.lessons ~= nil or not me.train
	local b = Ui.tap(home, x, 4, w, 62, "train", if calls then "yellow" else "white", function()
		Home.open("train")
	end)
	if calls then
		local text = if me.lessons then tr("Выбери урок") else tr("Учи ИИ дальше")
		Ui.toy(b, 4, 4, 52, "hat")
		Ui.text(b, 60, 0, w - 66, 58, text, Ui.fit(text, w - 68, 24, "black", 20), C.ink, "black", { Name = "gen" })
		return x + w
	end
	local gen, state = tr("Поколение {n}", { n = me.gen }), tr("учится")
	local sw = Ui.measure(state, 20, "bold")
	Ui.text(b, 14, 5, w - 24 - sw, 30, gen, Ui.fit(gen, w - 28 - sw, 22, "bold", 20), C.text, "bold", { Name = "gen" })
	Ui.text(b, w - 14 - sw, 5, sw + 2, 30, state, 20, C.dim, "bold", Ui.RIGHT)
	local set = Ui.bar(b, 16, 39, w - 32, 10, C.blue)
	set(0)
	if me.train then
		local t = me.train
		table.insert(ticks, function()
			set((State.now() - t.from) / math.max(1, t.till - t.from))
		end)
	end
	return x + w
end

-- Что сейчас идёт во Дворе: одна плашка, нажал — участвуешь.
local YARD: { [string]: { string } } = { boss = { "boss", "Босс Двора" }, tour = { "cup", "Турнир" }, night = { "moon", "Торговец" } }
local rang = "" -- на что уже показали
-- Идёт запись на турнир: жёлтая табличка и крупное время. Не влезла в верхний ряд — встаёт под ним посередине.
local function signup(x: number, right: number, o: { name: string, icon: string, text: string, till: number, act: () -> () })
	local w, W = 286, Ui.size()
	local free = right - x - 20
	local up = free >= 220
	local at = if up then x + 10 else math.max(12, (W - w) / 2)
	w = if up then math.min(w, free) else w
	local b, whole = Ui.tap(home, at, if up then 4 else 74, w, 64, o.name, "yellow", o.act, 0)
	local toy = Style.toy[o.icon]
	Ui.toy(b, 4, 4, 54, toy or "mega")
	local clock = Ui.text(b, w - 84, 0, 70, 60, "", 28, C.red, "black", { TextXAlignment = Enum.TextXAlignment.Right, Name = "Time" })
	Ui.text(b, 62, 0, w - 148, 60, o.text, Ui.fit(o.text, w - 152, 26, "black", 20), C.ink, "black")
	table.insert(ticks, function()
		clock.Text = Ui.clock(o.till - State.now())
	end)
	if rang ~= o.name then
		rang = o.name
		Ui.pop(whole, 1.2)
		State.play("chime")
	end
end
-- Во Дворе тихо: можно созвать общий раунд. Перерыв — сказано, сколько ждать.
local function rally(x: number, right: number)
	local can, _, at = Round.may()
	if State.me.gen < Round.GEN or not can and not at then
		return
	end
	local text = if can then tr("Созвать раунд") else tr("Раунд через")
	local tw = Ui.measure(text, 20, "bold")
	local w = tw + 34 + (if at then 58 else 0)
	if right - x < w + 16 then
		return -- тесно: вход есть на странице «С другом»
	end
	local b = Ui.tap(home, x + 8, 6, w, 58, "rally", if can then "green" else "white", Round.plan)
	Ui.text(b, 16, 0, tw + 4, 54, text, 20, if can then C.text else C.dim, "bold")
	if at then
		local clock = Ui.text(b, w - 72, 0, 58, 54, "", 20, C.dim, "bold", Ui.RIGHT)
		table.insert(ticks, function()
			clock.Text = Ui.clock(at - State.now())
		end)
	end
end
local function yard(x: number, right: number)
	local y = State.yard
	local v = y and YARD[y.phase]
	local tour: any = if y then y.tour else nil
	local call = Round.call()
	rang = if call or tour and tour.state == "sign" then rang else ""
	if call then
		local now = Round.now
		signup(x, right, { name = "round", icon = if now.state == "vote" then "star" else "pen", text = tr(call), till = now.till, act = function()
			if now.state == "sign" and not Round.joined() then
				Round.join()
			end
			Home.open("round")
		end })
		return
	end
	if not y or not v or State.me.gen < (if y.phase == "night" then 5 else 4) then
		rally(x, right)
		return
	elseif y.phase == "tour" then
		if tour and tour.state == "sign" then
			signup(x, right, { name = "yard", icon = "cup", text = if State.me.busy == "tour" then tr("Ты записан") elseif tour.cup then tr("Кубок") else tr("Турнир"), till = tour.till, act = function()
				Home.open("tour")
			end })
			return
		elseif not tour or tour.state == "few" then
			return -- турнир этого круга уже кончился
		end
	end
	if right - x < 190 then
		return
	end
	local b = Ui.tap(home, x + 8, 6, 166, 58, "yard", "orange", function()
		if y.phase == "night" then
			Home.open("dealer")
		elseif y.phase == "tour" then
			Home.open("tour")
		else
			State.go("join", y.phase)
		end
	end)
	local toy = Style.toy[v[1]]
	Ui.toy(b, 6, 4, 48, toy or "mega")
	local text = if tour and tour.cup then tr("Кубок") else tr(v[2])
	Ui.text(b, 58, 0, 104, 54, text, Ui.fit(text, 100, 24, "bold", 20), C.text, "bold")
end

-- Записка на скотче: шаг обучения или ближайшая цель. Одна.
local function note(W: number)
	local n = Guide.note()
	if not n then
		return
	end
	local w = 244
	local lines = Ui.lines(n.title, 22, "bold", w - 64)
	local h = 26 + lines * 28 + (if n.sub then 20 else 0) + (if n.k then 14 else 0)
	local f = Ui.board(home, W - w - 12, 78, w, h, "yellow", { name = "Paper", tilt = 1.6 })
	Ui.tape(f, w / 2 - 36, -10, 72)
	Ui.mark(f, 13, 14, 26, 26, "box", C.ink)
	Ui.text(f, 48, 10, w - 60, lines * 28 + 2, n.title, 22, C.ink, "bold", { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Name = "Goal" })
	if n.sub then
		Ui.note(f, 48, 12 + lines * 28, w - 56, n.sub, C.dim)
	end
	if n.k then
		Ui.bar(f, 16, h - 20, w - 32, 7, C.red)(n.k)
	end
	if n.act then
		local hit = Ui.make("TextButton", f, { Name = "goal", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" })
		hit.Activated:Connect(n.act)
	end
end

-- Обида: твоего бойца держит другой игрок.
local function grudge()
	local g = State.me.grudge
	if not g or State.now() > g.till then
		return
	end
	local title = tr("{n} держит твоего бойца", { n = g.nick })
	local w = 244
	local lines = Ui.lines(title, 22, "bold", w - 28)
	local f = Ui.board(home, 12, 74, w, lines * 28 + 84, "white", { name = "Grudge", tilt = -0.8 })
	Ui.text(f, 14, 8, w - 24, lines * 28 + 2, title, 22, C.text, "bold", { TextWrapped = true })
	Ui.button(f, 10, lines * 28 + 14, w - 20, 60, tr("Отбить"), "plain", press("revenge"), { name = "revenge", paint = "orange", size = 24 })
end

local function keys(W: number, H: number, left: number)
	local me = State.me
	local right = W - (if State.touch then 104 else 12)
	local pad = UserInputService.GamepadEnabled and not State.touch
	-- когда открываются бой с людьми и с другом, решает Guide.allows
	local list: { any } = { { name = "story", text = tr("Написать промпт"), kind = "main", icon = "pen", style = "black", act = function()
		Home.story()
	end } }
	if Guide.allows("duel") then
		local on = me.busy == "queue"
		table.insert(list, { name = "queue", text = if on then tr("Ищу…") else tr("В бой"), kind = "plain", icon = "fight", paint = "green", style = "bold", act = press("queue", not on) })
	end
	if Guide.allows("friend") then
		table.insert(list, { name = "friends", text = tr("С другом"), kind = "plain", icon = "friend", paint = "blue", style = "bold", act = function()
			Home.open("friends")
		end })
	end
	-- Главную табличку держат двое болельщиков. Тесно (вырезы экрана, длинное число токенов) — буквы мельче, а не кнопки.
	local gap, high, foot = 10, 82, 62
	local function width(size: number): number
		local all = -gap
		for _, k in list do
			k.size = if k.kind == "main" then size + 6 else size
			k.w = math.ceil(Ui.measure(k.text, k.size, k.style)) + (if k.kind == "main" then 52 else 38)
			all += k.w + gap
		end
		return all
	end
	local size = 26
	local all = width(size)
	while all > right - left and size > 20 do
		size -= 1
		all = width(size)
	end
	local spare = math.max(0, math.min(right - left - all, 70)) -- запас места — главной кнопке
	list[1].w += spare
	all += spare
	local x = math.max(left, math.min((W - all) / 2, right - all))
	local n = 0
	for _, k in list do
		local main = k.kind == "main"
		local h = if main then high else high - 14
		local y = H - foot - h
		local o: Ui.ButtonOptions = { name = k.name :: string, size = k.size :: number, icon = k.icon :: string, corner = true, under = main, paint = k.paint :: string?, tilt = if main then -1.2 else (if n % 2 == 1 then 1.4 else -1.1) }
		Ui.button(home, x, y, k.w, h, k.text, k.kind, k.act, o)
		n += 1
		for i = 1, if main then 2 else 0 do -- болельщики держат только главную, ринг остаётся виден
			Ui.fan(home, x + k.w * (if i == 1 then 0.2 else 0.8), H - foot - 14, 104, i)
		end
		x += k.w + gap
	end
	if pad then
		for name, key in { story = "X", queue = "Y" } :: { [string]: string } do -- кнопка геймпада на самой кнопке
			local b = home:FindFirstChild(name) :: GuiObject?
			if b then
				Ui.text(Ui.mark(b, -10, -12, 34, 34, "dot", C.light, { ZIndex = 5 }), 0, 0, 34, 34, key, 20, C.ink, "black", Ui.MIDDLE)
			end
		end
	end
end

local signs = ""
local function sign(): string
	local me = State.me
	local b = me.base
	local g = Guide.note()
	return table.concat({
		State.screen, me.gen, if me.lessons then 1 else 0, if me.train then me.train.till else 0, b.bank // math.max(1, b.cap // 40), b.compute, b.watts, b.power, b.heat, b.cool, me.rung, me.busy or "", me.fights, me.step, tostring(Guide.allows("duel")),
		if me.grudge then me.grudge.p else "", if State.yard then State.yard.phase else "", if State.yard and State.yard.tour then State.yard.tour.state else "", Round.call() or "", tostring((Round.may())), tostring((Round.slot() or {}).at), tostring(me.guest), if g then g.title .. (g.sub or "") .. tostring(g.k) else "", me.daily.gift,
	}, "|")
end
function Home.draw(force: boolean?)
	local on = State.screen == "base" or State.screen == "page"
	Ui.show("Base", State.screen == "base")
	if not on or not State.me then
		return
	end
	local s = sign()
	if s == signs and not force then
		return
	end
	signs = s
	Ui.clear(home)
	table.clear(ticks)
	local W, H = Ui.size()
	if Gain.shown < 0 then
		Gain.shown = State.me.tokens
	end
	local left = bench(H)
	if Guide.allows("train") then
		local x = generation()
		yard(x, W - 226)
	end
	grudge()
	note(W)
	keys(W, H, left)
	if Guide.allows("menu") then
		local gift = State.now() >= State.me.daily.gift
		if Guide.allows("shop") and next(State.me.goods or {}) ~= nil then
			local b = Ui.tap(home, W - 220, 5, 122, 60, "shop", "yellow", function()
				Home.open("shop")
			end, 1.2)
			local text = tr("Лавка")
			Ui.toy(b, 2, 0, 56, "chest")
			Ui.text(b, 58, 0, 62, 57, text, Ui.fit(text, 58, 24, "bold", 20), C.text, "bold")
		end
		local text = tr("Меню")
		local m = Ui.button(home, W - 92, 5, 82, 60, text, "plain", function()
			Home.open("menu")
		end, { name = "menu", size = Ui.fit(text, 66, 24, "bold", 20), tilt = -1.4 })
		if gift and Guide.allows("shop") then
			Ui.toy(m, 58, 36, 34, "gift").Name = "Dot"
		end
	end
end

function Home.step()
	for _, fn in ticks do
		fn()
	end
end

return Home
