--!strict
-- Правила на Luau и в браузерной пробе обязаны совпадать до числа: образцы пишет tools/gen.mjs.
local fs = require("@lune/fs") :: any
local serde = require("@lune/serde") :: any
local Fight = require("../src/shared/core/Fight")
local Lexicon = require("../src/shared/core/Lexicon")
local Rng = require("../src/shared/core/Rng")
local Rules = require("../src/shared/core/Rules")
local Text = require("../src/shared/core/Text")
local Work = require("../src/shared/core/Work")

local here = (debug.info(1, "s") :: string):gsub("^%[string \"", ""):gsub("\"%]$", ""):gsub("Golden%.spec%.?l?u?a?u?$", "")
local G = serde.decode("json", fs.readFile(here .. "golden.json")) :: any

local function same(a: any, b: any, path: string)
	if type(b) == "table" and type(a) == "table" then
		for k, v in b do
			same(a[k], v, `{path}.{k}`)
		end
		for k, v in a do
			if b[k] == nil and v ~= nil then
				error(`{path}.{k}: лишнее {tostring(v)}`, 0)
			end
		end
	elseif type(a) == "number" and type(b) == "number" then
		if math.abs(a - b) > 1e-9 then
			error(`{path}: {a} вместо {b}`, 0)
		end
	elseif a ~= b then
		error(`{path}: {tostring(a)} вместо {tostring(b)}`, 0)
	end
end

return function(t: any)
	local specs = {}
	for i, p in G.prompts do
		local up = G.ups[(i - 1) % 3 + 1]
		t.test(`боец «{p}»`, function()
			local ai = if (i - 1) % 2 == 1 then "claw" else "gpd"
			local f = Rules.hallucinate(Rules.normalize(Lexicon.fromWords(p), up.size, p), ai, up.training, Rng.new((i - 1) * 77 + 5))
			specs[i] = f
			local want = table.clone(G.specs[i])
			want.line, want.why, want.skin = nil, nil, if type(want.skin) == "string" then want.skin else nil
			same(f, want, "")
			t.eq(#Text.words(p), G.words[i])
		end)
	end
	t.test("90 боёв кончаются одинаково", function()
		for _, g in G.fights do
			local i = g.i
			local function copy(f: any): any
				return table.clone(f)
			end
			local F = Fight.new(copy(specs[g.a + 1]), copy(specs[g.b + 1]), { seed = i * 131, aiA = if i % 2 == 1 then "claw" else "gpd", aiB = if i % 3 ~= 0 then "gpd" else "claw", patchesA = 2, patchesB = 2 })
			local count: any, labels = {}, {}
			while not F.win do
				for _, p in g.patches do
					if p.at == F.tick then
						table.insert(labels, Fight.patch(F, p.who + 1, p.text) or "")
					end
				end
				for _, e in Fight.step(F) do
					count[e.t] = (count[e.t] or 0) + 1
				end
			end
			for k, v in g.labels do
				if type(v) ~= "string" then
					g.labels[k] = ""
				end
			end
			same({ ticks = F.tick, win = (F.win :: number) - 1, hp = { F.who[1].hp, F.who[2].hp }, x = { F.who[1].x, F.who[2].x }, count = count, labels = labels }, { ticks = g.ticks, win = g.win, hp = g.hp, x = g.x, count = g.count, labels = g.labels }, `бой {i}`)
		end
	end)
	t.test("заказы считаются одинаково", function()
		for _, g in G.works do
			local W, n = Work.new(g.seed, G.ups[g.up + 1]), 0
			while not W.over and n < 3000 do
				Work.step(W)
				if n % 9 == g.i % 9 and #W.bugs > 0 then
					Work.slap(W, W.bugs[1].x + 0.2, W.bugs[1].z)
				end
				if W.ask and n % 50 == 0 then
					Work.answer(W, g.i % 2 + 1)
				end
				n += 1
			end
			local stars, tokens = Work.pay(W)
			same({ n = n, hit = W.hit, eaten = W.eaten, bonus = W.bonus, order = W.order - 1, stars = stars, tokens = tokens }, { n = g.n, hit = g.hit, eaten = g.eaten, bonus = g.bonus, order = g.order, stars = g.stars, tokens = g.tokens }, `заказ {g.seed}`)
		end
	end)
	t.test("стихии и задания дня", function()
		for w, e in G.elements do
			t.eq(Rules.elementOf(w) or "", e, w)
		end
		for _, d in G.daily do
			for i, ok in d.ok do
				t.eq(Work.fits(i, d.p), ok, `{d.p} / задание {i}`)
			end
		end
	end)
end
