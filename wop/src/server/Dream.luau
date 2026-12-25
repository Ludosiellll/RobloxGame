--!strict
-- Лепка бойцов: по паспорту (core/Passport) модель делает Roblox. Заказ уходит, как только игрок сдал промпт. Договор — docs/DREAM.md, письма экрану — docs/SERVER.md.
-- Любая беда — отказ, предел, долгий ответ — тихо: на ринг выходит запасное тело, игрок ошибки не видит.
-- На настоящем сервере ответ идёт 15–45 секунд, повтор той же фразы 2–5; понимает только английский, больше восьми частей не берёт.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lang = require("@game/ReplicatedStorage/Shared/core/Lang")
local Lexicon = require("@game/ReplicatedStorage/Shared/core/Lexicon") :: any
local Passport = require("@game/ReplicatedStorage/Shared/core/Passport")
local Scene = require("@game/ReplicatedStorage/Shared/core/Scene")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")

local Actions = require("./Actions")
local Mold = require("./Mold")
local Seat = require("./Seat")
local Store = require("./Store")

local Dream = {}
Dream.RATE, Dream.SPARE = 8, 4 -- заказов в минуту с одного сервера (Roblox даёт около десяти на всю игру, с онлайном больше); из них SPARE держим для живых
Dream.EACH = 3 -- заказов в минуту у одного игрока
Dream.REST = 20 -- сказали «предел» — столько секунд не просим
Dream.SLOW = 60 -- дольше ответа не ждём
Dream.STALE = 60 -- простоял в очереди столько — бой давно кончился
Dream.KEEP = 30 -- моделей в памяти
Dream.BIRTH, Dream.GROW = 30, 3 -- сколько тянется рождение; сколько от появления до первого такта
Dream.SOON = 8 -- очередь дойдёт быстрее — ждать стоит
Dream.THINK = 1.5 -- столько ждём уточнения от TextGenerator
Dream.BOT = 3 -- поколение ИИ у ботов и записей
Dream.LAST = 5 -- бойцов в сохранении
Dream.REPORTS, Dream.HIDE = 3, 3 -- жалоб в час от игрока; сколько разных людей прячут бойца для всех

type Passport = Passport.Passport
-- rank: 0 — игрок сдал промпт, 1 — его боец с прошлого раза, 2 — бот или запись
type Job = { key: string, p: Passport, level: number, state: "queue" | "busy" | "ready", rank: number, by: { [Player]: boolean }, born: number, used: number, again: boolean, model: Model? }
type Known = { p: Passport, busy: boolean, smart: boolean, asked: boolean } -- busy: паспорт уточняется; smart: уточнён; asked: уже спрашивали
type Saved = { t: string, level: number, key: string, kind: string, way: string, face: string, power: string, size: string, form: string? } -- form — только у уточнённых: остальные Passport соберёт заново

local jobs: { [string]: Job } = {}
local line: { Job } = {}
local known: { [string]: Known }, knownCount = {}, 0
local bad: { [string]: boolean } = {} -- отказано или спрятано жалобами — до конца сессии
local spent: { number } = {} -- когда заказывали за последнюю минуту
local asks: { [number]: { number } } = {} -- то же по игрокам
local rest = 0
local hidden: { [number]: { [string]: boolean } } = {} -- кто на какого бойца пожаловался
local votes: { [string]: number } = {}
local sent: { [number]: { number } } = {} -- когда жаловался
local folder: Folder
local service: any, writer: TextGenerator?

local RULE = ([[Players of a cartoon fighting game describe a fighter. Turn the idea into one fighter a sculptor can make.
Answer with one line and nothing else:
FIGHTER: look | kind | way | face | power
look: 4 to 14 plain English words, one solid character or object with its colors. No names, brands or known characters: describe their look instead. A person stays a person, an animal stays an animal. If the idea is a feeling, event or nonsense, choose one object that shows it.
kind: person, beast (four legs), winged (wings and two legs), car (four wheels), thing (one object).
way: WAYS.
face: FACES.
power: POWERS.
Examples:
taxes -> FIGHTER: angry tall stack of white tax papers with a red clip | thing | goof | rage | smash
lag -> FIGHTER: grey wifi router with a brown snail shell and long antennas | thing | coward | spooky | lightning
my math teacher -> FIGHTER: strict lady with grey hair bun, round glasses and green cardigan | person | royal | grim | sound]]):gsub("%u+", { WAYS = table.concat(Passport.WAYS, ", "), FACES = table.concat(Passport.FACES, ", "), POWERS = table.concat(Passport.POWERS, ", ") })

