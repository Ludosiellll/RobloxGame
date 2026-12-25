--!strict
-- Экран базы: токены снизу слева, поколение сверху, лавка и меню справа, записка на скотче, кнопки боя. Чисел не больше трёх.
local UserInputService = game:GetService("UserInputService")

local Gain = require("./Gain")
local Guide = require("./Guide")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Round = require("./Round")
local State = require("./State")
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
	local w = math.max(136, 50 + Ui.measure(Ui.num(me.tokens), 30, "black") + 14)
	local f = Ui.plate(home, 12, H - 70, w, 58)
	f.Name = "Bench"
	Ui.icon(f, 10, 14, 30, "token", State.color())
	Gain.wallets.base = Ui.text(f, 48, 0, w - 50, 58, Ui.num(math.max(0, Gain.shown)), 30, C.text, "black", { Name = "tokens" })
	Gain.goal = Vector2.new(36, H - 41)
	local y = H - 132
	if not me.guest and b.cap > 0 and b.bank >= b.cap * 0.12 and b.bank >= 20 then
		Ui.button(home, 12, y, 150, 54, tr("Забрать"), "plain", press("collect"), { icon = "bag", name = "collect" })
		y -= 60
	end
	if Home.ad then -- сказано всё сразу: что сделать и что за это будет
		local text = tr("Посмотри рекламу: +{n} к токенам", { n = Ui.num(Home.ad) })
		Ui.button(home, 12, y, 62 + Ui.measure(text, 20, "bold"), 54, text, "plain", function()
			Home.watch()
		end, { icon = "bag", name = "ad" })
		y -= 60
	end
	local bad = if b.watts > b.power then "power" elseif b.heat > b.cool then "cool" else nil
	if bad and not me.guest then
		local text = if bad == "power" then tr("Мало света") else tr("Жарко")
		local x = Ui.button(home, 12, y, 60 + Ui.measure(text, 20, "bold"), 54, text, "plain", function()
			local id = room(bad)
			Home.open(if id then "buy" else "floor", id)
		end, { icon = if bad == "power" then "power" else "heat", name = "warn" });
		(x:FindFirstChild(if bad == "power" then "icon-power" else "icon-heat", true) :: ImageLabel).ImageColor3 = C.bad
	end
	return 12 + w + 10
end

local function generation(): number
	-- сверху: поколение и полоса обучения. Нажал — страница обучения
	local me = State.me
	local x = Ui.top()
	local w = 244
	local ready = me.lessons ~= nil
	local b = Ui.make("TextButton", home, { Name = "train", Position = UDim2.fromOffset(x, 7), Size = UDim2.fromOffset(w, 49), Text = "", AutoButtonColor = false, BackgroundColor3 = if ready then State.color() else C.plate, BackgroundTransparency = if ready then 0 else Ui.CLEAR, round = 6 })
	b.Activated:Connect(function()
		State.play("tap")
		Home.open("train")
	end)
	if ready then
		Ui.icon(b, 12, 10, 28, "learn", C.ink)
		Ui.text(b, 50, 0, w - 54, 48, tr("Выбери урок"), 20, C.ink, "black", { Name = "gen" })
		return x + w
	end
	Ui.text(b, 12, 4, w - 100, 28, tr("Поколение {n}", { n = me.gen }), 20, C.text, "bold", { Name = "gen" })
	Ui.text(b, w - 102, 4, 92, 28, if me.train then tr("учится") else tr("начать"), 20, if me.train then C.dim else State.color(), "bold", Ui.RIGHT)
	local set = Ui.bar(b, 12, 35, w - 24, 6, State.color())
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
-- Идёт запись на турнир: плашка цветом фракции и крупное время. Не влезла в верхний ряд — встаёт под ним посередине.
local function signup(x: number, right: number, o: { name: string, icon: string, text: string, till: number, act: () -> () })
	local w, W = 286, Ui.size()
	local free = right - x - 20
	local at = if free >= 244 then x + 10 else math.max(12, (W - w) / 2)
	local y = if free >= 244 then 5 else 68
	w = if free >= 244 then math.min(w, free) else w
	local b = Ui.make("TextButton", home, { Name = o.name, Position = UDim2.fromOffset(at, y), Size = UDim2.fromOffset(w, 56), Text = "", AutoButtonColor = false, BackgroundColor3 = State.color(), round = 6 })
	Ui.icon(b, 12, 13, 30, o.icon, C.ink)
	local clock = Ui.text(b, w - 88, 0, 76, 56, "", 28, C.ink, "black", { TextXAlignment = Enum.TextXAlignment.Right, Name = "Time" })
	Ui.text(b, 52, 0, w - 132, 56, o.text, Ui.fit(o.text, w - 136, 24, "black", 20), C.ink, "black")
	table.insert(ticks, function()
		clock.Text = Ui.clock(o.till - State.now())
	end)
	b.Activated:Connect(function()
		State.play("tap")
		o.act()
	end)
	if rang ~= o.name then
		rang = o.name
		Ui.pop(b, 1.2)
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
	local w = tw + 60 + (if at then 58 else 0)
	if right - x < w + 16 then
		return -- тесно: вход есть на странице «С другом»
	end
	local b = Ui.make("TextButton", home, { Name = "rally", Position = UDim2.fromOffset(x + 8, 7), Size = UDim2.fromOffset(w, 48), Text = "", AutoButtonColor = false, BackgroundColor3 = C.plate, BackgroundTransparency = Ui.CLEAR, round = 6 })
	Ui.icon(b, 10, 11, 26, "pen", if can then State.color() else C.dim)
	Ui.text(b, 44, 0, tw + 4, 48, text, 20, if can then C.text else C.dim, "bold")
	if at then
		local clock = Ui.text(b, w - 68, 0, 58, 48, "", 20, C.dim, "bold", Ui.RIGHT)
		table.insert(ticks, function()
			clock.Text = Ui.clock(at - State.now())
		end)
	end
	b.Activated:Connect(function()
		State.play("tap")
		Round.plan()
	end)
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
	local b = Ui.make("TextButton", home, { Name = "yard", Position = UDim2.fromOffset(x + 8, 7), Size = UDim2.fromOffset(172, 48), Text = "", AutoButtonColor = false, BackgroundColor3 = C.plate, BackgroundTransparency = Ui.CLEAR, round = 6 })
	Ui.icon(b, 10, 11, 26, v[1], State.color())
	local text = if tour and tour.cup then tr("Кубок") else tr(v[2])
	Ui.text(b, 44, 0, 126, 48, text, Ui.fit(text, 122, 20, "bold", 20), C.text, "bold")
	b.Activated:Connect(function()
		State.play("tap")
		if y.phase == "night" then
			Home.open("dealer")
		elseif y.phase == "tour" then
			Home.open("tour")
		else
			State.go("join", y.phase)
		end
	end)
