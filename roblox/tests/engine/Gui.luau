--!strict
-- Размеры и места элементов экрана. Считаются по запросу: UDim2, опорная точка, отступы, списки, пропорции.
-- Текст меряется грубо: 0,52 от кегля на букву.
local Data = require("./Data") :: any
local Instances = require("./Instances") :: any
local Physics = require("./Physics") :: any

local Gui: any = {}

local prop = Physics.prop
local v2 = Data.v2
local max, min = math.max, math.min

Gui.INSET = 58 -- высота верхней полосы Roblox

local function viewport(world: any): any
	return world.viewport
end

function Gui.textSize(text: string, size: number, width: number): (number, number)
	local wide, lines = 0, 1
	local at = 0
	for _, code in utf8.codes((text:gsub("<[^>]+>", ""))) do
		if code == 10 then
			lines += 1
			at = 0
		else
			at += size * 0.52
			if at > width and at > size then
				lines += 1
				at = size * 0.52
			end
			wide = max(wide, at)
		end
	end
	return math.ceil(wide), math.ceil(lines * size * 1.2)
end

local rectOf: (any) -> any

local function helper(d: any, class: string): any
	return Instances.findClass(d, class)
end

local function padding(d: any, w: number, h: number): (number, number, number, number)
	local p = helper(d, "UIPadding")
	if not p then
		return 0, 0, 0, 0
	end
	local l, r, t, b = prop(p, "PaddingLeft"), prop(p, "PaddingRight"), prop(p, "PaddingTop"), prop(p, "PaddingBottom")
	return l.Scale * w + l.Offset, r.Scale * w + r.Offset, t.Scale * h + t.Offset, b.Scale * h + b.Offset
end

-- Общий множитель UIScale от корня до элемента.
local function scaleOf(d: any): number
	local s = helper(d, "UIScale")
	return if s then prop(s, "Scale") else 1
end

local function sizeIn(d: any, w: number, h: number, scale: number): (number, number)
	local size = prop(d, "Size")
	local x, y = size.X.Scale * w + size.X.Offset * scale, size.Y.Scale * h + size.Y.Offset * scale
	local own = scaleOf(d)
	x, y = x * own, y * own
	local limit = helper(d, "UISizeConstraint")
	if limit then
		local lo, hi = prop(limit, "MinSize"), prop(limit, "MaxSize")
		x, y = min(max(x, lo.X), hi.X), min(max(y, lo.Y), hi.Y)
	end
	local ratio = helper(d, "UIAspectRatioConstraint")
	if ratio then
		local k = prop(ratio, "AspectRatio")
		if prop(ratio, "DominantAxis").Name == "Width" and prop(ratio, "AspectType").Name ~= "FitWithinMaxSize" then
			y = x / k
		elseif x / k <= y then
			y = x / k
		else
			x = y * k
		end
	end
	local auto = prop(d, "AutomaticSize").Name
	if auto ~= "None" then
		local cx, cy = 0, 0
		if d.desc.isa.TextLabel or d.desc.isa.TextButton then
			cx, cy = Gui.textSize(prop(d, "Text"), prop(d, "TextSize") * scale * own, if auto == "Y" then x else math.huge)
		end
		local list = helper(d, "UIListLayout")
		for _, c in d.children do
			if c.desc.isa.GuiObject and prop(c, "Visible") then
				local sx, sy = sizeIn(c, x, y, scale * own)
				if list and prop(list, "FillDirection").Name == "Horizontal" then
					cx, cy = cx + sx + prop(list, "Padding").Offset * scale, max(cy, sy)
				elseif list then
					cx, cy = max(cx, sx), cy + sy + prop(list, "Padding").Offset * scale
				else
					local p = prop(c, "Position")
					cx, cy = max(cx, sx + p.X.Offset * scale), max(cy, sy + p.Y.Offset * scale)
				end
			end
		end
		local l, r, t, b = padding(d, x, y)
		if auto ~= "Y" then
			x = max(x, cx + l + r)
		end
		if auto ~= "X" then
			y = max(y, cy + t + b)
		end
	end
	return x, y
end

