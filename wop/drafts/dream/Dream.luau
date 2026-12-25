--!strict
-- Мечта: словарь слова не понял — модель бойца делает Roblox (GenerationService). Заказ уходит, как только игрок сдал промпт; бой его не ждёт (server/Bout).
-- Что приходит на экран — docs/SERVER.md. Любая беда — отказ, предел, долгий ответ — тихо: на ринг выходит запасное тело.
-- Проверено на настоящем сервере: 2–15 секунд, изредка 30; понимает только английский; чужим персонажам отвечает «Moderation failed».
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lexicon = require("@game/ReplicatedStorage/Shared/core/Lexicon") :: any
local Rng = require("@game/ReplicatedStorage/Shared/core/Rng")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")

local Filter = require("./Filter") :: any

local Dream = {}
Dream.RATE = 8 -- заказов в минуту с одного сервера. Roblox даёт около десяти на всю игру, с онлайном больше
Dream.REST = 20 -- сказали «предел» — столько секунд не просим
Dream.SLOW = 45 -- дольше не ждём
Dream.STALE = 60 -- простоял в очереди столько — бой давно кончился
Dream.KEEP = 30 -- моделей в памяти
Dream.BIRTH, Dream.GROW = 6, 1.2 -- сколько тянется рождение; сколько от появления до первого такта
Dream.LETTERS = 60

type Job = {
	key: string, phrase: string, state: "queue" | "busy" | "ready", by: { [Player]: boolean }, -- by: кто ждёт
	born: number, used: number, tries: number, model: Model?,
}
local jobs: { [string]: Job } = {}
local line: { Job } = {} -- очередь: только живые, кто раньше
local bad: { [string]: boolean }, badCount = {}, 0 -- отказано навсегда
local spent: { number } = {} -- когда заказывали за последнюю минуту
local rest = 0
local folder: Folder
local service: any, writer: TextGenerator?

local RULE = [[A player names a cartoon fighter. Decide if a sculptor could make it as it is.
Any object, food, animal, plant, machine, building, person or creature, with any looks or tools: answer KEEP.
Only a feeling, idea, event, time, job, action or nonsense: pick ONE solid object that stands for it, recognizable by its shape alone, and answer THING: <2 to 8 plain English words>.
Answer with one line and nothing else.
pickle -> KEEP
angry toaster with sunglasses -> KEEP
eiffel tower -> KEEP
washing machine full of bees -> KEEP
taxes -> THING: angry stack of tax papers with a clip
existential dread -> THING: melting clock with a sad face
lag -> THING: broken wifi router with a snail shell]]

-- английская фраза, которую не стыдно отправить; nil — не она
local function plain(any_: any): string?
	if type(any_) ~= "string" then
		return nil
	end
	local raw: string = any_
	local s = Text.trim((raw:lower():gsub("[^%w%s%-',]", " "):gsub("%s+", " ")))
	return if #s >= 2 and #s <= Dream.LETTERS and s:find("%a") and not raw:find("[\128-\255]") then s else nil
