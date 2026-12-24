--!strict
-- Бой с другом: кто сейчас на сервере, друзья сверху, вызов одним нажатием. Друзей нет — зовём их кнопкой Roblox.
local Players = game:GetService("Players")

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
	if not any then
		-- друзей здесь нет: главное действие — позвать
		local text = if #list > 0 then tr("Друзей здесь пока нет. Позови: друг попадёт сразу в бой с тобой.") else tr("Здесь пока никого. Позови друга: он попадёт сразу в бой с тобой.")
		Ui.text(P.f, 4, 0, P.w - 300, 66, text, 20, C.text, "bold", { TextWrapped = true })
		Ui.button(P.f, P.w - 280, 0, 276, 66, tr("Позвать друга"), "main", Social.invite, { icon = "friend", name = "invite", size = 22 })
		y = 78
	end
	local gap = 10
	local w = (P.w - gap) / 2
	for n, x in list do
		local row = Ui.frame(P.f, (n - 1) % 2 * (w + gap), y + (n - 1) // 2 * 62, w, 56, C.plate2, 6, { Name = `player-{x.user}` })
		Ui.frame(row, 0, 0, 7, 56, State.color(x.ai), 4)
		if x.friend then
			Ui.icon(row, 16, 15, 26, "friend", State.color())
		end
		local left = if x.friend then 50 else 18
		Ui.text(row, left, 0, w - left - 142, 56, x.nick, 20, C.text, "bold")
		local sent = (asked[x.user] or 0) > State.now()
		local off = x.busy or sent
		Ui.button(row, w - 136, 2, 134, 52, if sent then tr("Позвали") elseif x.busy then tr("Занят") else tr("Вызвать"), if x.friend then "main" else "label", function()
			if not off then
				asked[x.user] = State.now() + 20
				State.go("challenge", x.user)
				P.redraw()
			end
		end, { name = `call-{x.user}`, off = off })
	end
	if (State.me.friends or 0) > 0 then
		Ui.icon(P.f, 4, P.h - 46, 26, "token", State.color())
		Ui.text(P.f, 40, P.h - 62, P.w - 330, 58, tr("Друг рядом: токенов больше на {n} %", { n = 10 }), 20, C.text, "bold")
	end
	if any then
		Ui.button(P.f, P.w - 280, P.h - 62, 276, 58, tr("Позвать друга"), "plain", Social.invite, { icon = "friend", name = "invite" })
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
