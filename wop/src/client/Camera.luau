--!strict
-- Камера боя как у оператора: держит обоих целиком, подъезжает на замах, облетает победителя, от удара качается в его сторону.
-- Режет только на легендарный приём и обратно, остальное — плавные переезды. Чей экран — решает State.screen.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Arena = require("./Arena")
local Duel = require("./Fight/Duel")
local Frame = require("./Fight/Frame")
local Fx = require("./Fx")
local Places = require("@game/ReplicatedStorage/Shared/Places")
local Prompt = require("./Prompt")
local Scene = require("./Scene")
local State = require("./State")
local Words = require("./Fight/Words")

local Camera = {}
Camera.film = false -- режим съёмки: без интерфейса, под вертикальный ролик
Camera.clean = false -- полос жизни нет: сверху свободно
Camera.high = 0 -- доля экрана сверху под полосами жизни
Camera.low = 0 -- доля экрана снизу, занятая плашкой
Camera.busy = false -- камера сейчас наша
Camera.raid = nil :: ((dt: number) -> ({ Vector3 }?, number, number, number))? -- бой с боссом даёт свои точки: точки, азимут, подъём, угол
local V = Vector3.new

local now, fov, az, el = CFrame.identity, 40, 0, 0.16
local pos, vel, tiltv, tilt = Vector3.zero, Vector3.zero, 0, 0 -- качание от ударов
local fresh = true -- первый кадр без переезда
local clock = 0
local lastKind = ""
local hidden = false
local close = false -- кнопок внизу нет: можно подъехать к схватке

local function hide(on: boolean)
	if hidden == on then
		return
	end
	hidden = on
	local c = Players.LocalPlayer.Character
	for _, p in if c then c:GetDescendants() else {} do
		if p:IsA("BasePart") or p:IsA("Decal") then
			(p :: any).LocalTransparencyModifier = if on then 1 else 0
		end
	end
end

-- свободная от кнопок часть кадра
local function box(tall: boolean): Frame.Box
	if Camera.film then
		local size = (Workspace.CurrentCamera :: Camera).ViewportSize
		local k = math.min(1, (size.Y * 9 / 16) / size.X) -- на широком экране ролик вырежут из середины
		return { l = -0.88 * k, r = 0.88 * k, b = -0.62, t = 0.6 }
	elseif Prompt.shown then
		return { l = -0.86, r = 0.86, b = math.min(0, -1 + 2 * Prompt.dock()) + 0.04, t = if tall then 0.78 else 0.66 }
	elseif State.screen == "write" or State.screen == "fight" then
		return { l = -0.84, r = 0.84, b = math.max(if tall then -0.5 elseif close then -0.8 else -0.46, -1 + 2 * Camera.low + 0.03), t = if Camera.clean then 0.9 else math.min(if tall then 0.68 else 0.62, 1 - 2 * Camera.high - 0.02) }
	end
	return { l = -0.84, r = 0.84, b = -0.7, t = 0.72 }
end

local function body(d: Arena.Duel, i: number, out: { Vector3 }, low: number, high: number, more: number?, fly: number?)
	local a = d.A[i]
	local r = a.r + (more or 0.25)
	local tall = d.fx["high" .. i] -- над головой что-то важное (звёзды, третий глаз): кадр выше
	if tall and d.t < tall and high > 1 then
		high = math.max(high, 1 + 2.1 / a.h)
	end
	for _, x in { -r, r } do
		for _, y in { low, high } do
			table.insert(out, (d.cf:PointToWorldSpace(V(a.x + x, a.y * (fly or 0.7) + a.lift + a.h * y, a.z) * d.u)))
		end
	end
end

-- куда повёрнуто поле боя: у баз напротив оно стоит наоборот
local function heading(cf: CFrame): number
	return math.atan2(-cf.LookVector.X, -cf.LookVector.Z)
end

-- Сколько градусов нужно, чтобы не отъезжать дальше гирлянд и столбов: великана берём углом, а не отъездом
local function near(pts: { Vector3 }, a: number, e: number, f: number, b: Frame.Box, where: number, k: number?): number
	local size = (Workspace.CurrentCamera :: Camera).ViewportSize
	while f < 72 and select(2, Frame.fit(pts, a, e, f, size.X / math.max(1, size.Y), b)) > (if where == 0 then 28 else 15) * (k or 1) do
		f += 4
	end
	return f
