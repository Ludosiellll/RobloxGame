--!strict
-- Зрители: две сетки на каждого, руки вверх на радости, без сеток — никого.
local Instances = require("../../roblox/tests/engine/Instances") :: any
local Ring = require("./Ring") :: any
local Rigs = require("./Rigs") :: any
local Stage = require("./Stage") :: any
local Kit = Rigs.load("src/shared/data/Kit")
local KINDS = { "sign", "corn", "cap", "scarf", "finger", "beard" }

-- поддельная загрузка знает только звуки: сетки отдаём ей по одной ссылке
local Provider = Instances.class("ContentProvider")
local sounds = Provider.PreloadAsync
Provider.PreloadAsync = function(d: any, list: any, fn: any)
	local first = list[1]
	if type(first) == "string" or first.ClassName ~= "MeshPart" then
		return sounds(d, list, fn)
	end
	local ids = {}
	for i in list do
		ids[i] = `rbxassetid://{i}`
	end
	return sounds(d, ids, fn)
end
Instances.class("MeshPart").ApplyMesh = function() end -- в движке есть, в поддельном не описан
-- в поддельном движке папка набора пустая: ставим образцы сами
local function deliver(r: any)
	local g = r.c.world.globals
	local kit = g.game:GetService("ReplicatedStorage"):FindFirstChild("Kit")
	for name in Kit do
		if name:sub(1, 4) == "fan_" then
			local p = g.Instance.new("MeshPart")
			p.Name = name
			p.Parent = kit
		end
	end
end
type Seen = { all: number, own: number, up: number, near: number, away: boolean, sizes: boolean }
local function look(r: any): Seen
	local s: Seen = { all = 0, own = 0, up = 0, near = 0, away = true, sizes = true }
	for _, c in r.client().Pool.folder:GetChildren() do
		if c.Name:sub(1, 4) == "fan_" then
			s.all += 1
			s.own += if c.Name:sub(-4) == "_own" then 1 else 0
			s.up += if c.Name:find("_up") then 1 else 0
			local e = Kit[c.Name]
			local k = c.Size.Y / e.size.Y
			s.sizes = s.sizes and k > 0.8 and k < 1.25 and math.abs(c.Size.X / e.size.X - k) < 0.01
			if c.Position.Y > -100 then
				s.away = false
				s.near += 1
			end
		end
	end
	return s
end

return function(t: any)
	t.test("фигуры: шесть, у каждой спокойный вид и радость, две сетки и до 700 треугольников", function()
		for _, kind in KINDS do
			for _, up in { "", "_up" } do
				local a, b = Kit[`fan_{kind}{up}`], Kit[`fan_{kind}{up}_own`]
				t.truthy(a and b and a.id ~= "" and b.id ~= "", kind .. up)
				t.truthy(a.tris + b.tris <= 700, `{kind}{up}: {a.tris + b.tris}`)
				t.truthy(math.abs(b.at.Y - b.size.Y / 2) < 0.1, `{kind}{up}: ступни не в нуле`)
			end
		end
	end)
	t.test("бой: зрители сидят, на радости вскидывают руки и опускают, деталей две на каждого", function()
		local r = Ring.new({ touch = false })
		deliver(r)
		r.fight({ a = "кот с мечом", b = "дракон", stay = true })
		r.run(4)
		local calm = look(r)
		t.eq({ calm.all, calm.own, calm.near }, { 70, 35, 70 }) -- 11 за рингом и по 12 с боков, остальным места нет
		t.truthy(calm.sizes, "размеры из набора")
		local T = r.client()
		T.Crowd.cheer(1.7)
		r.run(0.6)
		t.eq(Stage.errors(r.e), "")
		local glad = look(r)
		t.eq(glad.all, 70)
		t.truthy(glad.up > 50 and glad.sizes, tostring(glad.up))
		T.Crowd.cheer = function() end -- бой больше не радует
		r.run(5)
		t.eq(look(r).up, 0)
	end)
	t.test("сеток ещё нет — зрителей не видно, пришли — появились", function()
		local r = Ring.new({ touch = false })
		r.fight({ a = "кот с мечом", b = "дракон", stay = true })
		r.run(4)
		t.eq(look(r).all, 0)
		deliver(r)
		r.run(2)
		t.eq(look(r).all, 70)
		t.eq(Stage.errors(r.e), "")
	end)
end
