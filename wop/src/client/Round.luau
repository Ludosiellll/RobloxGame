--!strict
-- Общий раунд на клиенте: помнит письма сервера, сам открывает страницу участнику и держает поле промпта. Рисуют Pages/Round и плашка на базе (Home).
local Config = require("@game/ReplicatedStorage/Shared/Config")
local Prompt = require("./Prompt")
local State = require("./State")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")

local Round = {}
Round.GEN = 2 -- на первом поколении ещё обучение: раунд не показываем
Round.BOOKED = "Ты записан в раунд. Доиграй бой, и позовём." -- тоже строка сервера
Round.NEWS = "Общий раунд: тема одна на всех! Жми и заходи." -- строка сервера (server/Party)
Round.now = nil :: any -- последнее письмо yard.party
Round.over = false -- сервер раунд убрал, а итог ещё на экране
Round.mine = nil :: number? -- за кого я голосовал
Round.sent = "" -- что я сдал
Round.open = function(_name: string) end -- ставит Main
Round.page = function(): string? -- ставит Main
	return nil
end
Round.shut = function() end -- ставит Main
local draft = ""
local out = false -- сдал, сервер ещё не ответил
local opened = "" -- состояние, для которого страница уже открывалась
local skip: number? = nil -- итог какого раунда уже закрыли ради следующего
local called = false -- записывался из боя: на набор его тоже приведём

-- Имя Свалки. Не через словарь: там «Свалка» — арена (Junkyard).
function Round.brawl(): string
	return if State.lang == "ru" then "Свалка" else "Brawl"
end
function Round.joined(): boolean
	local v = Round.now
	return v ~= nil and table.find(v.users or {}, State.user) ~= nil
end
-- Записан из своего боя и ещё не пришёл.
function Round.booked(): boolean
	local v = Round.now
	for _, x in if v and not Round.over then v.later or {} else {} do
		if x.user == State.user then
			return true
		end
	end
	return false
end
function Round.ready(): boolean
	local v = Round.now
	return v ~= nil and table.find(v.ready or {}, State.user) ~= nil
end
function Round.see(v: any)
	local was = Round.now
	if v and v.state == "done" and skip == v.n then
		return
	end
	skip = nil
	if not v then
		if was and was.state == "done" then
			Round.over = true
		else
			Round.now = nil
		end
		return
	end
	if not was or Round.over or was.n ~= v.n or v.state == "sign" and was.state ~= "sign" then
		Round.over, Round.mine, Round.sent, draft, out, opened = false, nil, "", "", false, ""
		called = false
	end
	Round.now = v
	if v.state == "done" and #v.fighters > 1 then
		Round.past = v
	end
	called = called or Round.booked()
end
-- Что написать на плашке базы. nil — плашки нет.
function Round.call(): string?
	local v = Round.now
	if not v or Round.over or not State.me or State.me.gen < Round.GEN then
		return nil
	elseif v.state == "sign" then
		return if Round.joined() then "Ты в раунде" elseif v.kind == "brawl" then Round.brawl() else "Раунд"
	elseif v.state == "write" and Round.joined() then
		return "Пиши промпт"
	elseif v.state == "vote" and not Round.mine then
		return "Кто смешнее?"
	end
	return nil
end
-- Письмо сервера yard.call: { at, till, n } — с какого и до какого времени можно созвать, сколько живых.
function Round.slot(): any
	local y: any = State.yard
	return if y then y.call else nil
end
-- Можно ли созвать раунд. Нельзя — почему и, если известно, с какого времени можно.
function Round.may(): (boolean, string?, number?)
	local y: any = State.yard
	local c = Round.slot()
	if not c or State.now() > c.till then
		return false, if y and y.phase ~= "calm" and y.phase ~= "tour" then "Раунд созовёшь после босса" else "Раунд созовёшь после турнира", nil
	elseif State.now() < c.at then
		return false, "Следующий раунд можно созвать через", c.at
	end
	return true, nil, nil
end
-- Страница созыва: прошлый итог больше не нужен.
function Round.plan()
	local v = Round.now
	if v and v.state == "done" then
		skip = v.n -- итог ещё в письмах сервера, но человек уже посмотрел
		Round.now, Round.over = nil, false
	end
	Round.open("round")
end
Round.past = nil :: any -- прошлый раунд: его бойцов показывает страница созыва
Round.key = nil :: string? -- своя тема, выбранная из списка
Round.mode = "pairs" -- что созываем: "pairs" или "brawl" (Свалка)
function Round.start()
	local slot = Round.slot()
	local alone = slot ~= nil and slot.n < 2
	if State.me.busy == "queue" then
		State.go("queue", false)
	end
	local key = if ((State.me.credits or {}).theme or 0) > 0 then Round.key else nil
	if Round.mode == "brawl" then
		State.go("call", "party", alone, key, "brawl")
	else
		State.go("call", "party", alone, key)
	end
	Round.key = nil
end
function Round.join()
	if State.me.busy == "queue" then
		State.go("queue", false) -- из очереди не пускают
	end
	State.go("join", "party")
end
function Round.vote(i: number)
	if not Round.mine then
		Round.mine = i
		State.go("vote", i)
	end
end
-- Меняется, когда странице пора перерисоваться.
function Round.sign(): string
	local v = Round.now
	if not v then
		return ""
	end
	local wins = 0
	for _, p in v.pairs or {} do
		wins += if p.win then 1 else 0
	end
	return table.concat({ v.state, if v.side then table.concat(v.side) else "", #(v.names or {}), #(v.later or {}), tostring(v.more), #(v.ready or {}), #(v.pairs or {}), wins, Round.mine or 0, tostring(Round.joined()), tostring(out), tostring(Round.over) }, "|")
end

-- Участнику страница открывается сама, один раз на каждое состояние; свой бой её прячет.
function Round.check()
	local v = Round.now
	if State.own() then
		opened = ""
	elseif v and v.kind == "brawl" and v.state == "fight" then
		opened = "fight" -- бой Свалки идёт на ринге: страница не заслоняет
		if Round.page() == "round" then
			Round.shut()
		end
	elseif v and not Round.over and Round.joined() and (v.state ~= "sign" or called) and v.state ~= opened and (State.screen == "base" or State.screen == "page") then
		opened = v.state
		if Round.page() ~= "round" then
			Round.open("round")
		end
	end
end

local till = 0 -- срок поля, которое открыто
local function send(text: string)
	out, Round.sent, draft = true, text, text
	State.go("word", text)
end
function Round.step()
	local v = Round.now
	local want = v ~= nil and v.state == "write" and Round.joined() and not Round.ready() and not out and Round.page() == "round" and State.now() < v.till
	local here = Prompt.is("theme", till)
	if want and here and v.till > till then -- ждём тех, кто дописывает бой
		till = v.till
		Prompt.extend(till)
	elseif want and not Prompt.is("theme", v.till) then
		till = v.till
		Prompt.open({ kind = "theme", title = State.tr(v.text), words = Config.words, limit = 90, till = till, text = draft, send = send, keep = function(text: string)
			draft = text
		end })
	elseif here and v and v.state == "write" and till - State.now() < 0.15 then
		-- время вышло: сдаём, что успел набрать
		Prompt.close()
		if #Text.words(draft) > 0 then
			send(draft)
		end
	elseif here and not want then
		Prompt.close()
	end
end
-- Сервер объяснил, что не так: поле возвращается с тем же текстом.
State.tell("toast", function()
	out = false
end)

return Round
