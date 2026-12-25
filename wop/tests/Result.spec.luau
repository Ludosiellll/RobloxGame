--!strict
-- Итог боя: победитель и проигравший (или то, что от него осталось) видны над карточкой после любой концовки, на всех наборах арен, у любой базы.
-- Камера не под полом, не внутри чужой детали, и между ней и бойцами ничего нет. С U=папка из tools/shots — ещё и на настоящей крыше.
local process = require("@lune/process")
local Ring = require("./Ring") :: any
local Stage = require("./Stage") :: any
local CONDS = { "swamp", "kitchen", "jungle", "ice", "sand", "space", "castle", "disco" }

-- отрезок проходит сквозь деталь; pad — запас вокруг неё
local function crosses(p: any, from: any, to: any, pad: number): boolean
	local a = p.CFrame:PointToObjectSpace(from)
	local ray = p.CFrame:PointToObjectSpace(to) - a
	local near, far = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local o, v, half = a[axis], ray[axis], p.Size[axis] / 2 + pad
		if math.abs(v) < 1e-6 then
			if math.abs(o) > half then
				return false
			end
		else
			local k, m = (-half - o) / v, (half - o) / v
			near, far = math.max(near, math.min(k, m)), math.min(far, math.max(k, m))
		end
	end
	return near < far
end

return function(t: any)
	-- один короткий бой с нужной концовкой; возвращает, что не так
	local function look(r: any, x: any): { string }
		local T = r.client()
		local bad: { string }, seen = {}, {}
		local function no(what: string)
			if not seen[what] then
				seen[what] = true
				table.insert(bad, `{x.name}, {x.cond}, место {x.place}, {if x.win == 1 then "победа" else "поражение"}: {what}`)
			end
		end
		T.State.me.fights = 40
		T.State.me.retry, T.State.me.credits = { left = 2 }, { retry = 1 } -- карточка со строкой «Ещё попытка»
		T.Finish.pick = function()
			return if x.name == "words" then nil else x.name
		end
		r.over = false
		r.fight({ a = "огненный рыцарь", b = "кот", seed = x.seed, cond = x.cond, place = x.place, stay = true, plan = function(_: number, kind: string, who: number): any
			return if kind == "clash" then { order = if who == x.win then "hit" else "dodge" } else nil
		end })
		r.stage.kind, r.stage.score = "story", { 1, 1 }
		local hurt = false
		local world = r.c.world.workspace.proxy
		local shown, checks = nil :: number?, 0
		r.run(60, function()
			local d = T.Arena.mine()
			if d and d.phase == "choose" and not hurt then -- бой до первого удара
				hurt = true
				r.F.who[3 - x.win].hp, d.F.who[3 - x.win].hp = 2, 2
			end
			if not d or T.Panels.kind ~= "done" then
				return false
			end
			shown = shown or r.e.t
			local since = r.e.t - (shown :: number)
			if since < 1.4 or since < checks * 0.9 + 1.4 then
				return false
			end
			checks += 1
			local cam = world.CurrentCamera
			local size = cam.ViewportSize
			local card = 1 - T.Panels.high / select(2, T.Ui.size()) -- верх карточки, доля экрана сверху
			local eye = cam.CFrame.Position
			local w, f = d.A[x.win], d.A[3 - x.win]
			local points: { any } = { { "голова победителя", T.Duel.body(d, x.win, 0.95) }, { "грудь победителя", T.Duel.body(d, x.win, 0.6) } }
			if w.gone then
				no("победителя нет")
			end
			if not f.gone then
				table.insert(points, { "голова проигравшего", T.Duel.body(d, 3 - x.win, 0.9) })
			elseif d.fx.focus and d.fx.focus[1] then
				table.insert(points, { "остаток проигравшего", d.fx.focus[1] })
			else
				no("проигравшего нет")
			end
			for _, q in points do
				local p = cam:WorldToViewportPoint(q[2])
				if p.Z <= 0 or p.X < 0 or p.X > size.X or p.Y < 0 or p.Y > size.Y * card then
					no(`{q[1]} вне кадра: {math.floor(p.X / size.X * 100)}%, {math.floor(p.Y / size.Y * 100)}%, карточка с {math.floor(card * 100)}%`)
				end
			end
			local high = (T.Duel.body(d, x.win, 1) - T.Duel.body(d, x.win, 0)).Magnitude
			local share = high / (2 * (eye - points[2][2]).Magnitude * math.tan(math.rad(cam.FieldOfView) / 2))
			if share < 0.1 then
				no(`победитель мелкий: {math.floor(share * 100)}% высоты`)
			end
			local up = d.cf:PointToObjectSpace(eye).Y / d.u
			if up < 0.4 then
				no(`камера у пола или под ним: {math.floor(up * 10) / 10}`)
			end
			for _, p in world:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 0.9 and p.Position.Y > -100 and not p:IsDescendantOf(d.folder) and (p.Parent :: any).Name ~= "ring" then -- ринг — рама, внутри пусто
					local s = p.Size
					local big = math.max(s.X, s.Y, s.Z) > 2 and s.X + s.Y + s.Z - math.max(s.X, s.Y, s.Z) - math.min(s.X, s.Y, s.Z) > 1.2 -- канат, бумажка и искра не мешают
					if big and crosses(p, eye, eye + cam.CFrame.LookVector * 0.01, 0.4) then
						no(`камера внутри {p:GetFullName()}`)
					elseif big and not f.gone and (crosses(p, eye, points[1][2], 0) or crosses(p, eye, points[3][2], 0)) then
						no(`бойцов заслонил {p:GetFullName()}`)
					end
				end
			end
			return checks >= 9 -- дольше восьми секунд: план победы кончается на шестой
		end)
		if checks < 9 then
			no(`карточка не вышла, проверок {checks}`)
		end
		local errors = Stage.errors(r.e)
		if errors ~= "" then
			no(errors)
		end
		r.tell("Match", "close", r.m.id)
		r.run(0.5)
		return bad
	end
	local function names(T: any): { string }
		local out = { "words" }
		for name in T.Finish.scenes do
			table.insert(out, name)
		end
		table.sort(out)
		return out
	end
	for _, v in { { 844, 390, true, "телефон" }, { 1600, 900, false, "компьютер" }, { 390, 844, true, "телефон стоя" } } :: { any } do
		t.test(`{v[4]}: оба бойца над карточкой после каждой концовки и на каждом наборе`, function()
			local r = Ring.new({ w = v[1], h = v[2], touch = v[3], fps = 20, world = if process.env.U and process.env.ROOF then true else nil })
			r.run(1)
			local list = names(r.client())
			t.truthy(#list >= 24, `концовок {#list}`)
			local bad = {}
			for i, name in list do
				for win = 1, 2 do
					if v[4] == "телефон" or (i + win) % 4 == 0 then
						for _, s in look(r, { name = name, win = win, cond = CONDS[(i + win * 3) % #CONDS + 1], place = (i * 2 + win) % 9, seed = i }) do
							table.insert(bad, s)
						end
					end
				end
			end
			t.eq(table.concat(bad, "\n"), "")
		end)
	end
end
