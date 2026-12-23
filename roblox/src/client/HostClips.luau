--!strict
-- Какой клип морж играет сейчас и с какого мига. Только решение: само движение у WalrusRig, места у HostModel.
-- Сервер говорит действие и время, здесь — чем его показать. Нет клипа или действие незнакомо — nil: ходьба и покой.

export type Attack = { kind: string, start: number, hit: number, seq: number }
export type Scene = {
	now: number, -- часы сервера, на них же все времена ниже
	act: string,
	start: number,
	finish: number?,
	chore: string?,
	why: string?, -- отчего оглушён
	target: boolean?, -- смотрит на человека, а не по сторонам
	attack: Attack?,
	speed: number,
	depth: number, -- вода над полом под ним
	slip: boolean,
	seat: number, -- 0 на ногах, 1 в кресле
	side: number?, -- куда поворачивается сначала: 1 влево, −1 вправо, nil — ещё не видно
	reach: number?, -- через сколько секунд дотянется до человека или до полки
	took: number?, -- когда в последний раз забрал вещь
	put: number?, -- когда поставил
	asked: number?, -- когда попросил подать мелочь к этому делу
}
export type Choice = {
	name: string,
	start: number,
	hit: number?,
	finish: number?,
	fade: number?,
	loop: boolean?,
	rate: number?, -- скорость цикла
	gait: boolean?, -- в ногу с ходьбой
	stay: boolean?, -- доиграл — держит последнюю позу, пока не скажут другое
	upper: boolean?, -- только выше пояса, ноги идут сами
	path: { { number } }?, -- { время, секунда клипа }: когда свой график, а не ровный ход
}
export type Clips = {
	has: (name: string) -> boolean,
	act: string,
	start: number,
	full: boolean, -- был в кресле целиком
	sat: boolean, -- уже сидел, когда началось это действие
	rose: number,
	side: number?,
	nod: number?, -- с какого мига кивает
	bend: number?, -- с какого мига нагибается за вещью
	lay: number?, -- с какого ставит её на место
	attack: Attack?,
	fromWater: boolean,
	mode: string?,
	modeAt: number,
}

local HostClips = {}

local SIT = 1 -- столько садится и столько же встаёт
local HOP = 0.78 -- сервер сажает за 0,7 с, рисуем чуть позади
local SURGE = { special = 0.4, attack = 0.5 } :: { [string]: number } -- с плаву сначала поднимается из воды
local RING = 1.6 -- после плюха клип ещё столько встаёт
local CHASE = 0.5 -- в погоне за ванной удар отыгрывает быстрее: она не ждёт
local SMILE = 2.5 -- столько улыбается, когда поверил
local BEND = 0.62 -- за столько до хвата начинает нагибаться
local LAY = 0.55 -- и за столько — ставить
local FIST = 5
local ASK = 2 -- столько просит через плечо, дело в это время ждёт
local WAVES = 9.6 -- машет вслед два раза

local clamp = math.clamp

local CHORES: { [string]: boolean } = { tea = true, soup = true, telescope = true, clock = true, bed = true, accordion = true }
-- Действие → клип, когда думать не о чем.
local PLAIN: { [string]: string } = {
	greet = "greet",
	search = "search",
	hiccup = "hiccup",
	rage = "rage",
	gulp = "gulp",
	miss = "miss",
	farewell = "farewell",
	wave = "wave",
}
local FADES: { [string]: number } = {
	sneeze = 0.03, -- вдох кончается той же позой
	yawn = 0.1,
	sip = 0.2,
	accordion = 0.22,
	standup = 0.08,
	stare = 0.12,
	hiccup = 0.12,
	ram_ready = 0.25,
	ram = 0.15,
	ram_stun = 0.06, -- прячется в брызгах
	gulp = 0.25,
	special = 0.25,
	attack = 0.25,
	surge = 0.15,
	slip_chase = 0.3,
	swim = 0.4,
	wade = 0.3,
	reel = 0.2,
	rope_cut = 0.15,
	greet = 0.3,
	look = 0.3,
	lookR = 0.3,
	grab_miss = 0.28,
	thanks = 0.2,
	ask = 0.25,
}