rectOf = function(d: any): any
	local world = d.world
	local frame = world.engine.frame
	if d.rectAt == frame and d.rect then
		return d.rect
	end
	local out: any
	if d.desc.isa.ScreenGui then
		local view = viewport(world)
		local whole = d.props.IgnoreGuiInset == true or (d.props.ScreenInsets and d.props.ScreenInsets.Name ~= "CoreUISafeInsets")
		local top = if whole then 0 else Gui.INSET
		out = { x = 0, y = if whole then 0 else top, w = view.X, h = view.Y - top, scale = scaleOf(d) }
	elseif d.desc.name == "SurfaceGui" then
		-- холст на грани детали: столько точек, сколько просит PixelsPerStud
		local on = d.props.Adornee or d.parent
		on = if on and on._ then on._ else on
		local s = if on and on.desc and on.desc.isa.BasePart then prop(on, "Size") else nil
		local face = prop(d, "Face").Name
		local k = prop(d, "PixelsPerStud")
		local w, h = 100, 100
		if s then
			w = (if face == "Front" or face == "Back" then s.X else s.Z) * k
			h = (if face == "Top" or face == "Bottom" then s.X else s.Y) * k
		end
		out = { x = 0, y = 0, w = w, h = h, scale = 1 }
	elseif d.desc.isa.LayerCollector then
		local size = d.props.Size
		out = { x = 0, y = 0, w = if size then size.X.Offset + size.X.Scale * 100 else 100, h = if size then size.Y.Offset + size.Y.Scale * 100 else 100, scale = 1 }
	else
		local parent = d.parent
		while parent and not parent.desc.isa.GuiBase2d do
			parent = parent.parent
		end
		if not parent then
			out = { x = 0, y = 0, w = 0, h = 0, scale = 1 }
		else
			local box = rectOf(parent)
			local l, r, t, b = padding(parent, box.w, box.h)
			local px, py, pw, ph = box.x + l, box.y + t, box.w - l - r, box.h - t - b
			local w, h = sizeIn(d, pw, ph, box.scale)
			local at, anchor = prop(d, "Position"), prop(d, "AnchorPoint")
			local x, y = px + at.X.Scale * pw + at.X.Offset * box.scale - anchor.X * w, py + at.Y.Scale * ph + at.Y.Offset * box.scale - anchor.Y * h
			local list = helper(parent, "UIListLayout")
			if list then
				-- места в списке: по порядку, с выравниванием
				local flat = prop(list, "FillDirection").Name == "Horizontal"
				local gap = prop(list, "Padding")
				local space = gap.Offset * box.scale + gap.Scale * (if flat then pw else ph)
				local before, total = 0, -space
				local order = prop(d, "LayoutOrder")
				local seen = false
				for _, c in parent.children do
					if c.desc.isa.GuiObject and prop(c, "Visible") then
						local cw, ch = sizeIn(c, pw, ph, box.scale)
						local step = (if flat then cw else ch) + space
						total += step
						if c == d then
							seen = true
						elseif prop(c, "LayoutOrder") < order or (prop(c, "LayoutOrder") == order and not seen) then
							before += step
						end
					end
				end
				local ax, ay = prop(list, "HorizontalAlignment").Name, prop(list, "VerticalAlignment").Name
				local kx, ky = if ax == "Center" then 0.5 elseif ax == "Right" then 1 else 0, if ay == "Center" then 0.5 elseif ay == "Bottom" then 1 else 0
				if flat then
					x, y = px + (pw - total) * kx + before, py + (ph - h) * ky
				else
					x, y = px + (pw - w) * kx, py + (ph - total) * ky + before
				end
			end
			out = { x = x, y = y, w = w, h = h, scale = box.scale * scaleOf(d) }
		end
	end
	d.rectAt = frame
	d.rect = out
	return out
end
Gui.rectOf = rectOf

-- Виден ли элемент: он сам, все родители и экран включены.
function Gui.shown(d: any): boolean
	local at = d
	while at do
		if at.desc.isa.GuiObject and not prop(at, "Visible") then
			return false
		elseif at.desc.isa.LayerCollector then
			return prop(at, "Enabled") and at.live
		end
		at = at.parent
	end
	return false
end

local _, G = Instances.class("GuiBase2d")
G.AbsoluteSize = function(d: any)
	local r = rectOf(d)
	return v2(r.w, r.h)
end
G.AbsolutePosition = function(d: any)
	local r = rectOf(d)
	-- у Roblox отсчёт от нижнего края верхней полосы
	return v2(r.x, r.y - (if d.desc.isa.ScreenGui and d.props.IgnoreGuiInset ~= true then Gui.INSET else 0))
end
G.AbsoluteRotation = function(d: any)
	return if d.desc.isa.GuiObject then prop(d, "Rotation") else 0
end
local function watch(name: string)
	Instances.onSignal["prop:" .. name] = function(d: any)
		d.world.watchers[d] = d.world.watchers[d] or {}
		if d.world.watchers[d][name] == nil then
			d.world.watchers[d][name] = d.proxy[name]
		end
	end
end
watch("AbsoluteSize")
watch("AbsolutePosition")
watch("TextBounds")
watch("ViewportSize")

-- Раз в кадр: сообщить тем, кто следит за размерами.
function Gui.step(world: any)
	for d, values in world.watchers do
		if d.dead then
			world.watchers[d] = nil
			continue
		end
		for name, old in values do
			local new = d.proxy[name]
			if new ~= old then
				values[name] = new
				Instances.changed(d, name)
			end
		end
	end
