--!strict
-- Уведомления Roblox «ИИ выучила слово», «бойца забрали», «сезон кончается завтра» прямыми запросами Open Cloud.
-- Приходят только тем, кто сам согласился и кому можно по возрасту; не больше одного в день — за этим следит Roblox.
-- Работает, когда есть всё: id строки в data/Push, ключ API_KEY в секретах игры и разрешённые HTTP-запросы. Чего-то нет — молчит, игра идёт как шла.
local HttpService = game:GetService("HttpService")

local List = require("@game/ReplicatedStorage/Shared/data/Push")
local Say = require("@game/ReplicatedStorage/Shared/Say")
local Season = require("@game/ReplicatedStorage/Shared/core/Season")

local Inbox = require("./Inbox")
local Log = require("./Log")
local Seat = require("./Seat")
local Store = require("./Store")

type Plan = { key: string, at: number?, args: { [string]: string | number } }
local Push = {}
local ROOT = "https://apis.roblox.com/cloud/v2/"
local BEFORE = 30 * 3600 -- за сколько до конца сезона «завтра»
local AGAIN = 12 * 3600 -- о клетке одному человеку не чаще
local FAILS, REST = 5, 600 -- столько отказов подряд — и десять минут тишины
local key: any = nil -- nil — ещё не спрашивали, false — секрета нет
local fails, rest = 0, 0
local told: { [number]: number } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end
local function secret(): any
	if key == nil then
		local ok, got = pcall(function(): any
			return (HttpService :: any):GetSecret("API_KEY")
		end)
		key = if ok and got then got else false
	end
	return key
end
function Push.ready(): boolean
	for _, note in List do
		if note.id ~= "" then
			return game.GameId ~= 0 and secret() ~= false
		end
	end
	return false
end

-- Ответ Roblox таблицей; nil — не вышло, и это не беда.
local function ask(method: string, path: string, body: any?): any
	if now() < rest then
		return nil
	end
	local ok, got = pcall(function(): any
		local r = HttpService:RequestAsync({
			Url = ROOT .. path, Method = method :: any, Headers = { ["x-api-key"] = secret(), ["content-type"] = "application/json" } :: any,
			Body = (if body then HttpService:JSONEncode(body) else nil) :: any,
		})
		return { code = r.StatusCode, data = if r.Success and r.Body ~= "" then HttpService:JSONDecode(r.Body :: string) else {}, fine = r.Success }
	end)
	if ok and got.fine then
		fails = 0
		return got.data
	end
	fails += 1
	if fails >= FAILS then
		fails, rest = 0, now() + REST
	end
	return nil
end

local function agreed(user: number): boolean
	local r = ask("GET", `notification-opt-in?user=users%2F{user}&universe=universes%2F{game.GameId}`)
	return type(r) == "table" and r.isOptedIn == true
end
-- Снять всё, что ждёт отправки: человек уже здесь или планы другие. Пробелы в filter Roblox не пропускает.
local function cancel(user: number)
	local filter = HttpService:UrlEncode(`universe=="universes/{game.GameId}"&&user=="users/{user}"&&state==Scheduled`)
	local r = ask("GET", `notifications?filter={filter}`)
	for _, x in if type(r) == "table" and type(r.notifications) == "table" then r.notifications else {} do
		local id = if type(x) == "table" then x.id or (type(x.path) == "string" and (x.path :: string):match("[^/]+$")) else nil
		if type(id) == "string" then
			ask("POST", `notifications/{id}:cancel`)
		end
	end
end
local function send(user: number, plan: Plan)
	local args = {}
	for name, v in plan.args do
		args[name] = if type(v) == "number" then { int64Value = v } else { stringValue = v }
	end
	ask("POST", `users/{user}/notifications`, {
		source = { universe = `universes/{game.GameId}` },
		payload = {
			messageId = List[plan.key].id, type = "MOMENT", parameters = args,
			scheduleTime = if plan.at then os.date("!%Y-%m-%dT%H:%M:%SZ", math.floor(plan.at)) else nil,
			joinExperience = { launchData = `push={plan.key}` }, analyticsData = { category = plan.key },
		},
	})
end

-- Что стоит сказать этому человеку, пока его нет. Чистая функция от сохранения.
function Push.plans(p: Store.Profile, lang: string, t: number): { Plan }
	local out: { Plan } = {}
	local n, s = p.night, Season.at(t)
	if n and n.till > t + 60 and List.word.id ~= "" then
		table.insert(out, { key = "word", at = n.till, args = { word = Say.to(lang, n.word) } })
	end
	local step = Season.step(p.season.points)
	if p.season.n == s.n and p.season.points > 0 and step < Season.STEPS and s.till - BEFORE > t + 60 and List.season.id ~= "" then
		table.insert(out, { key = "season", at = s.till - BEFORE, args = { step = step, left = (step + 1) * Season.NEED - p.season.points } })
	end
	return out
end

function Push.start()
	Seat.view(function(_, _, me)
		me.push = Push.ready() or nil -- клиенту: можно предложить согласие
	end)
	Inbox.heard(function(user, item)
		if item.kind == "caged" and List.caged.id ~= "" and (told[user] or 0) < now() and Push.ready() then
			told[user] = now() + AGAIN
			task.spawn(function()
				if agreed(user) then
					send(user, { key = "caged", args = {} })
				end
			end)
		end
	end)
end
function Push.join(player: Player, seat: Seat.Seat)
	if not Push.ready() then
		return
	end
	local ok, data = pcall(function(): any
		return player:GetJoinData()
	end)
	local from = if ok and type(data) == "table" and type(data.LaunchData) == "string" then (data.LaunchData :: string):match("^push=(%l+)$") else nil
	if from and List[from] then
		Log.event(player, `push_{from}`)
	end
	task.delay(5, function() -- прошлый сервер успеет договорить
		if Seat.of(player) == seat then
			cancel(player.UserId)
		end
	end)
end
function Push.leave(player: Player)
	local p, seat = Store.get(player), Seat.of(player)
	if not p or not seat or not Push.ready() then
		return
	end
	local user, list = player.UserId, Push.plans(p, seat.lang, now())
	task.spawn(function() -- выход не ждёт
		if #list > 0 and agreed(user) then
			cancel(user)
			for _, plan in list do
				send(user, plan)
			end
		end
	end)
end

return Push
