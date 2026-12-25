--!strict
-- Первые минуты: одна строка на записке и стрелка к цели. Шаг не запоминаем, а выводим из того, что у игрока уже есть.
local Climb = require("@game/ReplicatedStorage/Shared/core/Climb")
local Economy = require("@game/ReplicatedStorage/Shared/core/Economy")
local Players = game:GetService("Players")

local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware") :: any
local Marks = require("@game/ReplicatedStorage/Shared/data/Marks")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local State = require("./State")
local Ui = require("./Ui")

local tr = State.tr
export type Note = { title: string, sub: string?, k: number?, act: (() -> ())? }
-- world — точка в мире, ui — имя кнопки на экране базы
export type Step = { key: string, title: string, sub: string?, world: (() -> Vector3?)?, ui: string? }

local Guide = {}
Guide.box = nil :: Vector3? -- где лежит неоткрытая коробка (ставит Base)
Guide.coming = 0 -- сколько коробок ещё в воздухе
Guide.meet = 0 -- летит первый компьютер: он встанет сам
Guide.first = function() end -- ставит Main: купить первый компьютер
Guide.open = function(_name: string, _arg: any?) end -- ставит Main: страница базы
Guide.story = function() end

local function spot(at: CFrame, up: number): () -> Vector3?
	return function()
		return if State.mine then (Places.plot(State.mine) * at * CFrame.new(0, up, 0)).Position else nil
	end
end

-- Порядок важен: берём первый подходящий. n уходит на сервер (step) для подсчёта, где бросают играть.
local CHEAP = math.huge -- самый дешёвый компьютер
for _, it in Hardware.list do
	CHEAP = if it.kind == "compute" then math.min(CHEAP, it.price) else CHEAP
end
type Rule = { n: number, key: string, when: (me: any, box: boolean) -> boolean, title: string, sub: string?, world: (() -> Vector3?)?, ui: string?, act: (() -> ())? }
local RULES: { Rule } = {
	{ n = 1, key = "pick", title = "Вставь ИИ в компьютер", when = function(me)
		return me.ai == nil
	end },
	{ n = 2, key = "word", title = "Напиши, кого создать", ui = "story", when = function(me)
		return me.fights == 0
	end },
	{ n = 4, key = "meet", title = "Компьютер уже летит", when = function()
		return Guide.meet > 0
	end },
	{ n = 4, key = "box", title = "Открой коробку", world = function()
		return Guide.box
	end, when = function(_, box)
		return box or Guide.coming > 0
	end },
	{ n = 2, key = "earn", title = "Заработай на компьютер", sub = "токены дают за бой", ui = "story", when = function(me)
		return me.gen <= 2 and next(me.base.slots) == nil and me.tokens < CHEAP -- проиграл первый бой
	end },
	{ n = 3, key = "buy", title = "Поставь первый компьютер", sub = "нажми, и он прилетит", act = function()
		Guide.first()
	end, world = spot(Places.slot(1, "compute", 1), 3.4), when = function(me)
		return me.gen <= 2 and next(me.base.slots) == nil
	end },
	{ n = 7, key = "lesson", title = "Выбери урок", ui = "train", when = function(me)
		return me.gen <= 3 and me.lessons ~= nil
	end },
	{ n = 5, key = "train", title = "Начни обучение", sub = "у компьютера на верстаке", act = function()
		Guide.open("train")
	end, world = spot(Places.desk(), 5), when = function(me)
		return me.gen == 1 and me.train == nil and me.lessons == nil
	end },
	{ n = 6, key = "walk", title = "Сходи на площадку", sub = "ИИ доучится и без тебя", world = function()
		return Vector3.new(0, 7, 0)
	end, when = function(me)
		return me.gen == 1 and me.train ~= nil
	end },
	{ n = 8, key = "again", title = "Выиграй ещё один бой", ui = "story", when = function(me)
		return me.gen == 2 and me.wins < 3
	end },
	{ n = 9, key = "duel", title = "Сразись с человеком", ui = "queue", when = function(me)
		return me.gen >= 2 and me.gen <= 4 and me.step < 10
	end },
}
Guide.rules = RULES
function Guide.current(me: any, box: boolean): Rule?
	for _, r in RULES do
		if me.guest and r.world and r.key ~= "walk" then
			continue -- базы нет: ставить и открывать негде
		elseif r.when(me, box) then
			return r
		end
	end
	return nil
end

