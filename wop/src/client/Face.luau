--!strict
-- Лицо: выражение → повороты век, бровей, челюсти и зрачков в позе.
local Face = {}
type Expr = { lid: number, tilt: number, low: number, brow: number, roll: number, mouth: string, jaw: number, gaze: number, skew: number? }

local function add(pose: any, name: string): { number }
	local v = pose[name]
	if not v then
		v = { 0, 0, 0, 0, 0, 0 }
		pose[name] = v
	end
	return v
end
local SIDES = { { "L", -1 }, { "R", 1 }, { "M", 0 } }

-- yaw, pitch — куда смотрят глаза сверх поворота головы, градусы
function Face.apply(R: any, pose: any, e: Expr, yaw: number, pitch: number)
	for _, s in SIDES do
		local tag, d = s[1] :: string, s[2] :: number
		if R.flat then -- плоское лицо куклы: зрачок ездит по глазу, бровь ходит меньше
			if R.index["pupil" .. tag] then
				local skew = (e.skew or 0) * d
				local pupil, brow = add(pose, "pupil" .. tag), add(pose, "brow" .. tag)
				pupil[4], pupil[5] = math.clamp(yaw * 0.0016, -0.035, 0.035), math.clamp((pitch + e.gaze) * -0.0016, -0.03, 0.03)
				brow[3], brow[5] = d * e.roll * 0.45 - math.abs(skew) * 0.25, e.brow * 0.5 + skew * 0.002
			end
		elseif R.index["eye" .. tag] then
			local eye = add(pose, "eye" .. tag)
			eye[1], eye[2] = pitch + e.gaze, yaw
			local lid = add(pose, "lid" .. tag)
			local skew = (e.skew or 0) * d
			lid[1], lid[3] = e.lid - skew * 0.8, d * e.tilt
			local low = add(pose, "low" .. tag)
			low[1] = 24 - e.low * 1.4
			low[3] = d * -e.tilt * 0.3
			local brow = add(pose, "brow" .. tag)
			brow[3], brow[5] = d * e.roll - math.abs(skew) * 0.4, e.brow + skew * 0.0035
		end
	end
	if R.jaw then
		local jaw = add(pose, "jaw")
		jaw[1] += e.jaw
	end
end

-- закрыты ли глаза куклы: моргнул, спит, без сознания
function Face.shut(R: any, e: Expr): boolean
	return R.flat == true and e.lid > 25
end

-- у куклы четыре рта на все выражения
local FLAT: { [string]: string } = { grit = "hit", mad = "hit", open = "hit", smile = "win", tongue = "win", yawn = "fear", wave = "fear" }
-- своего рта нет — ближайший из общих
local NEAR: { [string]: string } = { smirk = "grin", wave = "grit", yawn = "open", mad = "smile", firm = "flat", sweet = "smile", tongue = "open", flat = "grit", smile = "open", grin = "grit" }
-- какой рот показать: у кого рот один, тот и виден
function Face.mouth(R: any, e: Expr): string
	local name = e.mouth
	if R.flat then
		return if name == "open" and e.roll < 0 then "win" else FLAT[name] or "calm" -- радостный крик и злой просят один рот
	end
	for _ = 1, 4 do
		if R.mouths[name] then
			return name
		end
		name = NEAR[name] or "grin"
	end
	return "grit"
end

return Face