end

-- Записка на скотче: шаг обучения или ближайшая цель. Одна.
local function note(W: number)
	local n = Guide.note()
	if not n then
		return
	end
	local w = 256
	local lines = Ui.lines(n.title, 20, "bold", w - 58)
	local h = 22 + lines * 24 + (if n.sub then 20 else 0)
	local f = Ui.frame(home, W - w - 16, 68, w, h, C.paper, 2, { Name = "Paper", Rotation = 1.2 })
	Ui.frame(f, w / 2 - 34, -8, 68, 16, C.tape, 1, { Rotation = -3, BackgroundTransparency = 0.25, Name = "Tape" })
	local tick = Ui.frame(f, 14, 13, 20, 20, nil, 3)
	Ui.make("UIStroke", tick, { Color = C.ink, Thickness = 2 })
	Ui.text(f, 46, 10, w - 56, lines * 24 + 2, n.title, 20, C.ink, "bold", { TextWrapped = true, Name = "Goal" })
	if n.sub then
		Ui.note(f, 46, 12 + lines * 24, w - 52, n.sub, C.soft)
	end
	if n.k then
		local set, line = Ui.bar(f, 0, h - 4, w, 4, C.ink)
		line.BackgroundColor3 = C.ink
		set(n.k)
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
	local lines = Ui.lines(title, 20, "bold", w - 24)
	local f = Ui.plate(home, 12, 66, w, lines * 24 + 72)
	f.Name = "Grudge"
	Ui.text(f, 12, 6, w - 20, lines * 24 + 2, title, 20, C.text, "bold", { TextWrapped = true })
	Ui.button(f, 8, lines * 24 + 12, w - 16, 54, tr("Отбить"), "plain", press("revenge"), { icon = "cage", name = "revenge" })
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
		table.insert(list, { name = "queue", text = if on then tr("Ищу…") else tr("В бой"), kind = "plain", icon = "fight", style = "bold", act = press("queue", not on) })
	end
	if Guide.allows("friend") then
		table.insert(list, { name = "friends", text = tr("С другом"), kind = "plain", icon = "friend", style = "bold", act = function()
			Home.open("friends")
		end })
	end
	-- тесно (вырезы экрана, длинное число токенов) — кнопки остаются крупными, уходят значки
	local gap = 8
	local function width(icons: boolean): number
		local all = -gap
		for _, k in list do
			k.w = math.ceil(Ui.measure(k.text, 20, k.style) + (if icons then 34 else 0) + 24)
			all += k.w + gap
		end
		return all
	end
	local all = width(true)
	local icons = all <= right - left
	if not icons then
		all = width(false)
	end
	local spare = math.max(0, math.min(right - left - all, 60)) -- запас места — главной кнопке
	list[1].w += spare
	all += spare
	local x = math.max(left, math.min((W - all) / 2, right - all))
	for _, k in list do
		local o: Ui.ButtonOptions = { name = k.name :: string, size = 20 }
		if icons then
			o.icon = k.icon
		end
		Ui.button(home, x, H - 74, k.w, 66, k.text, k.kind, k.act, o)
		x += k.w + gap
	end
	if pad then
		for name, key in { story = "X", queue = "Y" } :: { [string]: string } do -- кнопка геймпада на самой кнопке
			local b = home:FindFirstChild(name) :: GuiObject?
			if b then
				Ui.text(Ui.frame(b, -7, -9, 26, 26, C.label, 7, { ZIndex = 5 }), 0, 0, 26, 26, key, 15, C.ink, "black", Ui.MIDDLE)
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
		yard(x, W - 208)
	end
	grudge()
	note(W)
	keys(W, H, left)
	if Guide.allows("menu") then
		local gift = State.now() >= State.me.daily.gift
		if Guide.allows("shop") and next(State.me.goods or {}) ~= nil then
			local b = Ui.button(home, W - 204, 7, 130, 50, "", "plain", function()
				Home.open("shop")
			end, { name = "shop" })
			local cap = b:FindFirstChild("Cap") :: Frame
			Ui.picture(cap, 3, 1, 44, "gold")
			Ui.text(cap, 50, 0, 78, 47, tr("Лавка"), 20, C.text, "bold")
		end
		local m = Ui.button(home, W - 66, 7, 54, 50, "", "plain", function()
			Home.open("menu")
		end, { icon = "menu", name = "menu", size = 22 })
		if gift and Guide.allows("shop") then
			Ui.frame(m, 42, -4, 15, 15, State.color(), 8, { Name = "Dot" })
		end
	end
end

function Home.step()
	for _, fn in ticks do
		fn()
	end
end

return Home