function HostClips.new(has: (string) -> boolean): Clips
	return {
		has = has,
		act = "",
		start = 0,
		full = false,
		sat = false,
		rose = -math.huge,
		fromWater = false,
		modeAt = -math.huge,
	}
end

local function sits(s: Scene): boolean
	return s.act == "sip" or s.act == "yawn" or (s.act == "chore" and s.chore == "accordion")
end

local function plain(s: Scene, name: string): Choice
	return { name = name, start = s.start, finish = s.finish }
end

-- По воде: бежит, раздвигает её грудью, ползёт на брюхе или плывёт.
local function water(self: Clips, s: Scene): Choice?
	local was = self.mode
	local mode: string? = nil
	if s.slip then
		mode = "slip_chase"
	elseif s.depth > (if was then 1 else 1.4) then
		local fast = s.speed > (if was == "wade" then 16.5 else 13.5)
		if s.depth < (if was == "wade" then 5.6 else 5) and not fast then
			-- по пояс и стоит: ноги на полу, грести незачем
			mode = if s.speed > 1.5 then "wade" else nil
		else
			mode = if s.depth < (if was == "slip_chase" then 3.5 else 3) then "slip_chase" else "swim"
		end
	end
	if mode ~= was then
		if was and mode and s.now - self.modeAt < 0.6 then
			mode = was
		else
			self.mode, self.modeAt = mode, s.now
		end
	end
	if not mode then
		return nil
	end
	local rate = if mode == "wade" then clamp(s.speed / 11.5, 0.35, 1.5) elseif mode == "swim" then clamp(s.speed / 20, 0.4, 1.4) else clamp(s.speed / 14, 0.5, 1.6)
	return { name = mode, start = self.modeAt, loop = true, rate = rate }
end

-- Удар: замах, сам удар в срок и что от него осталось после.
local function blow(self: Clips, s: Scene): Choice?
	local a = self.attack
	if not a then
		return nil
	end
	local after = s.now - a.hit
	local going = s.act == a.kind
	if s.act == "swim" then
		going = after < CHASE
	elseif a.kind == "slam" and (s.act == "idle" or s.act == "miss") then
		going = after < RING
	end
	if not going then
		return nil
	end
	if a.kind == "ram" then
		if after < 0 then
			return { name = "ram_ready", start = a.start, hit = a.hit, stay = true } -- за ударом сразу бросок, уступать нечему
		end
		return { name = "ram", start = a.hit, loop = true }
	end
	local name = if a.kind == "slam" then "special" else "attack"
	local from = a.start
	if self.fromWater and self.has("surge") then
		if s.now < a.start + SURGE[name] then
			return { name = "surge", start = a.start, stay = true }
		end
		from += SURGE[name]
	end
	return { name = name, start = from, hit = a.hit }
end

-- В кресле и из кресла. Второе значение — играет ли он сидя то, что в клипе делает стоя.
local function chair(self: Clips, s: Scene): (Choice?, boolean)
	if sits(s) then
		local from = s.start
		if not self.sat then
			if s.now < from + SIT then
				return { name = "sitdown", start = from, hit = from + HOP, stay = true }, false
			end
			from += SIT
		end
		local name = if s.act == "chore" then "accordion" else s.act
		return { name = name, start = from, finish = s.finish, stay = true }, false
	end
	if self.sat and s.seat > 0.5 and (s.act == "inhale" or s.act == "sneeze") then
		return { name = "sitdown", start = s.start, stay = true, path = { { s.start, 1 }, { s.start + 1, 1 } } }, true
	end
	if s.now < self.rose + SIT * 0.95 then
		return { name = "standup", start = self.rose, stay = true }, false
	end
	return nil, false
end

local function glance(self: Clips, s: Scene): Choice?
	if s.target then
		return nil
	end
	local late = s.now - s.start
	self.side = self.side or s.side or (if late > 0.8 then 1 else nil)
	if not self.side then
		return nil
	end
	local name = if self.side < 0 then "lookR" else "look"
	local a = s.start
	local span = (s.finish or a + 3) - a
	return { name = name, start = a, finish = s.finish, path = { { a, 0 }, { a + 0.1 * span, 0.3 }, { a + 0.4 * span, 1.1 }, { a + 0.67 * span, 1.75 }, { a + 0.94 * span, 2.4 }, { a + span + 0.3, 2.95 } } }
end