end

local function want(d: Arena.Duel, tall: boolean): ({ Vector3 }, number, number, number, boolean, number)
	local pts: { Vector3 } = {}
	local s = d.shot
	local won = d.phase == "over" and d.F.win -- итог: сколько бы он ни висел, в кадре победитель и проигравший
	local kind = if won then "win" elseif s then s.kind else "wide"
	local side = heading(d.cf) + (if d.cam > 0 then 0 else math.pi)
	local sway = math.sin(clock * 0.23) * 0.16
	-- высокий кадр: камера уходит вбок и смотрит вдоль линии боя, иначе бойцы мельчают
	local turn = if tall then 0.92 * (if d.mine == 2 then -1 else 1) else 0
	local rise = if tall then 0.24 else 0.13
	local cut = kind == "legend" and lastKind ~= "legend" or lastKind == "legend" and kind ~= "legend"
	lastKind = kind
	local speed = 3.2
	if kind == "legend" and s then
		body(d, s.who, pts, 0.12, math.max(1.4, 4.6 / d.A[s.who].h), 1.1) -- маленькому бойцу тоже видно всю его сцену
		local lean = if s.who == 1 then 0.42 else -0.42
		return pts, side + lean + s.t * 0.1 * (if s.who == 1 then -1 else 1), 0.03, 36, cut, 6
	elseif kind == "win" then
		local who = won or (s :: any).who
		local foe = 3 - who
		body(d, who, pts, 0.3, 1.12 + (d.fx.above or 0), 0.15) -- ноги закрыты итогом
		if not d.A[foe].gone then
			body(d, foe, pts, 0.12, 1, 0.1, 0) -- в позе «проиграл» многие лежат
		else
			for _, p in d.fx.focus or {} do -- что осталось от проигравшего; за канаты за ним не смотрим
				local q = d.cf:PointToObjectSpace(p) / d.u
				local high = d.A[foe].h * 0.5 + 0.35
				for _, x in { -1, 1 } do
					table.insert(pts, (d.cf:PointToWorldSpace(V(math.clamp(q.X + x, -7, 7), math.clamp(q.Y + x * high, 0, 5), math.clamp(q.Z, -2, 2)) * d.u)))
				end
			end
		end
		-- карточка заняла низ, бойцам остаётся полоса: угол шире, иначе камера отъедет сквозь чужие стены
		local b = box(tall)
		-- бойцы у каната: камера остаётся ближе к середине, там нет столбов; чуть сверху — выше трибун площадки
		local low, high = math.huge, -math.huge
		for _, p in pts do
			local x = d.cf:PointToObjectSpace(p).X / d.u
			low, high = math.min(low, x), math.max(high, x)
		end
		local lean = -math.asin(math.clamp((low + high) / 2 / 7, -0.7, 0.7)) * d.cam
		local a, f = side + lean + turn * 0.35, 36 + 24 * math.clamp((1.15 - (b.t - b.b)) / 0.6, 0, 1)
		return pts, a + math.sin(clock * 0.4) * 0.1, 0.2, near(pts, a, 0.35, f, b, d.place), false, 4
	elseif kind == "birth" and not (d.birth and d.birth.t > 1.7) then
		for i, a in d.A do
			local x = a.side * (if tall then 4.4 else 5.4)
			table.insert(pts, (d.cf:PointToWorldSpace(V(x, 0, 0) * d.u)))
			table.insert(pts, (d.cf:PointToWorldSpace(V(x, math.max(4, a.h + 0.5), -d.cam * 1.2) * d.u)))
		end
		return pts, side + turn * 0.75 + sway * 0.5, rise, 42, false, 4
	end
	if kind == "finish" and s then -- победитель и то, что стало с проигравшим
		body(d, s.who, pts, 0, 1.15)
		for _, p in d.fx.focus or {} do
			for _, x in { -1.3, 1.3 } do
				table.insert(pts, p + V(0, x * d.u, 0))
				table.insert(pts, (p + d.cf:VectorToWorldSpace(V(x * d.u, 0, 0))))
			end
		end
		return pts, side + turn + (if s.who == 1 then 0.2 else -0.2) * math.min(1, s.t), 0.07, 38, false, 4.5
	end
	body(d, 1, pts, 0, 1.12)
	body(d, 2, pts, 0, 1.12)
	if kind == "patch" and s then -- над бойцом растёт вещь: она вся в кадре, ниже верхней плашки
		local a = d.A[s.who]
		table.insert(pts, (d.cf:PointToWorldSpace(V(a.x, a.h + 2, a.z) * d.u)))
		return pts, side + turn, 0.08, 40, false, 6
	end
	if kind == "close" and s then -- обычный обмен крупно: по колено, чуть со стороны победителя
		table.clear(pts)
		body(d, 1, pts, 0.16, 1.05, -0.05, 1)
		body(d, 2, pts, 0.16, 1.05, -0.05, 1)
		return pts, side + turn * 0.7 + (if s.who == 1 then -0.24 elseif s.who == 2 then 0.24 else 0), 0.05, 33, false, 8
	end
	if kind == "ko" and s then
		return pts, side + turn + (if s.who == 1 then -0.3 else 0.3) * math.min(1, s.t), 0.06, 38, false, 5
	elseif kind == "tell" then
		-- из-за плеча своего бойца: чужой замах крупнее
		local near = math.clamp(((if s then s.t else 0) - 1) / 5, 0, 1) * 0.16 -- окно долгое: медленно подъезжаем, бой не застыл
		local mid = d.cf:PointToWorldSpace(V((d.A[1].x + d.A[2].x) / 2, math.max(d.A[1].h, d.A[2].h), 0) * d.u)
		for i, p in pts do
			pts[i] = p:Lerp(mid, near)
		end
		local from = if s and s.who > 0 then (if s.who == 1 then -0.2 else 0.2) else 0
		return pts, side + turn + (if tall then 0 else from) + sway * 0.3, rise * 0.75, 37, false, 2.6
	elseif kind == "glitch" then
		if s and s.who > 0 and s.t < 1.25 then -- сначала крупно, что с ним случилось
			local own: { Vector3 } = {}
			body(d, s.who, own, 0, 1.25, 0.9)
			return own, side + turn * 0.4 + (if s.who == 1 then 0.25 else -0.25), 0.1, 36, false, 5
		end
		return pts, side + turn + sway, rise * 0.7, 36, false, 3.4
	end
	return pts, side + turn + sway, rise, 40, false, speed
