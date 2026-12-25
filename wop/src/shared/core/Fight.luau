--!strict
-- Бой тактами: beat — что сейчас происходит, go — решения сторон и развязка. Зависит только от матча и решений: сервер и каждый клиент считают одно и то же.
-- События и поля — docs/EVENTS.md, правила — docs/FIGHT.md.
local Bot = require("./Bot")
local Clash = require("./Clash")
local Effect = require("./Effect")
local Cues = require("../data/Cues") :: { [string]: any }
local Habit = require("./Habit")
local Manner = require("./Manner")
local Mind = require("./Mind")
local N = require("../data/Numbers")
local Paces = require("../data/Paces") :: any
local Recipe = require("../Recipe")
local Rng = require("./Rng")
local State = require("./State")
local Tip = require("./Tip")
local Twist = require("./Twist")
local Types = require("../Types")

type Order = Types.Order
export type F = State.F
export type Who = State.Who
export type Reason = State.Reason
local Fight = {}

local function open(m: Types.Match, order: string): boolean
	return m.teach == nil or (m.teach :: any)[order] == true
end

function Fight.new(m: Types.Match): F
	local r = Rng.new((m.seed + m.round * 7919) % 4294967296)
	local function mk(i: number, x: Types.Recipe): Who
		local f = Recipe.build(x)
		local max = f.hp - (if x.ai == "gem" then N.ai.gemHp else 0)
		return {
			f = f, i = i, ai = x.ai, hp = max, max = max, meter = (if (x :: any).fresh then N.fresh else 0) + (if f.words <= 3 then N.short else 0), will = N.will,
			star = x.fav or f.star, mood = f.mood, el = f.element, adv = 0, last = {}, habit = { 0.35, 0.25, 0.1, 0.3 }, power = x.power or 1,
			shield = 0, grow = 1, quick = 1, help = 0, half = if x.ai == "gem" then N.ai.gemHalf else 0, green = 0, wall = false, plus = true,
			stars = false, clone = 0, cap = N.why.cap, legends = 0, lost = 0, dealt = 0, at = {}, skip = x.bot or x.ghost, lie = (x :: any).lie, lied = false, fake = false,
			habitKey = (x :: any).habit or Habit.of(x.nick, x.ai), wit = Habit.wit(x.nick), manner = {}, fell = false, tally = { idle = 0, tricked = 0, tired = 0, bored = 0, lost = { hit = 0, guard = 0, dodge = 0 } },
		}
	end
	local pace: any = Paces.by[(m :: any).pace or ""] or {}
	local F: F = {
		turn = pace.turn or 2, last = pace.last or N.last, late = pace.late or N.lateFrom, stake = pace.stake, turned = false,
		m = m, r = r, who = { mk(1, m.a), mk(2, m.b) }, why = {}, n = 0, clash = 0, kind = "clash", t = 0, tell = { "hit", "hit" }, ask = {}, draws = {},
		glitchDone = not open(m, "glitch"), twistDone = not (open(m, "patch") or open(m, "jail")), blind = false, mind = {}, ev = {}, past = {},
	}
	Effect.start(F)
	Twist.weigh(F)
	return F
end

-- замах: по характеру, а у новичка — только из открытых кнопок
local function tell(F: F, me: Who): Order
	local w: { [string]: number } = table.clone(me.f.lean :: any)
	local x = F.r()
	if F.m.teach then
		for _, o in State.ORDERS do
			-- бот новичка подставляется под открытые кнопки
			w[o] = if me.skip then (if open(F.m, N.counter[o]) then 1 else 0) elseif open(F.m, o) then 1 else 0
		end
		if open(F.m, "guard") and not open(F.m, "dodge") then
			-- первые бои: враг сначала подставляется под «Бей», потом явно бьёт, дальше бьёт чаще. Замах самого игрока ему не поможет: победу даёт кнопка
			if me.skip then
				w.hit, w.guard, w.dodge = if F.clash == 1 then 0 else 1, 0, if F.clash == 1 then 1 elseif F.clash == 2 then 0 else 0.4
			else
				w.hit, w.guard = if F.clash == 1 then 0 else 1, if F.clash == 1 then 1 else 0
			end
		end
	end
	x *= w.hit + w.guard + w.dodge
	for _, o in State.ORDERS do
		x -= w[o]
		if x < 0 then
			return o
		end
	end
	return "hit"
end

local function between(pair: { number }, x: number): number
	return pair[1] + (pair[2] - pair[1]) * math.clamp(x, 0, 1)
end

