--!strict
-- Бой с другом: кто сейчас на сервере, друзья сверху, вызов одним нажатием. Друзей нет — зовём их кнопкой Roblox.
local Players = game:GetService("Players")

local Round = require("../Round")
local Social = require("../Social")
local State = require("../State")
local Ui = require("../Ui")

local tr, C = State.tr, Ui.C
local known: { [number]: boolean } = {} -- друг ли: спрашиваем Roblox один раз
local asked: { [number]: number } = {} -- кому вызов уже ушёл и до какого времени
local version = 0

local function friend(user: number): boolean
	if known[user] == nil then
		known[user] = false
		task.spawn(function()
			local ok, yes = pcall(function()
				return Players.LocalPlayer:IsFriendsWithAsync(user)
			end)
			known[user] = ok and yes == true
			version += 1
		end)
	end
	return known[user]
end
local function people(): { any }
	local list: { any } = {}
	for i, v in State.plots do
		if v and v.user ~= State.user and v.ai then
			table.insert(list, { user = v.user, nick = v.nick, ai = v.ai, busy = v.busy ~= nil and v.busy ~= "queue", friend = friend(v.user), i = i })
		end
	end
	table.sort(list, function(a: any, b: any): boolean
		if a.friend ~= b.friend then
			return a.friend
		end
		return a.i < b.i
	end)
	return list
end
local function sign(): string
	local out = { tostring(version) }
	for _, x in people() do
		table.insert(out, `{x.user}{x.busy}{(asked[x.user] or 0) > State.now()}`)
	end
	return table.concat(out, " ")
end

local function draw(P: any)
	local list = people()
	local any = false
	for _, x in list do
		any = any or x.friend
	end
	local y = 0
	local crowd = #list > 4 -- людей много: на слова о друзьях места нет, остаются две кнопки
	local function rally(x: number, top: number, w: number, h: number)
		if State.me.gen >= Round.GEN then
			Ui.button(P.f, x, top, w, h, if (Round.may()) then tr("Созвать раунд") else tr("Общий раунд"), "plain", Round.plan, { icon = "pen", name = "rally", paint = "green", size = 22 })
		end
	end
	if not any and crowd then
		Ui.button(P.f, 0, 0, (P.w - 10) / 2, 66, tr("Позвать друга"), "main", Social.invite, { icon = "friend", name = "invite", size = 22 })
		rally((P.w + 10) / 2, 0, (P.w - 10) / 2, 66)
		y = 78
	elseif not any then
		rally(P.w - 280, P.h - 64, 276, 62)
		-- друзей здесь нет: главное действие — позвать
		local inv = State.me.invites or { n = 0, most = 0 }
		local text = if inv.n < inv.most then tr("После первого боя друга облик «Напарники» будет у вас обоих. Засчитано друзей: {n} из {m}", { n = inv.n, m = inv.most }) elseif #list > 0 then tr("Друзей здесь пока нет. Позови: друг попадёт сразу в бой с тобой.") else tr("Здесь пока никого. Позови друга: он попадёт сразу в бой с тобой.")
		Ui.text(P.f, 4, 0, P.w - 300, 66, text, 20, C.text, "bold", { TextWrapped = true })
		Ui.button(P.f, P.w - 280, 0, 276, 66, tr("Позвать друга"), "main", Social.invite, { icon = "friend", name = "invite", size = 22 })
		y = 78
	end
	local gap = 10
	local w = (P.w - gap) / 2
	local step = math.min(72, math.floor((P.h - y - (if any then 68 else 0)) / math.max(1, math.ceil(#list / 2)))) -- полный сервер: четыре строки, чуть ниже обычных
	for n, x in list do
		local row = Ui.board(P.f, (n - 1) % 2 * (w + gap), y + (n - 1) // 2 * step, w, step - 4, if x.friend then "yellow" else "white", { name = `player-{x.user}` })
		if x.friend then
			Ui.toy(row, 8, (step - 8) / 2 - 24, 48, "friends")
		end
		local left = if x.friend then 64 else 18
		Ui.text(row, left, 0, w - left - 146, step - 8, x.nick, 22, C.text, "bold", { Name = "Nick" })
		local sent = (asked[x.user] or 0) > State.now()
		local off = x.busy or sent
		Ui.button(row, w - 142, 3, 134, step - 12, if sent then tr("Позвали") elseif x.busy then tr("Занят") else tr("Вызвать"), "plain", function()
			if not off then
				asked[x.user] = State.now() + 20
				State.go("challenge", x.user)
				P.redraw()
			end
		end, { name = `call-{x.user}`, off = off, paint = if x.friend then "main" else "green", tilt = 1 })
	end
	if (State.me.friends or 0) > 0 then
		Ui.toy(P.f, 0, P.h - 58, 48, "coins")
		Ui.text(P.f, 56, P.h - 62, P.w - 600, 58, tr("Друг рядом: токенов больше на {n} %", { n = 10 }), 20, C.text, "bold", { TextWrapped = true })
	end
	if any then
		Ui.button(P.f, P.w - 280, P.h - 64, 276, 62, tr("Позвать друга"), "plain", Social.invite, { icon = "friend", name = "invite", size = 22 })
		rally(P.w - 280 - 250, P.h - 64, 240, 62)
	end
	local was = sign()
	P.tick(function()
		if sign() ~= was then
			was = sign()
			P.redraw()
		end
	end)
end

return { title = "Бой с другом", draw = draw }