end

local function place(cf: CFrame, f: number, k: number, wider: number)
	-- отъезжает быстро, чтобы никого не обрезать, подъезжает спокойно
	local a = 1 - math.exp(-k)
	local b = 1 - math.exp(-k * wider)
	local far = if wider > 1 then b else a
	now = CFrame.new(now.Position:Lerp(cf.Position, far)) * now.Rotation:Lerp(cf.Rotation, a)
	fov += (f - fov) * a
end

local lastDist = 10
local function shoot(cam: Camera, points: { Vector3 }, a: number, e: number, f: number, cut: boolean, speed: number, tall: boolean, dt: number)
	-- Место под бойцов выше середины экрана: камера смотрит им под ноги, а не опускается под пол
	local space = box(tall)
	e += math.atan(math.tan(math.rad(f) / 2) * math.max(0, (space.t + space.b) / 2))
	if cut or fresh then
		az, el, fov = a, e, f
	else
		local k = 1 - math.exp(-dt * speed * 0.7)
		local da = (a - az + math.pi) % (2 * math.pi) - math.pi
		az += da * k
		el += (e - el) * k
	end
	local wide = if tall then math.min(62, f * 1.42) else f
	local size = cam.ViewportSize
	local cf, dist = Frame.fit(points, az, el, wide, size.X / math.max(1, size.Y), space)
	if cut or fresh then
		now, fov, lastDist = cf, wide, dist
		fresh = false
	else
		place(cf, wide, dt * speed * 1.6, if dist > lastDist then 2.6 else 1)
	end
	lastDist += (dist - lastDist) * math.min(1, dt * 5)