local function recent(list: { number }, span: number): { number }
	while list[1] and os.clock() - list[1] >= span do
		table.remove(list, 1)
	end
	return list
end

------------------------------------------------------------------------------- паспорт

local function levelOf(player: Player?): number
	local p = if player then Store.get(player) else nil
	return if p then math.clamp(p.gen, 1, 10) else Dream.BOT
end
local function id(text: string, level: number): string
	return `{level} {text}`
end
local function learn(text: string, level: number): Known
	local key = id(text, level)
	local k = known[key]
	if not k then
		if knownCount >= 400 then
			known, knownCount = {}, 0
		end
		k = { p = Passport.make(text, level), busy = false, smart = false, asked = false }
		known[key], knownCount = k, knownCount + 1
	end
	return k
end

local KINDS = { "person", "beast", "winged", "car", "thing" }
local function pick(list: { string }, word: string?, other: string): string
	return if word and table.find(list, word) then word else other
end
-- Назван ли предмет, который можно вылепить; «налоги», «страх понедельника» и незнакомое слово — нет.
local function solid(text: string): boolean
	local head = Scene.read(Text.tokens(text)).head
	local w = if head then Lang.word(head.head) else nil
	return head ~= nil and not (w and w.kind == "idea")
end
local function vague(text: string, p: Passport): boolean
	return not p.hero and (not p.sure or p.kind == "thing" and not solid(text))