end

for _, class in { "TextLabel", "TextButton", "TextBox" } do
	local _, get, set = Instances.class(class)
	get.TextBounds = function(d: any)
		local r = rectOf(d)
		local w, h = Gui.textSize(prop(d, "Text"), prop(d, "TextSize") * r.scale, if prop(d, "TextWrapped") then r.w else math.huge)
		return v2(w, h)
	end
	get.TextFits = function(d: any)
		local r = rectOf(d)
		local size = get.TextBounds(d)
		return size.X <= r.w + 1 and size.Y <= r.h + 1
	end
	get.ContentText = function(d: any)
		return (prop(d, "Text"):gsub("<[^>]+>", ""))
	end
	set.Font = function(d: any, v: any)
		d.props.Font = v
		if v.Name ~= "Unknown" then
			d.props.FontFace = Data.Font.fromEnum(v)
		end
	end
end

---------------------------------------------------------------------------- Path2D

local PM = Instances.class("Path2D")
local function points(d: any): { any }
	d.points = d.points or {}
	return d.points
end
-- По справке: больше 100 точек — ошибка, больше 50 — предупреждение в журнале.
local MAX_POINTS, MANY_POINTS = 100, 50
local function count(d: any, n: number)
	if n > MAX_POINTS then
		error(`Path2D: {n} control points, the limit is {MAX_POINTS}`, 0)
	elseif n > MANY_POINTS then
		d.world.engine:note("path-points", `{Instances.fullName(d)}: {n} control points, more than {MANY_POINTS} is slow`)
	end
end
PM.SetControlPoints = function(d: any, list: any)
	count(d, #list)
	for i, p in list do
		if Data.typeof(p) ~= "Path2DControlPoint" then
			error(`Path2D:SetControlPoints: item {i} is {Data.typeof(p)}, Path2DControlPoint expected`, 0)
		end
	end
	d.points = table.clone(list)
	Instances.emit(d, "ControlPointChanged")
end
PM.GetControlPoints = function(d: any)
	return table.clone(points(d))
end
PM.GetControlPoint = function(d: any, i: any)
	return points(d)[i] or error(`Path2D: no control point {i}`, 0)
end
PM.UpdateControlPoint = function(d: any, i: any, p: any)
	if not points(d)[i] then
		error(`Path2D: no control point {i}`, 0)
	end
	points(d)[i] = p
end
PM.InsertControlPoint = function(d: any, i: any, p: any)
	count(d, #points(d) + 1)
	table.insert(points(d), i, p)
end
PM.RemoveControlPoint = function(d: any, i: any)
	table.remove(points(d), i)
end
PM.GetMaxControlPoints = function()
	return MAX_POINTS
end

---------------------------------------------------------------------------- Camera

local CM, CG, CS = Instances.class("Camera")
CG.ViewportSize = function(d: any)
	return viewport(d.world)
end
CG.NearPlaneZ = function()
	return -0.1
end
local function project(d: any, point: any): (any, boolean)
	local view = viewport(d.world)
	local p = prop(d, "CFrame"):PointToObjectSpace(point)
	local depth = -p.Z
	local tall = math.tan(math.rad(prop(d, "FieldOfView")) / 2)
	local k = if math.abs(depth) < 1e-6 then 1e6 else 1 / (depth * tall)
	local x = view.X / 2 + p.X * k * view.Y / 2
	local y = view.Y / 2 - p.Y * k * view.Y / 2
	return Data.v3(x, y, depth), depth > 0 and x >= 0 and x <= view.X and y >= 0 and y <= view.Y
end
CM.WorldToViewportPoint = project
CM.WorldToScreenPoint = function(d: any, point: any)
	local p, on = project(d, point)
	return Data.v3(p.X, p.Y - Gui.INSET, p.Z), on
end
CM.ViewportPointToRay = function(d: any, x: any, y: any, depth: any)
	local view = viewport(d.world)
	local tall = math.tan(math.rad(prop(d, "FieldOfView")) / 2)
	local dir = prop(d, "CFrame"):VectorToWorldSpace(Data.v3((x - view.X / 2) / (view.Y / 2) * tall, -(y - view.Y / 2) / (view.Y / 2) * tall, -1)).Unit
	return Data.Ray.new(prop(d, "CFrame").Position + dir * (depth or 0), dir)
end
CM.ScreenPointToRay = function(d: any, x: any, y: any, depth: any)
	return CM.ViewportPointToRay(d, x, y + Gui.INSET, depth)
end
CM.GetRenderCFrame = function(d: any)
	return prop(d, "CFrame")
end
CS.FieldOfView = function(d: any, v: any)
	d.props.FieldOfView = math.clamp(v, 1, 120)
end

return Gui
