--!strict
-- Картинки эффектов в лавке: у каждого пропуска своя миниатюра Roblox на всю плитку; нет номера — прежняя картинка из атласа.
local LookKit = require("./LookKit") :: any
local Stage = require("./Stage") :: any
local KEYS = { "birthbolt", "birthdrone", "birthcake", "birthglitch", "winstatue", "windisco", "winufo" }

return function(t: any)
	local L = LookKit(t)
	local function shop(numbers: boolean, arg: string?): (any, any)
		local bare = function()
			return "return { double = 11 } :: any" -- товар есть, а номера в data/Ids ещё нет
		end
		local e = if numbers then L.game() else Stage.new({ published = true, owns = {}, patch = { ["src/shared/data/Ids.luau"] = bare } })
		local c = L.join(e, 1)
		local S, Hud = L.need(c, "State"), L.need(c, "Hud")
		for _, key in KEYS do
			S.me.goods[key] = { price = 69 }
		end
		S.me.goods.theme = { price = 79 }
		Hud.open("shop", arg)
		e:run(0.6)
		return e, c
	end
	local function covers(c: any): { any }
		return c:find(function(d: any): boolean
			return d.name:sub(1, 6) == "cover-"
		end)
	end
	t.test("у семи эффектов свои картинки во всю ширину карточки, у остального — атлас", function()
		local e, c = shop(true)
		local seen: { [string]: boolean } = {}
		for _, d in covers(c) do
			local key = d.name:sub(7)
			local id = tostring(d.proxy.Image):match("^rbxthumb://type=GamePass&id=(%d+)&w=150&h=150$")
			t.truthy(id, tostring(d.proxy.Image))
			t.eq(seen[id :: string], nil)
			seen[id :: string] = true
			t.truthy(table.find(KEYS, key), key)
			t.eq(d.proxy.AbsoluteSize.X, d.proxy.Parent.AbsoluteSize.X)
			t.truthy(d.proxy:FindFirstChildOfClass("UICorner"))
		end
		t.eq(#covers(c), #KEYS)
		local theme = Stage.button(c, "goods-theme")
		t.truthy(theme.proxy:FindFirstChild("art-boss", true), "тема раунда: миниатюр товаров в документации нет")
		L.readable(c, "лавка")
		t.eq(Stage.errors(e), "")
	end)
	t.test("эффект крупно и без номера", function()
		local e, c = shop(true, "birthcake")
		t.eq(#covers(c), 1)
		L.readable(c, "крупно")
		t.eq(Stage.errors(e), "")
		e, c = shop(false)
		t.eq(#covers(c), 0)
		t.truthy(Stage.button(c, "goods-winufo").proxy:FindFirstChild("art-scenes", true))
		t.eq(Stage.errors(e), "")
	end)
end