Guide.WAIT = 120 -- столько секунд после первого боя кнопка «В бой» ждёт покупки
Guide.late = function() end -- ставит Main: пересчитать экран
local fought: number? = nil -- когда увидели, что первый бой сыгран
local shut = false -- кнопка «В бой» была закрыта: первое появление заметно
local winks, wink = 0, 0
-- Что уже открыто новичку: по одному новому за раз.
local OPEN: { [string]: (any) -> boolean } = {
	menu = function(me)
		return me.fights > 0
	end,
	train = function(me)
		return me.train ~= nil or me.lessons ~= nil or me.gen > 1 -- до первого обучения зовёт записка
	end,
	friend = function(me)
		return me.train ~= nil or me.gen > 1 -- пока база не собрана, звать некуда
	end,
	shop = function(me)
		return me.gen > 1
	end,
	duel = function(me)
		-- server/Queue пускает после первого боя; кнопка — когда ИИ впервые учится. Компьютер не покупают — после второго боя или через две минуты
		return me.fights > 0 and (me.train ~= nil or me.gen > 1 or me.fights > 1 or fought ~= nil and State.now() - fought >= Guide.WAIT)
	end,
}
function Guide.allows(what: string): boolean
	local me = State.me
	return me ~= nil and OPEN[what](me)
end

----------------------------------------------------------------------- записка
-- Ближайшая большая веха: за неё не платят, поэтому она важнее долгой копилки.
function Guide.mark(me: any): Note?
	for _, m in Marks.list do
		if me.marks and not me.marks.have[m.key] then
			return { title = tr(m.name), sub = tr("Ещё обучений: {n}", { n = m.need - me.marks.n }), k = me.marks.n / m.need, act = function()
				Guide.open("marks")
			end }
		end
	end
	return nil
end
-- Ближайшая цель взрослого игрока: сервер прислал свою — берём её, иначе считаем сами.
local function goal(): Note
	local me = State.me
	for _, g in me.goals or {} do
		if not g.done and (g.key ~= "night" or me.gen >= 4) then
			return { title = tr(g.text) }
		end
	end
	if me.wake then
		return { title = tr("Проверь «{w}» в бою", { w = me.wake }), sub = tr("ИИ выучила его за ночь"), act = Guide.story }
	elseif me.lessons then
		return { title = tr("Выбери урок"), act = function()
			Guide.open("train")
		end }
	elseif not me.train then
		return { title = tr("Учи ИИ дальше"), act = function()
			Guide.open("train")
		end }
	elseif me.nightPick then
		return { title = tr("ИИ просит слово на ночь"), act = function()
			Guide.open("night")
		end }
	end
	-- на что копим: самое дешёвое железо для пустого места
	for _, id in Places.slots(me.base.floors) do
		local s = Places.parse(id)
		if s and s.kind == "compute" and not me.base.slots[id] then
			for _, it in Hardware.list do
				if it.kind == "compute" and it.tier >= me.base.floors then
					if it.price > me.tokens then
						return { title = tr("Накопи на: {name}", { name = tr(it.name) }), k = me.tokens / it.price }
					end
					return { title = tr("Поставь: {name}", { name = tr(it.name) }), act = function()
						Guide.open("buy", id)
					end }
				end
			end
		end
	end
	-- железо стоит везде — ближайшая пристройка
	local r = Economy.nextRoom(me.base.rooms or {}, me.base.floors)
	if r then
		local poor = r.price > me.tokens
		local m = if poor and me.base.floors >= 5 then Guide.mark(me) else nil
		if m then
			return m
		end
		return { title = if poor then tr("Накопи на: {name}", { name = tr(r.name) }) else tr("Построй: {name}", { name = tr(r.name) }), k = if poor then me.tokens / r.price else nil, act = function()
			Guide.open("rooms")
		end }
	end
	if me.rung >= Climb.LAST then
		return { title = tr("Побей свой рекорд"), act = function()
			Guide.open("endless")
		end }
	end
	return { title = tr("Победи: {name}", { name = tr(Climb.at(me.models or 0, me.rung).foe.nick) }), act = function()
		Guide.story()
	end }
end
function Guide.note(): Note?
	local me = State.me
	if not me or not me.ai then
		return nil
	end
	local r = Guide.current(me, Guide.box ~= nil)
	if r then
		return { title = tr(r.title), sub = if r.sub then tr(r.sub) else nil, act = r.act }
	end
	if me.guest then
		return { title = tr("Свободных баз пока нет"), sub = tr("нажми: что можно сейчас"), act = function()
			Guide.open("guest")
		end }
	end
	return goal()
