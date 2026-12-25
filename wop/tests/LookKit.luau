--!strict
-- Помощники проверок вида: вошёл игрок с базой, нажал, все надписи читаются. Общие для Look, Cup и Wide.
local Instances = require("../../roblox/tests/engine/Instances") :: any
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any
local Widths = require("../src/client/Widths") :: any

local FRIENDS = { [22] = true }
Instances.class("Player").IsFriendsWithAsync = function(_d: any, id: number): boolean
	return FRIENDS[id] == true
end

return function(t: any): any
	local k = Kit(t)
	local L: any = { k = k, w = 844, h = 390 } -- w, h — экран тех, кто войдёт
	local OLD = {
		ai = "claw", gen = 6, tokens = 4310, shadow = 9, fights = 20, wins = 12, floors = 2, step = 60, rung = 7, cups = 5, bank = 800,
		slots = { ["1-compute-1"] = "c_tower", ["1-power-1"] = "w_panel" }, credits = { bossword = 1, bossback = 1, rain = 1 }, daily = { day = 0, streak = 3, gift = 0 },
		album = { { p = "огненный дракон с мечом", n = 5, w = 4, ai = "claw" }, { p = "сонный кот в шапке", n = 3, w = 2, ai = "claw" }, { p = "бабушка с половником", n = 6, w = 5, ai = "claw" } }, guards = { "огненный дракон с мечом" },
	}
	local function patch(): any
		return { ["src/shared/data/Ids.luau"] = function()
			return "return { double = 11, nightshift = 12, gold = 13, album = 14, skins = 15, finishers = 16, starter = 17, tokens1 = 18, tokens2 = 19, tokens3 = 20, train10 = 21, train60 = 22, train480 = 23, night2 = 24, bossback = 25, bossword = 26, rain = 27, gift = 28, theme = 29, birthbolt = 31, birthdrone = 32, birthcake = 33, birthglitch = 34, winstatue = 35, windisco = 36, winufo = 37 } :: any"
		end }
	end
	local function game_(): any
		return Stage.new({ published = true, owns = {}, patch = patch() })
	end
	local function join(e: any, id: number, more: any?, lang: string?): any
		local d = table.clone(OLD) :: any
		for key, v in more or {} do
			d[key] = v
		end
		k.put(e, id, d)
		local c = e:join({ name = `P{id}`, id = id, locale = lang or "ru-ru", touch = L.h < 500, viewport = Stage.Engine.Data.v2(L.w, L.h) })
		t.truthy(e:run(20, function(): boolean
			return Stage.button(c, "story") ~= nil
		end), "база")
		e:run(0.6)
		return c
	end
	local function press(e: any, c: any, name: string)
		local b = Stage.button(c, name)
		t.truthy(b, `кнопка {name}: {k.texts(c)}`)
		c:click(b)
		e:run(0.4)
	end
	local function need(c: any, name: string): any
		return c.world:require(c.world:service("Players").proxy.LocalPlayer.PlayerScripts.Client[name], nil)
	end
	local function lines(s: string, size: number, style: string, w: number): number
		local n, line = 0, ""
		for _, part in s:split("\n") do
			n += 1
			line = ""
			for _, word in part:split(" ") do
				local try = if line == "" then word else line .. " " .. word
				if line ~= "" and Widths(try, size, style) > w then
					n += 1
					line = word
				else
					line = try
				end
				if Widths(line, size, style) > w + 2 then
					n += 99 -- слово шире места
				end
			end
		end
		return n
	end
	-- все видимые надписи: кегль и влезает ли
	local function readable(c: any, where: string)
		for _, d in c:find(function(d: any): boolean
			return d.desc.isa.TextLabel and #(d.proxy.Text :: string) > 0 and d.proxy.TextTransparency < 0.9
		end) do
			local p = d.proxy
			local s: string, size: number = p.Text, p.TextSize
			t.truthy(size >= (if d.name == "Note" then 16 else 20), `{where}: «{s}» — {size}`)
			local font = p.FontFace
			local style = if tostring(font.Family):find("Mono") then "mono" elseif font.Weight.Value >= 800 then "black" elseif font.Weight.Value >= 700 then "bold" else "body"
			local w, h = p.Size.X.Offset + p.Size.X.Scale * 9999, p.Size.Y.Offset + p.Size.Y.Scale * 9999
			if p.TextWrapped then
				local n = lines(s, size, style, w)
				t.truthy(n * size * 1.17 <= h + 6, `{where}: «{s}» не влезает: строк {n}, место {w}×{h}, кегль {size}`)
			elseif d.name ~= "Nick" then -- чужое имя бывает любой длины: в тесной сетке его хвост уходит в многоточие
				t.truthy(Widths(s, size, style) <= w + 3, `{where}: «{s}» обрезано: {math.floor(Widths(s, size, style))} > {w}`)
			end
		end
	end
	local function numbers(c: any): (number, string)
		local seen = {}
		for _, d in c:find(function(d: any): boolean
			return d.desc.isa.TextLabel
		end) do
			for x in (d.proxy.Text :: string):gsub("\u{A0}", ""):gmatch("%d[%d:,%.]*") do
				table.insert(seen, x)
			end
		end
		return #seen, table.concat(seen, " ")
	end
	-- все кнопки целиком на экране; в листалках — не проверяем, их двигают пальцем
	local function inside(c: any, where: string)
		for _, d in c:find(function(d: any): boolean
			return d.desc.isa.TextButton
		end) do
			local up, list = d.proxy.Parent, false
			while up do
				list = list or up:IsA("ScrollingFrame")
				up = up.Parent
			end
			local at, size, view = d.proxy.AbsolutePosition, d.proxy.AbsoluteSize, c.world.viewport
			if not list then
				t.truthy(at.X >= -1 and at.Y >= -1 and at.X + size.X <= view.X + 1 and at.Y + size.Y <= view.Y + 1, `{where}: кнопка {d.name} за краем: {at.X},{at.Y} {size.X}×{size.Y} на {view.X}×{view.Y}`)
			end
		end
	end
	-- кнопка не лежит на других
	local function alone(c: any, name: string)
		local b = Stage.button(c, name)
		t.truthy(b, `нет {name}`)
		local a, s = b.proxy.AbsolutePosition, b.proxy.AbsoluteSize
		for _, d in c:find(function(d: any): boolean
			return d.desc.isa.TextButton and d ~= b
		end) do
			local p, q = d.proxy.AbsolutePosition, d.proxy.AbsoluteSize
			t.truthy(p.X >= a.X + s.X - 1 or a.X >= p.X + q.X - 1 or p.Y >= a.Y + s.Y - 1 or a.Y >= p.Y + q.Y - 1, `{name} лежит на {d.name}`)
		end
	end

	local PAGES: { { any } } = {
		{ "menu" }, { "buy", "1-compute-1" }, { "buy", "2-compute-2" }, { "buy", "1-cool-1" }, { "buy", "1-decor-1" }, { "floor" }, { "train" }, { "train", "skills" }, { "night" }, { "album" }, { "ladder" }, { "daily" }, { "week" },
		{ "shop" }, { "shop", "double" }, { "cage" }, { "gift" }, { "codes" }, { "settings" }, { "looks" }, { "friends" }, { "season" }, { "dealer" }, { "round" }, { "round", "themes" }, { "marks" }, { "words" }, { "guest" },
	}
	L.PAGES = PAGES
	-- «Пока без базы» открыта только гостю: у кого база есть, у того она сама закрывается (проверяет Rally.spec).
	function L.suit(S: any, page: string)
		S.me.guest = if page == "guest" then true else nil
	end
	L.patch, L.game, L.join, L.press, L.need, L.readable, L.numbers, L.inside, L.alone = patch, game_, join, press, need, readable, numbers, inside, alone
	return L
end
