--!strict
-- Запуск сервера. Сам находит соседние модули и зовёт у них start, join, leave, step, frame — docs/SERVER.md.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Net = require("@game/ReplicatedStorage/Shared/Net")
local Places = require("@game/ReplicatedStorage/Shared/Places")

local Actions = require("./Actions")
local Seat = require("./Seat")
local Shop = require("./Shop")
local Store = require("./Store")

type Module = { name: string, table: any, busy: boolean }
local modules: { Module } = {}

-- Ошибка одного модуля не роняет остальных, но видна в журнале.
local function call(m: Module, what: string, ...: any)
	local fn = m.table[what]
	if type(fn) == "function" then
		local args = table.pack(...)
		local ok, err = pcall(fn, table.unpack(args, 1, args.n))
		if not ok then
			warn(`[{m.name}.{what}] {err}`)
		end
	end
end

local OWN = { Actions = true, Seat = true, Store = true }
Net.start()
Store.start()
Actions.start()
for _, child in script.Parent:GetChildren() do
	if child:IsA("ModuleScript") and not OWN[child.Name] then
		local ok, result = pcall(require :: any, child)
		if not ok then
			warn(`[{child.Name}] не загрузился: {result}`)
		elseif type(result) == "table" then
			table.insert(modules, { name = child.Name, table = result, busy = false })
		end
	end
end
-- мир, потом деньги и обучение, потом бои: к их join игрок уже сосчитан; на выходе наоборот
local FIRST = { World = 1, Shop = 2, Base = 3, Train = 4, Daily = 5, Goals = 6, Chores = 7 } :: { [string]: number }
table.sort(modules, function(a, b)
	local x, y = FIRST[a.name] or 99, FIRST[b.name] or 99
	return if x ~= y then x < y else a.name < b.name
end)
for _, m in modules do
	call(m, "start")
end

local GUEST = CFrame.new(0, 4, 38) -- гость стоит у края площадки, лицом к ней
local function stand(seat: Seat.Seat, character: Model?)
	if character and character.Parent then
		character:PivotTo(if seat.plot > 0 then Places.plot(seat.plot) * Places.spot("spawn") else GUEST)
	end
end
Seat.home = function(seat: Seat.Seat)
	stand(seat, seat.player.Character)
	Seat.toast(seat.player, "Место освободилось: теперь у тебя есть база!")
end

local joined: { [Player]: boolean } = {}
local function join(player: Player)
	local seat = Seat.sit(player) -- базы заняты — войдёт гостем
	local function place(character: Model)
		task.wait()
		if Seat.of(player) == seat then
			stand(seat, character)
		end
	end
	player.CharacterAdded:Connect(place)
	if player.Character then
		task.spawn(place, player.Character)
	end
	Seat.greet(player)
	local p = Store.load(player)
	if Seat.of(player) ~= seat then
		return
	end
	Shop.load(player)
	if Seat.of(player) ~= seat then
		Shop.leave(player)
		return
	end
	joined[player] = true
	for _, m in modules do
		call(m, "join", player, seat, p)
	end
	if Seat.of(player) ~= seat then
		return
	end
	seat.ready = true
	if not Store.safe(player) then
		Seat.toast(player, "Сохранения Roblox не отвечают: сегодня прогресс не запишется.")
	end
	if seat.plot == 0 then
		Seat.toast(player, "Все базы заняты. Дерись и играй раунды, а базу дадим, как только освободится.")
	end
	Seat.me(player)
end

local function leave(player: Player)
	if joined[player] then
		joined[player] = nil
		for i = #modules, 1, -1 do
			call(modules[i], "leave", player)
		end
	end
	Seat.leave(player)
	Actions.forget(player)
	Store.leave(player)
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

local nextStep = 0
RunService.Heartbeat:Connect(function(dt)
	local t = workspace:GetServerTimeNow()
	local second = t >= nextStep
	if second then
		nextStep = t + 1
	end
	for _, m in modules do
		if second and m.table.step and not m.busy then
			m.busy = true
			task.spawn(function()
				call(m, "step", t)
				m.busy = false
			end)
		end
		if m.table.frame then
			call(m, "frame", t, dt)
		end
	end
	Seat.flush()
end)