end
-- Ответ службы → паспорт. Описание снова идёт через Passport: он знает чужих героев и заменит имя своими словами, он же решает вид.
function Dream.read(answer: any, p: Passport, level: number): Passport?
	local row: string? = if type(answer) == "string" then (answer :: string):match("FIGHTER:%s*([^\r\n]+)") else nil
	if not row or row:find("[\128-\255]") then
		return nil
	end
	local parts: { string } = {}
	for x in (row .. "|"):gmatch("([^|]*)|") do
		table.insert(parts, Text.trim(x:lower()))
	end
	if #parts == 1 then -- путает черты с запятыми: «…, person, guard, grim, smash»
		local list = parts[1]:split(",")
		for i, words in { Passport.POWERS, Passport.FACES, Passport.WAYS, KINDS } do
			local last = Text.trim(list[#list])
			if #list > 1 and table.find(words, last) then
				parts[6 - i] = last
				table.remove(list)
			end
		end
		parts[1] = table.concat(list, ",")
	end
	local look = Text.trim((parts[1]:gsub("[^%w%s%-',]", " "):gsub("%s+", " ")))
	if #look < 3 or #look > 160 or not look:find("%a%a") then
		return nil
	end
	local out = Passport.make(look, level)
	if not out.sure then
		return nil
	end
	out.way, out.face, out.power = pick(Passport.WAYS, parts[3], p.way), pick(Passport.FACES, parts[4], p.face), pick(Passport.POWERS, parts[5], p.power)
	out.size = p.size
	return out
end
-- Спрашиваем TextGenerator. Молчит или болтает — паспорт остаётся прежним.
local function think(k: Known, text: string, level: number)
	local gen = writer
	local idea = if text:find("[\128-\255]") then Lexicon.parse(text).phrase else text -- понимает только английский
	if not gen or type(idea) ~= "string" then
		return
	end
	local answer: string?, done = nil, false
	task.spawn(function()
		local ok, r = pcall(function(): any
			return gen:GenerateTextAsync({ UserPrompt = idea, MaxTokens = 70 })
		end)
		answer, done = if ok and type(r) == "table" then r.GeneratedText else nil, true
	end)
	local till = os.clock() + Dream.THINK
	while not done and os.clock() < till do
		task.wait(0.05)
	end
	local ok, p = pcall(Dream.read, answer, k.p, level)
	if ok and p and (p.kind == k.p.kind or not solid(text)) then -- «мой препод по матану»: профессор остаётся человеком
		k.p, k.smart = p, true
	end
end
-- Дождаться уточнений: рецепт собирают после них.
function Dream.settle()
	local till = os.clock() + Dream.THINK + 0.2
	while os.clock() < till do
		local busy = false
		for _, k in known do
			busy = busy or k.busy
		end
		if not busy then
			return
		end
		task.wait(0.05)
	end
end

------------------------------------------------------------------------------- очередь

local function forget(job: Job, forever: boolean?)
	if jobs[job.key] == job then
		jobs[job.key] = nil
	end
	local i = table.find(line, job)
	if i then
		table.remove(line, i)
	end
	if job.model then
		job.model:Destroy()
		job.model = nil
	end
	if forever then
		bad[job.key] = true
	end
end

local function keep(job: Job, model: Model)
	if bad[job.key] or jobs[job.key] ~= nil and jobs[job.key] ~= job then
		model:Destroy()
		return
	end
	model.Name = job.key
	model:SetAttribute("level", job.level)
	local look: { [string]: string } = { kind = job.p.kind, way = job.p.way, face = job.p.face, power = job.p.power, size = job.p.size }
	for k, v in look do
		model:SetAttribute(k, v)
	end
	model.Parent = folder
	job.model, job.state, job.used = model, "ready", os.clock()
	jobs[job.key] = job -- опоздавшая ложится в память к следующему разу
	table.clear(job.by)
	local ready: { Job } = {}
	for _, x in jobs do
		if x.state == "ready" then
			table.insert(ready, x)
		end
	end
	table.sort(ready, function(a: Job, b: Job)
		return if a.used == b.used then a.key < b.key else a.used > b.used
	end)
	for i = #ready, Dream.KEEP + 1, -1 do
		forget(ready[i])
	end
end

local function make(job: Job)
	local ok, made = pcall(function(): any
		return service:GenerateModelAsync(Mold.inputs(job.p, job.level), Mold.schema(job.p.kind))
	end)
	if ok and typeof(made) == "Instance" then
		local model = Mold.cast(made, job.p.kind);
		(made :: Instance):Destroy()
		if model then
			keep(job, model)
		else -- без тела или без трёх частей: та же фраза даст то же самое
			forget(job, true)
		end
		return
	end
	local why = tostring(made)
	local low = why:lower()
	if low:find("moderation", 1, true) then
		forget(job, true)
		return
	end
	local limit = (low:find("rate limit", 1, true) or low:find("429", 1, true)) ~= nil
	if limit then
		rest = os.clock() + Dream.REST
	elseif job.again then
		print(`[Лепка] {job.key}: {why}`)
	end
	if jobs[job.key] == job and (limit or not job.again) and (next(job.by) or job.rank == 2) then
		job.again = job.again or not limit
		job.state = "queue"
		table.insert(line, job)
	else
		forget(job)
	end
end

local function first(a: Job, b: Job): boolean
	return if a.rank ~= b.rank then a.rank < b.rank elseif a.born ~= b.born then a.born < b.born else a.key < b.key
end
local function pump()
	local t = os.clock()
	recent(spent, 60)
	table.sort(line, first)
	for _, job in table.clone(line) do
		if t - job.born > Dream.STALE then
			forget(job)
		elseif t >= rest and #spent < (if job.rank == 0 then Dream.RATE else Dream.RATE - Dream.SPARE) then
			table.remove(line, table.find(line, job))
			table.insert(spent, t)
			job.state, job.born = "busy", t
			task.spawn(function()
				local ok, err = pcall(make, job)
				if not ok then
					warn(`[Dream] {err}`)
					forget(job)
				end
				pump()
			end)
		end
	end
end

local function put(player: Player?, p: Passport, level: number, rank: number)
	if not service or bad[p.key] then
		return
	end
	if player and rank == 0 then -- передумал: прежнее, до чего руки не дошли, ему уже не нужно
		for _, x in table.clone(line) do
			if x.key ~= p.key and x.by[player] then
				x.by[player] = nil
				if not next(x.by) and x.rank < 2 then
					forget(x)
				end
			end
		end
	end
	local job = jobs[p.key]
	if not job then
		if player and rank == 0 then
			local mine = recent(asks[player.UserId] or {}, 60)
			asks[player.UserId] = mine
			if #mine >= Dream.EACH then
				return
			end
			table.insert(mine, os.clock())
		end
		job = { key = p.key, p = p, level = level, state = "queue", rank = rank, by = {}, born = os.clock(), used = os.clock(), again = false, model = nil } :: Job
		jobs[p.key] = job
		table.insert(line, job)
	end
	job.rank = math.min(job.rank, rank)
	if job.state == "ready" then
		job.used = os.clock()
		return
	elseif player then
		job.by[player] = true
	end
	pump()
end

----------------------------------------------------------------------------- сохранение

local function saved(p: Store.Profile): { any }
	return if type(p.more.fighters) == "table" then p.more.fighters :: any else {}
end
local function remember(player: Player, text: string, level: number, k: Known)
	local p = Store.get(player)
	if not p then
		return
	end
	local x = k.p
	local out: { Saved } = { { t = text, level = level, key = x.key, kind = x.kind, way = x.way, face = x.face, power = x.power, size = x.size, form = if k.smart then x.form else nil } }
	for _, old in saved(p) do
		if type(old) == "table" and old.t ~= text and #out < Dream.LAST then
			table.insert(out, old)
		end
	end
	p.more.fighters = out
end
-- уточнённый паспорт с прошлого раза: второй раз не спрашиваем, боец выйдет тот же
local function recall(x: any)
	if type(x) ~= "table" or type(x.t) ~= "string" or type(x.level) ~= "number" or type(x.form) ~= "string" or #x.form > 400 or (x.form :: string):find("[\128-\255]") or known[id(x.t, x.level)] then
		return
	end
	local k = learn(x.t, x.level)
	if Mold.kinds[x.kind] then
		k.p = {
			key = Mold.key(x.form), kind = x.kind, form = x.form, sure = true, hero = nil,
			way = pick(Passport.WAYS, x.way, k.p.way), face = pick(Passport.FACES, x.face, k.p.face), power = pick(Passport.POWERS, x.power, k.p.power), size = pick(Passport.SIZES, x.size, k.p.size),
		}
		k.smart = true
	end
end

------------------------------------------------------------------------- для остальных

-- Игрок сдал проверенный промпт. Не ждёт. Без игрока — боец бота или записи: лепится, когда живым места хватает.
function Dream.order(player: Player?, text: string, rank: number?)
	local level = levelOf(player)
	local r = rank or (if player then 0 else 2)
	local k = learn(text, level)
	local function go()
		if player and not Seat.of(player) then
			return
		end
		if player and r == 0 then
			remember(player, text, level, k)
		end
		put(player, k.p, level, r)
	end
	if not k.busy and (k.smart or k.asked or r == 2 or not vague(text, k.p)) then
		go()
		return
	end
	task.spawn(function()
		if k.busy then -- тот же промпт уже уточняют
			while k.busy do
				task.wait(0.05)
			end
			go()
			return
		end
		k.busy, k.asked = true, true
		local ok, err = pcall(think, k, text, level)
		k.busy = false
		if not ok then
			warn(`[Dream] {err}`)
		end
		go()
	end)
end

-- Что идёт в рецепт: вид бойца есть всегда, ключ — если модель есть или ещё может быть. Приём зовётся trick: power в рецепте уже занято силой.
function Dream.look(player: Player?, text: string): { [string]: any }
	local p = learn(text, levelOf(player)).p
	local job = jobs[p.key]
	if job then
		job.used = os.clock()
	end
	local look: any = Passport.look(p)
	return { dream = if job then p.key else nil, way = look.way, face = look.face, trick = look.power, size = look.size }
end
function Dream.dress(r: any, player: Player?, text: string): any
	for k, v in Dream.look(player, text) do
		r[k] = v
	end
	return r
end
-- "ready" — лежит в папке; "busy" — в работе; "queue" — ждёт предела; nil — не будет
function Dream.state(key: string): string?
	local job = jobs[key]
	return if job then job.state else nil
end
-- стоит ли тянуть ради неё рождение
function Dream.soon(key: string): boolean
	local job = jobs[key]
	if not job or job.state == "ready" then
		return false
	elseif job.state == "busy" then
		return true
	end
	local t = os.clock()
	local n = (table.find(line, job) or 1) - (Dream.RATE - #recent(spent, 60))
	local start = math.max(rest, if n > 0 then (spent[n] or t) + 60 else t)
	return job.rank < 2 and start - t <= Dream.SOON
end

------------------------------------------------------------------------------- жалобы

-- Рецепт глазами этого игрока: бойца, на которого он пожаловался, он видит запасным телом.
function Dream.mask(player: Player, r: any): any
	local mine = hidden[player.UserId]
	if not r or not r.dream or not mine or not mine[r.dream] then
		return r
	end
	local out = table.clone(r)
	out.dream = nil
	return out
end
local function note(p: Passport)
	local store = Store.open("WoP_reports")
	if store then
		pcall(function()
			store:UpdateAsync(p.key, function(old: any)
				return { n = (if type(old) == "table" and type(old.n) == "number" then old.n else 0) + 1, form = p.form, kind = p.kind, at = os.time() } :: any
			end)
		end)
	end
end
local function report(player: Player, key: any)
	local job = if type(key) == "string" then jobs[key] else nil
	if not job then
		return
	end
	local user = player.UserId
	local mine, times = hidden[user] or {}, recent(sent[user] or {}, 3600)
	hidden[user], sent[user] = mine, times
	if mine[job.key] then
		return
	elseif #times >= Dream.REPORTS then
		Seat.toast(player, "Три жалобы за час уже отправлены. Попробуй позже.")
		return
	end
	table.insert(times, os.clock())
	mine[job.key] = true
	votes[job.key] = (votes[job.key] or 0) + 1
	Seat.tell(player, "hide", job.key)
	Seat.toast(player, "Жалоба принята: этого бойца ты больше не увидишь.")
	if votes[job.key] >= Dream.HIDE then
		forget(job, true)
		for _, s in Seat.list() do
			if s.player ~= player then
				Seat.tell(s.player, "hide", job.key)
			end
		end
	end
	task.spawn(note, job.p)
end

------------------------------------------------------------------------- жизнь модуля

function Dream.join(player: Player, _seat: any, p: Store.Profile)
	for key in hidden[player.UserId] or {} do
		Seat.tell(player, "hide", key)
	end
	local list = saved(p)
	for _, x in list do
		recall(x)
	end
	local last = list[1]
	if type(last) == "table" and type(last.t) == "string" and #last.t > 0 and #last.t <= 800 then
		Dream.order(player, last.t, 1)
	end
end
function Dream.leave(player: Player)
	for _, job in table.clone(jobs) do
		if job.by[player] then
			job.by[player] = nil
			if job.state == "queue" and job.rank < 2 and not next(job.by) then
				forget(job)
			end
		end
	end
end
function Dream.step()
	for _, job in table.clone(jobs) do
		if job.state == "busy" and os.clock() - job.born > Dream.SLOW then
			forget(job)
		end
	end
	pump()
end
function Dream.start()
	Actions.on("report", function(c, key)
		report(c.player, key)
	end)
	folder = Instance.new("Folder")
	folder.Name = "Dreams"
	folder.Parent = ReplicatedStorage
	pcall(function()
		service = game:GetService("GenerationService" :: any)
	end)
	pcall(function()
		local gen = Instance.new("TextGenerator")
		gen.Name, gen.SystemPrompt, gen.Temperature = "Dream", RULE :: string, 0.3
		gen.Parent = workspace -- работает только оттуда
		writer = gen
	end)
end

return Dream