end

------------------------------------------------------------------------ стрелка
local anchor: Part, from: Attachment, beam: Beam, sign: BillboardGui, arrow: ImageLabel
local finger: ImageLabel? = nil
local function build()
	anchor = Instance.new("Part")
	anchor.Name, anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = "GuideGoal", true, false, false, false
	anchor.Size, anchor.Transparency = Vector3.one, 1
	local to = Instance.new("Attachment")
	to.Parent = anchor
	from = Instance.new("Attachment")
	from.Name = "GuideFrom"
	beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = from, to
	beam.Width0, beam.Width1, beam.FaceCamera, beam.LightEmission, beam.LightInfluence = 0.35, 0.9, true, 0, 0
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.35), NumberSequenceKeypoint.new(1, 0.1) })
	beam.Segments = 1
	beam.Parent = anchor
	sign = Ui.make("BillboardGui", anchor, { Name = "GuideArrow", Size = UDim2.fromOffset(52, 52), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 400 })
	arrow = Ui.icon(sign, 0, 0, 52, "down", State.color())
	arrow.Size = UDim2.fromScale(1, 1)
	anchor.Parent = workspace
end

-- Кнопка «В бой» появилась впервые: три толчка и звук, один раз.
local function duel(dt: number)
	local me = State.me
	if not me then
		return
	end
	fought = fought or (if me.fights > 0 then State.now() else nil)
	local on = Guide.allows("duel")
	if not on then
		shut = true
	elseif shut and State.screen == "base" then
		shut, winks, wink = false, 3, 0.4
		Guide.late()
	end
	if winks > 0 then
		wink -= dt
		local b = Ui.layer("Base", 5):FindFirstChild("queue", true) :: GuiObject?
		if wink <= 0 and b then
			State.play("chime", 1 + (3 - winks) * 0.12, if winks == 3 then 1 else 0.4)
			Ui.pop(b, 1.22)
			winks, wink = winks - 1, 0.7
		end
	end
end

local told = 0
local clock = 0
function Guide.step(dt: number)
	clock += dt
	duel(dt)
	local me = State.me
	local r = if me and State.screen == "base" then Guide.current(me, Guide.box ~= nil) else nil
	if r and r.n > math.max(told, me.step) then
		told = r.n
		State.go("step", r.n)
	end
	local goal = if r and r.world then r.world() else nil
	local c = Players.LocalPlayer.Character
	local root = c and c.PrimaryPart
	if goal and not anchor then
		build()
	end
	if anchor then
		local near = goal and root and (root.Position - goal).Magnitude or 0
		sign.Enabled = goal ~= nil
		beam.Enabled = goal ~= nil and root ~= nil and near > 9
		if goal then
			anchor.CFrame = CFrame.new(goal + Vector3.new(0, 1.4 + math.abs(math.sin(clock * 3.6)) * 0.9, 0))
			arrow.ImageColor3 = State.color()
			beam.Color = ColorSequence.new(State.color())
			if root and from.Parent ~= root then
				from.Parent = root
			end
			if r and r.key == "walk" and near < 34 and near > 0 then
				-- дошёл: дальше смотрит бой соседей
				sign.Enabled, beam.Enabled = false, false
			end
		end
	end
	-- палец над кнопкой экрана
	local layer = Ui.layer("Base", 5)
	local button = if r and r.ui then (layer:FindFirstChild(r.ui, true) :: GuiObject?) else nil
	if button and not finger then
		local o = Ui.icon(layer, 0, 0, 38, "down", State.color())
		o.ZIndex = 5
		finger = o
	end
	if finger then
		finger.Visible = button ~= nil
		if button then
			finger.ImageColor3 = State.color()
			local k = Ui.unit()
			local at, size = button.AbsolutePosition - layer.AbsolutePosition, button.AbsoluteSize
			local below = at.Y < 80
			local y = if below then at.Y / k + size.Y / k + 6 + math.abs(math.sin(clock * 4)) * 8 else at.Y / k - 46 - math.abs(math.sin(clock * 4)) * 8
			finger.Rotation = if below then 180 else 0
			finger.Position = UDim2.fromOffset((at.X + size.X / 2) / k - 19, y)
		end
	end
end

return Guide