-- Обман бота решён до окна приказа, и его видно: перед ложным замахом боец делает своё (data/Cues). Примета говорит «сейчас совру», а каким обманом — решает привычка (core/Habit).
-- Изредка примета бывает и у честного замаха. Заметил простую манеру игрока (core/Manner) — бьёт её, это тоже обман и тоже с приметой.
local function cue(F: F, me: Who): string?
	me.fake, me.plan = false, nil
	local k = me.lie or 0
	if k <= 0 or not me.skip then
		return nil
	end
	local r = State.aside(F, 900 + me.i)
	local lies, seen, grown, kind, wit = r(), r(), r(), r(), r()
	local tell, L = F.tell[me.i], N.lie
	local high = (k - 0.48) / 0.52 -- 0 на восьмой ступени, 1 на последней
	local want: Order = tell
	local button, sure = Manner.next(F, F.who[3 - me.i])
	if k > 1 and r() < k - 1 then -- выше обычной лестницы: думает как сильный
		want = State.pick(r(), Mind.odds(F, me.i))
	elseif wit < between(L.wit, high) * me.wit * math.clamp((sure - 0.4) / 0.4, 0, 1) then
		want = N.counter[button] :: Order
	else
		local sly = Habit.sly(me)
		local own = if sly and grown < Habit.grown(me) then Habit.plan(F, me) else nil
		if lies < (if own then between(L.own, sly :: number) else L.rate * math.min(1, k / 0.4)) then
			local usual = not sly or kind < between(L.kind, sly * 1.25) -- изредка наоборот: в свой час простым, в чужой двойным
			want = if own then (if usual or own == Habit.lie(tell) then own else Habit.lie(tell)) else Habit.lie(tell, not usual)
		end
	end
	if want ~= tell then
		me.fake, me.plan = true, want
	end
	return if seen < (if me.fake then L.cue else between(L.slip, high * 1.25)) then (if Cues[me.mood] then me.mood else "calm") else nil
end

-- первый бой, первые стычки: сервер ждёт только верную кнопку
local function led(F: F): boolean
	return F.m.teach ~= nil and (F.m.teach :: any).led == true and F.clash <= N.led
end

local function clash(F: F): Types.Beat
	F.clash += 1
	if F.clash == F.turn then -- запомнить на случай сбоя «Время назад»
		F.save = {}
		for i, me in F.who do
			F.save[i] = { hp = me.hp, meter = me.meter, will = me.will, last = table.clone(me.last) }
		end
	elseif F.clash == F.turn + 3 then
		Twist.calm(F)
	end
	local tells: { Types.Tell }, long, mute = {}, 0, false
	for i, me in F.who do
		F.tell[i] = tell(F, me)
		local hide = false
		for _, g in State.glitches(F, me) do
			hide = hide or g.hide == true
			mute = mute or g.key == "loading" and State.phase(F) == 3
		end
		tells[i] = { order = if hide then nil else F.tell[i], will = me.will, star = me.star, lied = me.lied }
	end
	F.ask = tells
	for i, me in F.who do
		local sign = cue(F, me)
		tells[i].cue = if tells[i].order then sign else nil
	end
	Clash.jabs(F)
	for _, me in F.who do
		if me.meter >= 100 then
			long += if me.legends == 0 then N.legend.scene else N.legend.again
		end
	end
	local T = N.time
	local close = if mute then T.open elseif led(F) then T.open + T.led elseif F.m.teach then T.open + T.slow else T.close
	return { n = F.n, kind = "clash", dur = close + (T.clash - T.close) + long, open = T.open, close = close, tells = tells, bonus = (if F.clash >= F.late then N.late else 1) * (if F.clash == F.stake then 2 else 1), stake = if F.clash == F.stake then true else nil }
end

-- Следующий такт. Второе значение — события сближения (обычные удары), время от начала такта.
function Fight.beat(F: F): (Types.Beat, { Types.Event })
	F.ev = {}
	F.n += 1
	local T = N.time
	local b: any
	if F.win then
		F.kind = "over"
		b = { n = F.n, kind = "over", dur = T.over, open = 0, close = 0, tells = {}, bonus = 1 }
	elseif F.clash == F.turn and not F.glitchDone then
		F.glitchDone = true
		F.draws = (F.m :: any).force or Twist.draw(F, F.m.kind == "tour") -- force: сбой для проверок и обучения
		F.call = State.ORDERS[math.floor(F.r() * 3) + 1]
		if #F.draws > 0 then
			F.kind = "glitch"
			F.turned = true
			b = { n = F.n, kind = "glitch", dur = T.glitch, open = 0, close = T.glitch, tells = {}, bonus = 1, glitch = F.draws }
		else
			F.kind = "clash"
			b = clash(F)
		end
	elseif F.clash == F.turn + 1 and not F.twistDone then
		F.twistDone = true
		F.kind = "patch"
		F.turned = true
		b = { n = F.n, kind = "patch", dur = T.patch, open = 0, close = T.patch - 1.2, tells = {}, bonus = 1 }
	else
		F.kind = "clash"
		b = clash(F)
	end
	if F.n == 1 then
		b.pace, b.say = (F.m :: any).pace, Habit.say(F)
	end
	F.t += b.dur
	F.beat = b
	return b, F.ev