end

-- Глубина резкости: сзади мягко, бойцы резкие. На слабых телефонах движок сам её не рисует.
local lens: DepthOfFieldEffect? = nil
local function focus(on: boolean, dist: number, span: number)
	if on and not lens then
		local x = Instance.new("DepthOfFieldEffect")
		x.Name, x.NearIntensity, x.FarIntensity = "FightLens", 0, 0.32
		x.Parent = game:GetService("Lighting")
		lens = x
	end
	if lens then
		lens.Enabled = on
		if on and math.abs(lens.FocusDistance - dist) > 0.5 then
			lens.FocusDistance, lens.InFocusRadius = dist, span
		end
	end
end

-- У ринга базы нет канатов со стороны дома. Пока снимаем, разворачиваем его у себя открытой стороной к камере.
local swung: Model? = nil
local function swing(place: number)
	if swung then
		swung:PivotTo(swung:GetPivot() * CFrame.Angles(0, math.pi, 0))
		swung = nil
	end
	local world = place > 0 and Workspace:FindFirstChild("World")
	if world then
		local at = Places.ring(place)
		for _, m in world:GetDescendants() do
			if m.Name == "ring" and m:IsA("Model") and (m:GetPivot().Position - at.Position).Magnitude < 3 then
				m:PivotTo(m:GetPivot() * CFrame.Angles(0, math.pi, 0))
				swung = m
				break
			end
		end
	end
end
local spun = -1 -- у какого места развёрнут ринг

local lit = 0 -- с какой стороны горит свет ринга
local function take(on: boolean)
	if Camera.busy == on then
		return
	end
	Camera.busy = on
	Scene.on = on
	local cam = Workspace.CurrentCamera :: Camera
	if on then
		fresh, lastKind = true, ""
		cam.CameraType = Enum.CameraType.Scriptable
	elseif State.screen == "base" or State.screen == "page" then
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
		local c = Players.LocalPlayer.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h then
			cam.CameraSubject = h
		end
	end
	hide(on)
	focus(on, 20, 9)
	if not on then
		lit = 0
		swing(0)
		spun = -1
		Fx.studio(nil, 1, 1)
	end
end