end
-- что заказать на этот промпт; nil — словарь понял точно или заказывать нечего
local function wish(text: string): (string?, string?)
	local ok, p = pcall(Lexicon.parse, text)
	if not ok or type(p) ~= "table" then
		return nil, nil
	end
	local phrase: string?
	if p.exact == nil then -- словарь ещё не говорит, насколько точно понял: не понял — это нет тела
		phrase = if p.main == nil then plain(text) else nil
	else
		phrase = if p.exact then nil else plain(p.phrase)
	end
	if not phrase then
		return nil, nil
	end
	return string.format("d%08x%02x", Rng.hash(phrase), #phrase), phrase -- ключ увидят все, слова в нём нет
end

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
	if forever and not bad[job.key] then
		if badCount >= 300 then
			bad, badCount = {}, 0
		end
		bad[job.key], badCount = true, badCount + 1
	end
end

-- Отвлечённое («налоги») — в один предмет. Служба молчит или болтает — фраза идёт как есть.
local function thing(phrase: string): string
	local gen = writer
	if not gen then
		return phrase
	end
	local answer: string?, done = nil, false
	task.spawn(function()
		local ok, r = pcall(function(): any
			return gen:GenerateTextAsync({ UserPrompt = phrase, MaxTokens = 40 })
		end)
		answer, done = if ok and type(r) == "table" then r.GeneratedText else nil, true
	end)
	local till = os.clock() + 2.5
	while not done and os.clock() < till do
		task.wait(0.05)
	end
	return if type(answer) == "string" then plain(answer:match("THING:%s*([^\n]+)")) or phrase else phrase
end

local function store(job: Job, made: any): boolean
	local body = made:FindFirstChildWhichIsA("MeshPart", true) :: MeshPart?
	if not body or jobs[job.key] ~= nil and jobs[job.key] ~= job then
		made:Destroy()
		return false
	end
	local model = Instance.new("Model")
	model.Name = job.key
	for _, x in body:GetChildren() do
		if not x:IsA("SurfaceAppearance") then
			x:Destroy()
		end
	end
	body.Name = "Body"
	body.Anchored, body.CanCollide, body.CanTouch, body.CanQuery = true, false, false, false
	body.CFrame = CFrame.identity
	body.Parent = model
	model.PrimaryPart = body
	model.Parent = folder
	made:Destroy()
	job.model, job.state, job.born, job.used = model, "ready", os.clock(), os.clock()
	jobs[job.key] = job
	table.clear(job.by)
	-- лишние: самые давние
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
	return true
end

local pump: () -> ()
local function make(job: Job)
	local paid = os.clock()
	table.insert(spent, paid)
	local function refund()
		local i = table.find(spent, paid)
		if i then
			table.remove(spent, i)
		end
	end
	local player = next(job.by) :: Player
	local pass = Filter.pass(player, job.phrase)
	if not pass then -- решётки — навсегда, молчание фильтра — до следующего раза
		refund()
		forget(job, pass == false)
		return
	end
	local text = thing(job.phrase)
	if text ~= job.phrase and not Filter.pass(player, text) then
		text = job.phrase
	end
	if jobs[job.key] ~= job then
		refund()
		return
	end
	local ok, made = pcall(function(): any
		return service:GenerateModelAsync({ TextPrompt = text, Size = Vector3.new(4, 5, 4), MaxTriangles = 2500 }, { PredefinedSchema = "Body1" })
	end)
	if ok and typeof(made) == "Instance" then
		if not store(job, made) then
			forget(job)
		end
		return
	end
	local why = tostring(made):lower()
	if why:find("limit", 1, true) and not why:find("character", 1, true) or why:find("overloaded", 1, true) or why:find("429", 1, true) then
		rest = os.clock() + Dream.REST
		job.tries += 1
		if job.tries < 2 and next(job.by) and jobs[job.key] == job then
			job.state = "queue"
			table.insert(line, 1, job)
			return
		end
	end
	forget(job, why:find("moderation", 1, true) ~= nil)
end

local function busy(player: Player): boolean
	for _, job in jobs do
		if job.state == "busy" and job.by[player] then
			return true
		end
	end
	return false
end
-- запустить всё, что позволяет минута
function pump()
	local t = os.clock()
	while spent[1] and t - spent[1] >= 60 do
		table.remove(spent, 1)
	end
	for _, job in table.clone(line) do
		if t - job.born > Dream.STALE then
			forget(job)
			continue
		elseif t < rest or #spent >= Dream.RATE then
			continue
		end
		local free = true
		for player in job.by do
			free = free and not busy(player)
		end
		if free then
			table.remove(line, table.find(line, job))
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

-- Игрок сдал проверенный промпт.
function Dream.order(player: Player, text: string)
	local key, phrase = wish(text)
	if not service or not key or not phrase or bad[key] then
		return
	end
	for _, x in table.clone(line) do -- передумал: прежнее, до чего руки не дошли, ему уже не нужно
		if x.key ~= key and x.by[player] then
			x.by[player] = nil
			if not next(x.by) then
				forget(x)
			end
		end
	end
	local old: Job? = jobs[key]
	local job: Job = old or { key = key, phrase = phrase, state = "queue", by = {}, born = os.clock(), used = 0, tries = 0, model = nil } :: Job
	if not old then
		jobs[key] = job
		table.insert(line, job)
	end
	job.used = os.clock()
	if job.state ~= "ready" then
		job.by[player] = true
		pump()
	end
end

-- Ключ для рецепта: модель есть или ещё может быть.
function Dream.key(text: string): string?
	local key = wish(text)
	local job = if key then jobs[key] else nil
	if job then
		job.used = os.clock()
	end
	return if job then key else nil
end
-- "ready" — лежит в папке; "busy" — в работе, стоит подождать; "queue" — ждёт предела, рождение не тянем; nil — не будет
function Dream.state(key: string): string?
	local job = jobs[key]
	return if job then job.state else nil
end

function Dream.leave(player: Player)
	for _, job in table.clone(jobs) do
		if job.by[player] then
			job.by[player] = nil
			if job.state == "queue" and not next(job.by) then
				forget(job)
			end
		end
	end
end
function Dream.step()
	for _, job in table.clone(jobs) do
		if job.state == "busy" and os.clock() - job.born > Dream.SLOW then
			forget(job) -- придёт позже — ляжет в папку к следующему разу
		end
	end
	pump()
end
function Dream.start()
	folder = Instance.new("Folder")
	folder.Name = "Dreams"
	folder.Parent = ReplicatedStorage
	pcall(function()
		service = game:GetService("GenerationService" :: any)
	end)
	pcall(function()
		local gen = Instance.new("TextGenerator")
		gen.Name, gen.SystemPrompt, gen.Temperature = "Dream", RULE, 0.2
		gen.Parent = workspace -- работает только оттуда
		writer = gen
	end)
end

return Dream
