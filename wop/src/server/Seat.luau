--!strict
-- Кто за каким участком и чем занят. Отсюда же снимки: Me хозяину, участок всем.
local Avatar = require("@game/ReplicatedStorage/Shared/core/Avatar")
local Net = require("@game/ReplicatedStorage/Shared/Net")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local Say = require("@game/ReplicatedStorage/Shared/Say")
local Store = require("./Store")

-- plot 0 — гость: все базы заняты, он дерётся и играет раунды без своей, а первая свободная станет его.
-- busy: чем занят; пока занят, новое дело не начать
export type Seat = { player: Player, plot: number, lang: string, ready: boolean, busy: string?, cups: IntValue, gen: IntValue, sent: any }

local Seat = {}
local seats: { [Player]: Seat } = {}
local taken: { [number]: Seat } = {}
local guests: { Seat } = {} -- по очереди
local dirty: { [Player]: boolean } = {}
local views: { (Player, Store.Profile, any) -> () } = {}
local heard: { (Player, string, number) -> () } = {}

-- Модули дописывают свои поля в Me.
function Seat.view(fn: (Player, Store.Profile, any) -> ())
	table.insert(views, fn)
end
-- «Игрок сделал дело»: модули говорят, цели слушают.
function Seat.did(player: Player, key: string, n: number?)
	for _, fn in heard do
		fn(player, key, n or 1)
	end
end
function Seat.onDid(fn: (Player, string, number) -> ())
	table.insert(heard, fn)
end

-- Сохранённый текст перед показом: Filter ставит сюда проверку.
Seat.clean = function(_: Player, text: string): string
	return text
end

function Seat.of(player: Player): Seat?
	return seats[player]
end
function Seat.at(plot: number): Seat?
	return taken[plot]
end
function Seat.user(id: number): Seat?
	for player, s in seats do
		if player.UserId == id then
			return s
		end
	end
	return nil
end
function Seat.list(): { Seat }
	local out: { Seat } = {}
	for i = 1, Places.PLOTS do
		local s = taken[i]
		if s and s.ready then
			table.insert(out, s)
		end
	end
	for _, s in guests do
		if s.ready then
			table.insert(out, s)
		end
	end
	return out
end
-- Кольцо у своей базы. nil — базы нет, бою годится любое свободное.
function Seat.ring(s: Seat): number?
	return if s.plot > 0 then s.plot else nil
end
Seat.home = function(_: Seat) end -- гость получил базу; ставит Main
function Seat.nick(player: Player): string
	return if player.DisplayName ~= "" then player.DisplayName else player.Name
end

function Seat.tell(player: Player, kind: string, ...: any)
	Net.get("Tell"):FireClient(player, kind, ...)
end
function Seat.toast(player: Player, text: string, args: any?)
	Net.get("Tell"):FireClient(player, "toast", text, args)
end
function Seat.shout(text: string, args: any?)
	Net.get("Tell"):FireAllClients("toast", text, args)
end

function Seat.sit(player: Player): Seat
	local plot = 0
	for i = Places.PLOTS, 1, -1 do
		plot = if taken[i] then plot else i
	end
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local cups, gen = Instance.new("IntValue"), Instance.new("IntValue")
	cups.Name, gen.Name = "Cups", "Gen"
	cups.Parent, gen.Parent = folder, folder
	folder.Parent = player
	local s: Seat = { player = player, plot = plot, lang = if Say.russian(player.LocaleId) then "ru" else "en", ready = false, busy = nil, cups = cups, gen = gen, sent = nil }
	seats[player] = s
	if plot > 0 then
		taken[plot] = s
	else
		table.insert(guests, s)
	end
	return s
end

function Seat.leave(player: Player)
	local s = seats[player]
	if s then
		seats[player], dirty[player] = nil, nil
		local i = table.find(guests, s)
		if i then
			table.remove(guests, i)
			return
		end
		taken[s.plot] = nil
		Net.get("World"):FireAllClients("plot", s.plot, nil)
		local next_ = table.remove(guests, 1)
		if next_ then
			next_.plot, taken[s.plot] = s.plot, next_
			dirty[next_.player] = true
			Seat.home(next_)
		end
	end
end

function Seat.me(player: Player)
	dirty[player] = true
end
function Seat.busy(player: Player, what: string?)
	local s = seats[player]
	if s and s.busy ~= what then
		s.busy = what
		dirty[player] = true
	end
end

-- Новичку на сервере — всё, что уже стоит на крыше.
function Seat.greet(player: Player)
	for i, s in taken do
		if s.sent then
			Net.get("World"):FireClient(player, "plot", i, s.sent)
		end
	end
end

local function same(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not same(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

local function send(s: Seat, p: Store.Profile)
	local player = s.player
	local caught, grudge: any = p.prisoner, p.grudge
	if caught then
		caught = table.clone(caught)
		caught.p = Seat.clean(player, caught.p)
	end
	if grudge then
		grudge = table.clone(grudge)
		grudge.foe = Seat.clean(player, grudge.foe)
	end
	s.cups.Value, s.gen.Value = p.cups, p.gen
	local me: any = {
		ready = true, plot = if s.plot > 0 then s.plot else nil, guest = if s.plot == 0 then true else nil, lang = s.lang, busy = s.busy, ai = p.ai, tokens = p.tokens, shadow = p.shadow, fame = p.fame,
		gen = p.gen, train = p.train, lessons = p.lessons, up = p.up, perks = p.perks, night = p.night,
		album = p.album, prisoner = caught, grudge = grudge,
		rung = p.rung, story = p.story, wins = p.wins, fights = p.fights, cups = p.cups, week = p.week, points = p.points,
		jails = p.jails, looks = p.looks, step = p.step, codes = p.codes, credits = p.credits, models = p.models,
	}
	for _, fn in views do
		fn(player, p, me)
	end
	Net.get("Me"):FireClient(player, me)
	if s.plot == 0 then
		return
	end
	local guards, faces = {}, {}
	for i, prompt in p.guards do
		guards[i], faces[tostring(i)] = Public.portrait(Avatar.keep(prompt, function(s)
			return Seat.clean(player, s)
		end), me.avatar)
	end
	local plot = {
		user = player.UserId, nick = Seat.nick(player), ai = p.ai, gen = p.gen, floors = p.floors, slots = table.clone(p.slots), looks = table.clone(p.looks), rooms = table.clone(p.rooms),
		guard = guards[1], face = faces["1"], guards = guards, faces = faces, marks = if me.marks then me.marks.have else nil, prisoner = if caught then caught.p else nil, fame = me.fame, busy = s.busy,
	}
	if not same(plot, s.sent) then
		s.sent = plot
		Net.get("World"):FireAllClients("plot", s.plot, plot)
	end
end

-- Раз в кадр: сколько бы раз ни просили, письмо одно.
function Seat.flush()
	for player in dirty do
		dirty[player] = nil
		local s, p = seats[player], Store.get(player)
		if s and p and s.ready then
			send(s, p)
		end
	end
end

return Seat