local function calm(): boolean
	local ok, v = pcall(function()
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and v == true
end
local still = false

function Camera.step(dt: number)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	clock += dt
	local ours = State.screen == "write" or State.screen == "fight"
	local d = if ours or Camera.film then Arena.focus(if ours then 1000 else 70) else nil
	if ours and d and not d.mine and State.own() then
		d = nil -- своего боя ещё нет, чужой не показываем
	end
	local raid = Camera.raid and Camera.raid(dt)
	if not (ours or raid or Camera.film and d) then
		take(false)
		return
	end
	take(true)
	if cam.CameraType ~= Enum.CameraType.Scriptable then -- экран базы успел вернуть обычную камеру
		cam.CameraType = Enum.CameraType.Scriptable
	end
	local size = cam.ViewportSize
	local tall = size.Y > size.X or Camera.film
	local rate = 1
	local place = if d then d.place elseif raid then 0 else (State.own() or { place = 0 } :: any).place
	if place ~= spun then
		spun = place
		swing(place)
		fresh = true -- другое место: склейка, а не полёт через крышу
	end
	if Camera.raid and raid then
		if lit ~= 9 then
			lit = 9
			Fx.studio(Places.ring(0), Places.unit(0) * 1.4, 1)
		end
		local pts, a, e, f = Camera.raid(0)
		if pts then
			shoot(cam, pts, a, e, f, false, 3, tall, dt)
		end
	elseif d then
		local frame: any = (d :: any).frame :: any -- Свалка сама говорит, что в кадре
		local side = if d.mine == 2 and not frame then -1 else 1 -- свой боец всегда слева
		if d.cam ~= side then
			d.cam, fresh = side, true
		end
		close = d.phase == "act" or d.phase == "over" and not frame
		local pts: { Vector3 }, a: number, e: number, f: number, cut: boolean, speed: number
		if frame then
			pts, a, e, f, speed = (frame :: any)(d, tall)
			cut = (d :: any).cut == true -- повтор начинается и кончается склейкой
			;(d :: any).cut = false
			f = near(pts, a, e, f, box(tall), d.place, if (d :: any).view then 1 else 1.25) -- общий план дальше крупного, но тоже перед гирляндами
		else
			pts, a, e, f, cut, speed = want(d, tall)
		end
		shoot(cam, pts, a, e, f, cut, speed, tall, dt)
		rate = d.rate
		if lit ~= d.cam then
			lit = d.cam
			Fx.studio(d.cf, d.u, d.cam)
		end
		local k = if still then 0.12 else 1
		-- отдача: камеру толкает назад и в сторону удара, пружина возвращает. На телефоне без качки набок
		vel += (d.kick * 3.3 - now.LookVector * math.min(1.6, d.shake) * 4.2) * d.u * k
		tiltv += if State.touch then 0 else d.shake * (if clock % 0.02 < 0.01 then 0.5 else -0.5) * k
		d.kick, d.shake = Vector3.zero, 0
	else
		-- первый раунд пишем: на пустом кольце ждёт место боя
		local s, mine = State.own()
		local ring, u = Duel.stage(if s then s.place else 0), Places.unit(if s then s.place else 0)
		local pts = {}
		for _, x in { -4.4, 4.4 } do
			table.insert(pts, (ring * V(x * u, 0, 0)))
			table.insert(pts, (ring * V(x * u, 3.6 * u, 0)))
		end
		shoot(cam, pts, heading(ring) + (if s and s.place == 0 and mine == 2 then math.pi else 0) + math.sin(clock * 0.2) * 0.3 + (if tall then 0.9 else 0), 0.2, 42, false, 2, tall, dt)
	end
	-- пружина: удар толкнул, камера вернулась
	local h = math.min(dt, 0.033)
	vel += (-pos * 260 - vel * 19) * h
	pos += vel * h
	tiltv += (-tilt * 300 - tiltv * 16) * h
	tilt += tiltv * h
	cam.CFrame = now * CFrame.new((now:VectorToObjectSpace(pos))) * CFrame.Angles(0, 0, tilt * 0.06)
	cam.FieldOfView = fov - math.min(3, vel.Magnitude * 0.12) + (if rate < 0.4 then -1 else 0)
	focus(d ~= nil, lastDist, 9)
	cam.Focus = CFrame.new(cam.CFrame.Position + cam.CFrame.LookVector * lastDist)
	Words.settle()
end

-- Съёмка: прячет интерфейс, на телефоне поворачивает экран. Выход — касание.
local shutter: ScreenGui? = nil
function Camera.shoot(on: boolean)
	if Camera.film == on then
		return
	end
	Camera.film = on
	fresh = true
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui") :: PlayerGui
	for _, g in gui:GetChildren() do
		if g:IsA("ScreenGui") and g ~= shutter and g.Name ~= "Caption" then -- причина удара нужна и в ролике
			if on then
				g:SetAttribute("Was", g.Enabled)
				g.Enabled = false
			elseif g:GetAttribute("Was") ~= nil then
				g.Enabled = g:GetAttribute("Was") == true
				g:SetAttribute("Was", nil)
			end
		end
	end
	if State.touch then
		pcall(function()
			gui.ScreenOrientation = if on then Enum.ScreenOrientation.Portrait else Enum.ScreenOrientation.LandscapeSensor
		end)
	end
	if on and not shutter then
		local s = Instance.new("ScreenGui")
		s.Name, s.IgnoreGuiInset, s.DisplayOrder, s.ResetOnSpawn = "Shutter", true, 50, false
		local b = Instance.new("TextButton")
		b.Name, b.Text, b.BackgroundTransparency, b.Size = "Exit", "", 1, UDim2.fromScale(1, 1)
		b.Activated:Connect(function()
			Camera.shoot(false)
		end)
		b.Parent = s
		s.Parent = gui
		shutter = s
	end
	if shutter then
		shutter.Enabled = on
	end
end

function Camera.start()
	still = calm()
	State.onChange(function()
		if Camera.film and State.screen ~= "fight" and State.screen ~= "base" then
			Camera.shoot(false)
		end
	end)
end

return Camera
