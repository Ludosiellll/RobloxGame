--!strict
-- «Я с мечом»: вид игрока Roblox доходит до обоих клиентов, до записи и до альбома. Слова «я» и лишних данных об игроке никто не получает.
local Avatar = require("../src/shared/core/Avatar") :: any
local Kit = require("./FightKit") :: any
local Lexicon = require("../src/shared/core/Lexicon") :: any
local Public = require("../src/shared/core/Public") :: any
local Recipe = require("../src/shared/Recipe") :: any
local Rigs = require("./Rigs") :: any

local ANN = { HeadColor = "#7c5c46", TorsoColor = "#3355ff", LeftLegColor = "#222222", Shirt = 0, Pants = 555, GraphicTShirt = 0, HairAccessory = "", has = {} }
local SEEN = { skin = "#7c5c46", shirt = "#3355ff", style = "bald" } -- штаны — картинка: их цвет без загрузки не узнать

return function(t: any)
	local k = Kit(t)
	local Rig = Rigs.load("src/shared/Rig")
	local function opens(c: any): { any }
		local out = {}
		for _, x in c.log do
			if x[1] == "open" then
				table.insert(out, x[2])
			end
		end
		return out
	end
	local function side(m: any, user: number): any
		return if m.a.user == user then m.a else m.b
	end

	t.test("вид: только пять знакомых полей, цвета и причёска по образцу", function()
		t.eq(Avatar.clean({ skin = "#AABBCC", hair = "red", shirt = 5, pants = "#11223", style = "wig", user = 7 }), { skin = "#aabbcc" })
		t.eq(Avatar.clean("#aabbcc"), nil)
		t.eq(Avatar.clean({}), {})
	end)

	t.test("запись хранит «я», чужие слова — нет", function()
		for from, to in { ["я"] = "я", ["Я с мечом"] = "я с мечом", ["me with a sword"] = "me with a sword", ["я Зюзя с мечом"] = "я … с мечом", ["огненный кот"] = "огненный кот" } do
			local kept = Avatar.keep(from, Public.text)
			t.eq(kept, to, from)
			t.eq(Lexicon.parse(kept).me, Lexicon.parse(from).me, from)
		end
	end)

	t.test("рецепт: вид едет только с «я», у автора и зрителя один боец", function()
		local a = { skin = "#7c5c46", shirt = "#3355ff" }
		t.eq((Public.recipe(Recipe.new("огненный кот", { avatar = a })) :: any).avatar, nil)
		t.eq((Public.recipe(Recipe.new("я с мечом")) :: any).avatar, {}) -- вид не узнали: обычный человек
		local shown: any = Public.recipe(Recipe.new("я с мечом", { avatar = a }))
		t.eq({ shown.me, shown.avatar }, { true, a } :: any)
		local author = table.clone(shown)
		author.prompt = "я с мечом"
		for _, r in { shown, author } do
			local f = Recipe.build(r)
			t.eq({ f.me, f.avatar, f.id }, { true, a, "человек" } :: any)
			t.truthy(#Rig.build(f).pieces > 5)
		end
		local other = table.clone(shown)
		other.avatar = { skin = "#ffffff" }
		t.eq((Recipe.build(other) :: any).avatar.skin, "#ffffff") -- в памяти рецептов виды не путаются
		t.eq((Recipe.build(Recipe.new("огненный кот", { avatar = a })) :: any).avatar, nil)
	end)

	t.test("бой: вид у обоих клиентов, у обычного промпта его нет; запись дерётся в том же виде", function()
		local e = k.arena({ avatars = { [1] = ANN } })
		k.skilled(e, 1)
		k.skilled(e, 2)
		k.skilled(e, 3)
		local a = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru", say = function()
			return "я с мечом"
		end })
		local b = k.fighter(e, { id = 2, name = "Bob", locale = "ru-ru", say = function()
			return "огненный кот"
		end })
		e:run(2)
		t.eq(a.me.avatar, SEEN) -- альбом рисует «я» по своему снимку
		t.eq(b.me.avatar, nil)
		k.act(a, "queue", true)
		k.act(b, "queue", true)
		k.till(e, b, "done", 200)
		for _, c in { a, b } do
			local m = opens(c)[1] -- дальше проигравший обязан сменить бойца
			t.eq(side(m, 1).avatar, SEEN)
			t.eq((Recipe.build(side(m, 1)) :: any).avatar, SEEN)
			t.eq({ side(m, 2).me, side(m, 2).avatar }, {})
		end
		t.eq(side(opens(b)[1], 1).prompt, "с мечом")
		k.act(a, "leave")
		k.act(b, "leave")
		e:run(6)
		b.play = false
		local c = k.fighter(e, { id = 3, name = "Cat", locale = "ru-ru" })
		k.act(c, "queue", true)
		k.till(e, c, "done", 200)
		local first = #opens(c)
		local foe = opens(c)[1].b
		if foe.nick ~= "Ann" then -- записей две, порядок случайный: вторая — следующим боем
			k.act(c, "leave")
			e:run(6)
			k.act(c, "queue", true)
			k.till(e, c, "write", 20)
			k.till(e, c, "done", 200)
			foe = opens(c)[first + 1].b
		end
		t.eq({ foe.nick, foe.ghost, foe.me, foe.avatar }, { "Ann", true, true, SEEN } :: any)
		t.truthy(not foe.prompt:find("я ", 1, true), foe.prompt)
		k.clean(e)
	end)

	t.test("запись из хранилища: вид цел, мусор отброшен", function()
		local e = k.arena({ avatars = { [1] = ANN } })
		k.skilled(e, 9)
		local c = k.fighter(e, { id = 9, name = "New", locale = "ru-ru" })
		e.stores["prompts_ghosts/global"] = { u1 = { u = 1, nick = "Ann", ai = "gpd", lang = "ru", ps = { "я" }, avatar = { skin = "#7c5c46", hair = "x", nick = "Ann" } } }
		k.on(e, function(need: any)
			local player = need("Seat").user(9).player
			need("Ghosts").of(player, 1)
		end)
		e:run(2)
		local who
		k.on(e, function(need: any)
			who = need("Ghosts").of(need("Seat").user(9).player, 1)
		end)
		e:run(2)
		t.eq({ who.prompts, who.avatar }, { { "я" }, { skin = "#7c5c46" } } :: any)
		t.truthy(c.me)
		k.clean(e)
	end)

	t.test("Roblox не ответил или тянет: вход и бой не ждут", function()
		for _, o in { { avatars = {} }, { avatars = { [1] = ANN }, avatarWait = 500 } } :: { any } do
			local e = k.arena(o)
			k.skilled(e, 1)
			local a = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru", say = function()
				return "я"
			end })
			t.truthy(a.me.ready)
			k.act(a, "story")
			k.till(e, a, "done", 200)
			local r = side(opens(a)[1], 1)
			t.eq({ r.me, r.avatar, a.me.avatar }, { true, {}, nil } :: any)
			t.truthy(e.avatarAsked <= 3)
			k.clean(e)
		end
	end)

	t.test("охранник на участке виден всем в том же виде", function()
		local e = k.arena({ avatars = { [1] = ANN } })
		k.skilled(e, 1, { album = { { p = "я с мечом", n = 1, w = 1, ai = "gpd" }, { p = "огненный кот", n = 1, w = 1, ai = "gpd" } }, guards = { "я с мечом" } })
		local a, b = k.fighter(e, { id = 1, name = "Ann", locale = "ru-ru" }), k.fighter(e, { id = 2, name = "Bob", locale = "ru-ru" })
		e:run(3)
		local function plot(): any
			local found
			for _, x in b.worlds do
				if x[1] == "plot" and x[3] and x[3].user == 1 then
					found = x[3]
				end
			end
			return found
		end
		t.eq(plot().face, SEEN)
		t.truthy(not plot().guard:find("я ", 1, true))
		k.act(a, "guard", 2)
		e:run(3)
		t.eq({ plot().guard, plot().face }, { "огненный кот", nil })
		k.clean(e)
	end)
end
