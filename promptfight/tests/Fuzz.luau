--!strict
-- Случайные игроки жмут всё, что видят. Ошибок быть не должно, и никто не должен застрять.
local Kit = require("./PlayKit") :: any
local Stage = require("./Stage") :: any

return function(t: any, SEED: number)
	local k = Kit(t)
	local WORDS = { "огненный", "дракон", "кот", "с", "мечом", "гигантская", "пицца", "робот", "ice", "duck", "tank", "laser", "абракадабра", "badword", "торнадо", "ракета", "щит", "лечение", "!!!", "42" }
	for seed = SEED, SEED do
		t.test(`случайные игроки, раз {seed}`, function()
			local r = Stage.Random.new(seed * 77)
			local e = Stage.new({ published = true, fps = 15 })
			-- не с нуля: чтобы сразу были открыты заказы, альбом, магазин и бой с людьми
			e.stores["PromptFight_v1"] = {}
			for _, s in e.stores do
				for i = 1, 3 do
					s[`p{100 + i}`] = { at = 0, data = { ai = if i == 2 then "claw" else "gpd", coins = 900 * i, up = { context = i, size = 3, training = 4 - i, gpu = 2 }, version = i, rung = i * 3, fights = 9, wins = 5, cups = 12, album = { { p = "злой кот", n = 2, w = 1 }, { p = "ice duck", n = 1, w = 1 } } } }
				end
			end
			local list = {}
			for i = 1, 3 do
				list[i] = e:join({ name = `P{i}`, id = 100 + i, locale = if i % 2 == 0 then "en-us" else "ru-ru", touch = i == 2, ping = ({ 0.03, 0.12, 0.3, 0.06 })[i] })
			end
			local pressed: { [string]: number } = {}
			-- у каждого свои экраны, которые он откроет, как только увидит кнопку; остальное — как попало
			local plan = { { "queue", "work" }, { "shop", "lab" }, { "album", "walk" } }
			local next_ = 4
			local gone = 0
			e:run(120, function()
				if e.t < next_ then
					return false
				end
				next_ = e.t + 0.45
				for i, c in list do
					if r:NextNumber() < 0.35 then
						continue
					end
					local buttons = c:find(function(d: any)
						return d.desc.isa.TextButton and d.props.Active ~= false
					end)
					local want = plan[i][1]
					local goal = want and Stage.button(c, want)
					if goal then
						table.remove(plan[i], 1)
						pressed[want] = (pressed[want] or 0) + 1
						c:click(goal)
						continue
					end
					local box = Stage.button(c, "prompt")
					if box and r:NextNumber() < 0.8 then
						local s = {}
						for _ = 1, r:NextInteger(1, 4) do
							table.insert(s, WORDS[r:NextInteger(1, #WORDS)])
						end
						c:type(box, table.concat(s, " "), r:NextNumber() < 0.3)
						local send = Stage.button(c, "send")
						if send then
							c:click(send)
							pressed.send = (pressed.send or 0) + 1
						end
					elseif #buttons > 0 then
						local b = buttons[r:NextInteger(1, #buttons)]
						pressed[b.name] = (pressed[b.name] or 0) + 1
						c:click(b)
					end
				end
				-- один уходит посреди всего и возвращается
				if gone < 2 and r:NextNumber() < 0.02 then
					gone += 1
					e:leave(list[3])
					list[3] = e:join({ name = "P3", id = 103, locale = "ru-ru", ping = 0.3 })
				end
				return false
			end)
			local names = {}
			for name, n in pressed do
				table.insert(names, `{name} {n}`)
			end
			table.sort(names)
			print(table.concat(names, ", "))
			t.eq(Stage.errors(e), "")
			for _, name in { "send", "queue", "work", "shop", "lab", "album", "walk" } do
				t.truthy((pressed[name] or 0) > 0, `ни разу не нажали {name}`)
			end
			for i, c in list do
				t.truthy(#c:find(function(d: any)
					return d.desc.isa.TextButton
				end) > 0 or e:run(75, function()
					return #c:find(function(d: any)
						return d.desc.isa.TextButton
					end) > 0
				end), `игрок {i} остался без кнопок: {k.texts(c)}`)
			end
		end)
	end
end