local function body(self: Clips, s: Scene): Choice?
	local act = s.act
	local hit = blow(self, s)
	if hit then
		return hit
	end
	if act == "chore" then
		return if s.chore and CHORES[s.chore] then plain(s, s.chore) else nil
	elseif act == "look" then
		return glance(self, s)
	elseif act == "stare" then
		-- срок появился: если долгий, то поверил и кивает, короткий — потерял из виду
		local left = if s.finish then s.finish - s.now else 0
		if s.finish and not self.nod and left > SMILE - 0.8 and left <= SMILE + 0.1 then
			self.nod = s.finish - SMILE
		end
		if self.nod then
			return { name = "nod", start = self.nod }
		end
		return { name = "stare", start = s.start, finish = s.finish }
	elseif act == "thanks" then
		return { name = if self.has("thanks") then "thanks" else "nod", start = s.start }
	elseif act == "inhale" or act == "sneeze" then
		return { name = act, start = s.start, finish = if act == "inhale" then s.finish else nil, stay = act == "inhale" }
	elseif act == "reel" then
		return { name = "reel", start = s.start, loop = true }
	elseif act == "stun" then
		return { name = if s.why == "rope" then "rope_cut" else "ram_stun", start = s.start }
	elseif act == "grabmiss" then
		-- не достал, посмотрел в пустой кулак — и машет вслед
		if s.now < s.start + FIST then
			return { name = "grab_miss", start = s.start }
		end
		return { name = "wave", start = s.start + FIST, finish = s.start + FIST + WAVES }
	elseif PLAIN[act] then
		local own = act == "greet" or act == "search" or act == "wave"
		return { name = PLAIN[act], start = s.start, finish = if own then s.finish else nil }
	end
	return water(self, s)
end

-- Руки с вещью: вынимает, несёт, ставит. Ноги в это время идут.
local function hands(self: Clips, s: Scene): Choice?
	local reach = if s.reach then math.max(s.reach, 0.03) else nil
	if s.act == "take" and reach and reach < BEND then
		self.bend = self.bend or s.now
		return { name = "take", start = self.bend :: number, hit = s.now + reach, upper = true }
	elseif s.took and s.now < s.took + 0.95 then
		return { name = "take", start = self.bend or s.took - 0.3, hit = s.took, upper = true }
	end
	if s.act == "putback" then
		self.bend = nil
		if reach and reach < LAY then
			self.lay = self.lay or s.now
			return { name = "putback", start = self.lay :: number, hit = s.now + reach, upper = true }
		end
		return { name = "carryback", start = s.start, gait = true, loop = true, upper = true }
	elseif s.put and s.now < s.put + 0.5 then
		return { name = "putback", start = self.lay or s.put - 0.3, hit = s.put, upper = true }
	end
	self.lay = nil
	if s.act == "chore" and s.asked and s.now < s.asked + ASK then
		return { name = "ask", start = s.asked, upper = true }
	end
	return nil
end

local function finished(self: Clips, choice: Choice?): Choice?
	if not choice or not self.has(choice.name) then
		return nil
	end
	choice.fade = choice.fade or FADES[choice.name]
	return choice
end

-- Первый ответ — всё тело, второй — только руки поверх шага.
function HostClips.choose(self: Clips, s: Scene): (Choice?, Choice?)
	if s.act ~= self.act or s.start ~= self.start then
		if self.full and not sits(s) and s.act ~= "inhale" and s.act ~= "sneeze" then
			self.rose = s.start
		end
		self.act, self.start = s.act, s.start
		self.sat = self.full or s.seat > 0.9
		self.side, self.nod = nil, nil
		if s.act == "take" then
			self.bend = nil
		elseif s.act == "putback" then
			self.lay = nil
		end
	end
	self.full = s.seat > 0.9 or (self.full and s.seat > 0.1)
	local a = s.attack
	if a and (not self.attack or a.seq ~= (self.attack :: Attack).seq) then
		self.attack = a
		self.fromWater = s.depth > 2.2
	end
	local full, sitting = chair(self, s)
	if sitting then
		return finished(self, full), finished(self, { name = s.act, start = s.start, finish = s.finish, upper = true, stay = true })
	end
	return finished(self, full or body(self, s)), finished(self, hands(self, s))
end

return HostClips