end

local function finish(F: F, t: number)
	local a, b = F.who[1], F.who[2]
	local by = "ko"
	if a.hp > 0 and b.hp > 0 then
		if F.clash < F.last or F.kind ~= "clash" then
			return
		end
		by = "time"
	end
	F.win = if a.hp ~= b.hp then (if a.hp > b.hp then 1 else 2) elseif a.dealt ~= b.dealt then (if a.dealt > b.dealt then 1 else 2) else F.m.seed % 2 + 1
	if by == "ko" then
		State.push(F, t, "ko", 3 - F.win :: number, {})
	end
	State.push(F, t + 0.3, "win", F.win :: number, { by = by, why = Fight.reason(F), tip = Tip.of(F, 3 - F.win :: number, by) })
end

-- Применить решения такта и вернуть развязку; время событий — от её начала.
function Fight.go(F: F, inputs: { Types.Input }): { Types.Event }
	F.ev = {}
	local list: { Types.Input } = {}
	for i = 1, 2 do
		local x: any = inputs[i] or {}
		if x.order and (N.beats[x.order] == nil or not F.who[i].skip and not open(F.m, x.order)) then
			x = table.clone(x)
			x.order = nil
		end
		list[i] = x
	end
	if F.win then
		return F.ev
	elseif F.kind == "clash" then
		Clash.go(F, list)
	elseif F.kind == "glitch" then
		Twist.glitch(F, list)
	elseif F.kind == "patch" then
		Twist.patches(F, list)
	end
	local at = {} -- при равном времени порядок как случилось
	for k, e in F.ev do
		at[e] = k
	end
	table.sort(F.ev, function(p: Types.Event, q: Types.Event)
		return if p.t ~= q.t then p.t < q.t else at[p] < at[q]
	end)
	local last = F.ev[#F.ev]
	finish(F, if last then last.t + 0.1 else 0)
	return F.ev
end

-- Какая кнопка бьёт видимый замах врага: её подсвечивают новичку. nil — не время, замах скрыт, кнопка закрыта или сбой не даёт так сделать.
function Fight.answer(F: F, who: number): Order?
	local seen = if F.kind == "clash" and not F.win and F.ask[3 - who] then F.ask[3 - who].order else nil
	if not seen then
		return nil
	end
	local me, want = F.who[who], N.counter[seen]
	for _, o in State.ORDERS do
		local real, k = Clash.plan(F, me, o)
		for _, g in State.glitches(F, me) do
			if g.swap and real ~= "guard" then -- «Маршрут перестроен»: кнопки поменялись
				real = if real == "hit" then "dodge" else "hit"
			end
		end
		if real == want and k > 0 and open(F.m, o) and not Clash.held(F, me, "cage") then
			return o
		end
	end
	return nil
end

-- То же, но с приметой: враг выдал обман — отвечать надо не на замах, а на то, что он сделает. Обычно это та же кнопка, что он показывает.
-- В час своей привычки он врёт иначе, и нужна другая: это знает идеальный чтец. naive — смотрит на одну примету
function Fight.read(F: F, who: number, naive: boolean?): Order?
	local foe = F.who[3 - who]
	local seen = F.kind == "clash" and F.ask[foe.i] or nil
	if not seen or not seen.order or not seen.cue then
		return Fight.answer(F, who)
	end
	local plan = if not naive and Habit.sly(foe) then Habit.plan(F, foe) else nil
	local want = if plan then N.counter[plan] :: Order else seen.order
	return if open(F.m, want) then want else Fight.answer(F, who)
end

-- Единственная кнопка, которую сейчас примет сервер: первые стычки первого боя. nil — годится любая открытая.
function Fight.must(F: F, who: number): Order?
	return if led(F) and not F.who[who].skip then Fight.answer(F, who) else nil
end

function Fight.bot(F: F, who: number, skill: number): Types.Input
	return Bot.input(F, who, skill)
end

-- главная причина победы для итога: причина перевеса, если она на стороне победителя
function Fight.reason(F: F): Reason?
	for _, w in F.why do
		if w.who == F.win then
			return w
		end
	end
	return nil
end

-- подписи на оживлении: не больше двух, только настоящий перевес
function Fight.signs(F: F): { Reason }
	local out = {}
	for _, w in F.why do
		if #out < 2 then
			table.insert(out, w)
		end
	end
	return out
end

return Fight
