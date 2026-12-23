--!strict
-- Какой клип играет морж на каждое действие сервера и когда в нём удар.
local HostClips = require("../src/client/HostClips")

-- Клипы, которые есть у настоящей модели.
local ALL = "look lookR stare nod take carryback putback sitdown standup sip yawn tea soup telescope clock accordion bed search hiccup inhale sneeze greet wave "
	.. "swim wade ram slip_chase reel surge rage gulp ram_ready ram_stun miss rope_cut grab_miss farewell idle walk run special attack"

local function maker(without: string?): any
	local set: { [string]: boolean } = {}
	for name in ALL:gmatch("%S+") do
		set[name] = name ~= without
	end
	return HostClips.new(function(name: string): boolean
		return set[name] == true
	end)
end

local function scene(o: any): any
	local s: any = { now = 0, act = "idle", start = 0, speed = 0, depth = 0, slip = false, seat = 0 }
	for k, v in o do
		s[k] = v
	end
	return s
end

return function(t: any)
	local function name(clips: any, o: any): string
		local full = HostClips.choose(clips, scene(o))
		return if full then full.name else "—"
	end

	t.test("every act of the house has its clip, an unknown one walks", function()
		local want = {
			greet = "greet", rage = "rage", gulp = "gulp", miss = "miss", farewell = "farewell", grabmiss = "grab_miss", wave = "wave",
			hiccup = "hiccup", inhale = "inhale", sneeze = "sneeze", search = "search", stare = "stare", reel = "reel", thanks = "nod",
			idle = "—", walk = "—", take = "—", putback = "—", ["нет такого"] = "—",
		}
		for act, clip in want do
			t.eq(name(maker(), { act = act, start = 10, now = 10.1, finish = 14 }), clip, act)
		end
		for _, chore in { "tea", "soup", "telescope", "clock", "bed" } do
			local c = HostClips.choose(maker(), scene({ act = "chore", chore = chore, start = 10, now = 12, finish = 20 }))
			t.eq({ c.name, c.start, c.finish }, { chore, 10, 20 })
		end
		t.eq(name(maker(), { act = "chore", chore = "уборка", start = 10, now = 12 }), "—")
		t.eq(name(maker("rage"), { act = "rage", start = 10, now = 11 }), "—", "нет клипа — просто стоит")
	end)

	t.test("thanks waits for its own clip", function()
		local clips = HostClips.new(function(): boolean
			return true
		end)
		t.eq(name(clips, { act = "thanks", start = 0, now = 1 }), "thanks")
	end)

	t.test("he asks over his shoulder while the chore goes on", function()
		local clips = HostClips.new(function(): boolean
			return true
		end)
		local function both(o: any): { string }
			local full, upper = HostClips.choose(clips, scene(o))
			return { if full then full.name else "—", if upper then upper.name else "—" }
		end
		local chore = { act = "chore", chore = "soup", start = 10, finish = 20, now = 13, asked = 12.8 }
		t.eq(both(chore), { "soup", "ask" })
		local _, ask = HostClips.choose(clips, scene(chore))
		t.eq({ ask.start, ask.upper }, { 12.8, true })
		chore.now = 15
		t.eq(both(chore), { "soup", "—" }, "позвал и работает дальше")
		t.eq(both({ act = "look", start = 13, finish = 16, now = 13.5, asked = 12.8, side = 1 }), { "look", "—" }, "оглядывается обеими руками")
	end)

	t.test("he sits down before the sip and before the accordion, gets up after the yawn", function()
		local clips = maker()
		t.eq(name(clips, { act = "walk", start = 0, now = 3 }), "—")
		t.eq(name(clips, { act = "sip", start = 4, finish = 7, now = 4.1, seat = 0.1 }), "sitdown")
		t.eq(name(clips, { act = "sip", start = 4, finish = 7, now = 4.9, seat = 1 }), "sitdown")
		local sip = HostClips.choose(clips, scene({ act = "sip", start = 4, finish = 7, now = 5.1, seat = 1 }))
		t.eq({ sip.name, sip.finish, sip.stay }, { "sip", 7, true })
		local yawn = HostClips.choose(clips, scene({ act = "yawn", start = 7, finish = 13, now = 7.05, seat = 1 }))
		t.eq({ yawn.name, yawn.start }, { "yawn", 7 }, "второй раз не садится")
		t.eq(name(clips, { act = "yawn", start = 7, finish = 13, now = 13.2, seat = 1 }), "yawn", "до конца сидит")
		t.eq(name(clips, { act = "walk", start = 13.3, now = 13.35, seat = 0.97 }), "standup")
		t.eq(name(clips, { act = "walk", start = 13.3, now = 14.1, seat = 0.05 }), "standup")
		t.eq(name(clips, { act = "walk", start = 13.3, now = 14.4 }), "—")

		clips = maker()
		HostClips.choose(clips, scene({ act = "walk", start = 0, now = 1 }))
		t.eq(name(clips, { act = "chore", chore = "accordion", start = 2, finish = 11, now = 2.5, seat = 0.6 }), "sitdown")
		local play = HostClips.choose(clips, scene({ act = "chore", chore = "accordion", start = 2, finish = 11, now = 3.2, seat = 1 }))
		t.eq({ play.name, play.start, play.finish }, { "accordion", 3, 11 })
		t.eq(name(clips, { act = "look", start = 11, finish = 14, now = 11.3, seat = 0.6, side = 1 }), "standup")
		t.eq(name(clips, { act = "look", start = 11, finish = 14, now = 12.3, side = 1 }), "look")
	end)

	t.test("someone took the Heart while he was in the chair: he breathes in sitting", function()
		local clips = maker()
		HostClips.choose(clips, scene({ act = "yawn", start = 0, finish = 6, now = 1, seat = 1 }))
		local full, upper = HostClips.choose(clips, scene({ act = "inhale", start = 3, finish = 7, now = 4, seat = 1 }))
		t.eq(full.name, "sitdown")
		t.truthy(full.stay, "не вскакивает")
		t.eq({ upper.name, upper.start, upper.finish }, { "inhale", 3, 7 })
	end)

	t.test("he looks first where the server does", function()
		for side, clip in { [1] = "look", [-1] = "lookR" } :: { [number]: string } do
			local clips = maker()
			t.eq(name(clips, { act = "look", start = 5, finish = 8, now = 5.1 }), "—", "сторону ещё не видно")
			t.eq(name(clips, { act = "look", start = 5, finish = 8, now = 5.5, side = side }), clip)
			t.eq(name(clips, { act = "look", start = 5, finish = 8, now = 7, side = -side }), clip, "посреди взгляда не меняет")
		end
		local c = maker()
		local two = HostClips.choose(c, scene({ act = "look", start = 5, finish = 7, now = 5.8, side = 1 }))
		-- у сервера крайние углы на 0,4 и 0,94 срока, в клипе — около 1,1 и 2,4 с
		local at: { [string]: number } = {}
		for _, knot in two.path do
			at[string.format("%.2f", knot[1])] = knot[2]
		end
		t.eq(at["5.80"], 1.1)
		t.near(at["6.88"], 2.4, 0.05)
		t.eq(name(maker(), { act = "look", start = 5, finish = 9, now = 6, side = 1, target = true }), "—", "смотрит на новичка, а не по сторонам")
	end)

	t.test("a polite guest gets a nod", function()
		local clips = maker()
		t.eq(name(clips, { act = "stare", start = 5, now = 6 }), "stare")
		local nod = HostClips.choose(clips, scene({ act = "stare", start = 5, finish = 9.5, now = 7.1 }))
		t.eq({ nod.name, nod.start }, { "nod", 7 })
		clips = maker()
		HostClips.choose(clips, scene({ act = "stare", start = 5, now = 6 }))
		t.eq(name(clips, { act = "stare", start = 5, finish = 7.8, now = 7.05 }), "stare", "спрятались: просто отвернулся")
	end)

	t.test("the thing is taken and put back with the hands while the legs walk", function()
		local clips = maker()
		local function upper(o: any): any
			local _, u = HostClips.choose(clips, scene(o))
			return u
		end
		t.eq(upper({ act = "take", start = 5, now = 5.1, speed = 14, reach = 2 }), nil)
		local bend = upper({ act = "take", start = 5, now = 6, speed = 14, reach = 0.5 })
		t.eq({ bend.name, bend.start, bend.upper }, { "take", 6, true })
		t.near(bend.hit, 6.5, 1e-6)
		local grab = upper({ act = "putback", start = 6.55, now = 6.6, speed = 6, took = 6.55, reach = 5 })
		t.eq({ grab.name, grab.start, grab.hit }, { "take", 6, 6.55 })
		local carry = upper({ act = "putback", start = 6.55, now = 8, speed = 6, took = 6.55, reach = 3 })
		t.eq({ carry.name, carry.gait, carry.upper }, { "carryback", true, true })
		local set = upper({ act = "putback", start = 6.55, now = 11, speed = 6, took = 6.55, reach = 0.4 })
		t.eq({ set.name, set.start }, { "putback", 11 })
		local last = upper({ act = "walk", start = 11.4, now = 11.5, speed = 6, took = 6.55, put = 11.4 })
		t.eq({ last.name, last.start, last.hit }, { "putback", 11, 11.4 })
		t.eq(upper({ act = "walk", start = 11.4, now = 12.4, speed = 6, took = 6.55, put = 11.4 }), nil)
	end)

	t.test("attacks land on the hit; from the water he rises first", function()
		local function attack(kind: string): any
			return { kind = kind, start = 20, hit = 21.7, seq = 1, x = 0, z = 0, yaw = 0, len = 45 }
		end
		-- стоя на полу
		local slam = HostClips.choose(maker(), scene({ act = "slam", start = 20, now = 20.1, attack = attack("slam") }))
		t.eq({ slam.name, slam.start, slam.hit }, { "special", 20, 21.7 })
		local rope = HostClips.choose(maker(), scene({ act = "rope", start = 20, now = 20.1, attack = attack("rope") }))
		t.eq({ rope.name, rope.start, rope.hit }, { "attack", 20, 21.7 })
		-- с плаву
		for kind, w in { slam = { "special", 0.4 }, rope = { "attack", 0.5 } } :: { [string]: { any } } do
			local clips = maker()
			local up = HostClips.choose(clips, scene({ act = kind, start = 20, now = 20.1, depth = 7, attack = attack(kind) }))
			t.eq({ up.name, up.start }, { "surge", 20 })
			local hit = HostClips.choose(clips, scene({ act = kind, start = 20, now = 20.6, depth = 7, attack = attack(kind) }))
			t.eq({ hit.name, hit.start, hit.hit }, { w[1], 20 + w[2], 21.7 })
		end
		-- волна отыгрывает и после удара, канат сразу сменяется
		local clips = maker()
		HostClips.choose(clips, scene({ act = "slam", start = 20, now = 20.6, attack = attack("slam") }))
		t.eq(name(clips, { act = "idle", start = 22.6, now = 22.7 }), "special")
		t.eq(name(clips, { act = "idle", start = 22.6, now = 23.5 }), "—")
		clips = maker()
		HostClips.choose(clips, scene({ act = "ram", start = 20, now = 20.6, attack = attack("ram"), depth = 7 }))
		t.eq(name(clips, { act = "ram", start = 20, now = 21, attack = attack("ram"), depth = 7 }), "ram_ready")
		local go = HostClips.choose(clips, scene({ act = "ram", start = 20, now = 21.8, attack = attack("ram"), depth = 7 }))
		t.eq({ go.name, go.start, go.loop }, { "ram", 21.7, true })
	end)

	t.test("what follows an attack is what the server says", function()
		local function after(kind: string, act: string, why: string?): string
			local clips = maker()
			local a = { kind = kind, start = 20, hit = 21, seq = 1, x = 0, z = 0, yaw = 0, len = 20 }
			HostClips.choose(clips, scene({ act = kind, start = 20, now = 20.5, attack = a, depth = 6 }))
			return name(clips, { act = act, start = 22, finish = 24, now = 22.2, why = why, depth = 6 })
		end
		t.eq(after("ram", "stun", "wall"), "ram_stun")
		t.eq(after("rope", "stun", "rope"), "rope_cut")
		t.eq(after("ram", "miss"), "miss")
		t.eq(after("rope", "miss"), "miss")
		t.eq(after("rope", "gulp"), "gulp")
		t.eq(after("ram", "idle"), "swim", "попал — просто плывёт дальше")
	end)

	t.test("water: he runs, wades, crawls or swims, and the legs keep up", function()
		local function water(depth: number, speed: number, slip: boolean?): any
			return HostClips.choose(maker(), scene({ act = "swim", start = 1, now = 2, depth = depth, speed = speed, slip = slip == true }))
		end
		t.eq(water(0.5, 11.5), nil)
		t.eq(water(1.6, 11.5).name, "wade")
		t.near(water(1.6, 11.5).rate, 1, 1e-6)
		t.eq(water(4, 11).name, "wade")
		t.eq(water(2.5, 20).name, "slip_chase")
		t.eq(water(7, 20).name, "swim")
		t.near(water(7, 20).rate, 1, 1e-6)
		t.truthy(water(7, 0).rate > 0.2, "на месте тоже гребёт")
		t.eq(water(2, 18, true).name, "slip_chase")
		-- у самой границы не мечется
		local clips, n, was = maker(), 0, ""
		for i = 0, 40 do
			local now = name(clips, { act = "swim", start = 1, now = 2 + i * 0.1, depth = 3 + 0.2 * (i % 2), speed = 14 + (i % 3) })
			n += if now ~= was then 1 else 0
			was = now
		end
		t.truthy(n <= 2, `переключений {n}`)
	end)

	t.test("on the slip the blow plays half a second and the chase goes on", function()
		local clips = maker()
		local a = { kind = "slam", start = 20, hit = 21.7, seq = 3, x = 0, z = 0, yaw = 0, len = 0 }
		HostClips.choose(clips, scene({ act = "slam", start = 20, now = 20.6, attack = a, slip = true, depth = 2, speed = 14 }))
		t.eq(name(clips, { act = "swim", start = 21.7, now = 22, attack = a, slip = true, depth = 2, speed = 14 }), "special")
		t.eq(name(clips, { act = "swim", start = 21.7, now = 22.4, attack = a, slip = true, depth = 2, speed = 14 }), "slip_chase")
	end)

	t.test("the end: he looks into the empty fist and then waves", function()
		t.eq(name(maker(), { act = "grabmiss", start = 5, now = 6 }), "grab_miss")
		local wave = HostClips.choose(maker(), scene({ act = "grabmiss", start = 5, now = 11 }))
		t.eq({ wave.name, wave.start }, { "wave", 10 })
		t.eq(name(maker(), { act = "farewell", start = 5, now = 6 }), "farewell")
	end)
end
