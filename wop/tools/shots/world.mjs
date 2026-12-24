// Подставной мир для снимков, пока настоящего World нет: предметы из запечённых glb и простая комната. node world.mjs <папка glb> <куда .luau>
import { readdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
const [dir, out] = process.argv.slice(2)
const v = (a) => `Vector3.new(${a.join(',')})`
const rows = [], sizes = []
for (const f of readdirSync(dir).filter((f) => f.endsWith('.json'))) {
  const d = JSON.parse(readFileSync(join(dir, f), 'utf8'))
  if (!d.parts || !d.size) continue
  const parts = Object.entries(d.parts).map(([n, p]) => `{"${n}",${v(p.size)},${v(p.at)}}`).join(',')
  rows.push(`\t["${d.name}"]={${parts}},`)
  sizes.push(`\t["${d.name}"]={id=1,size=${v(d.size)},at=${v(d.at)}},`)
}
writeFileSync(out, `--!strict
local Places = require("@game/ReplicatedStorage/Shared/Places")
local list: { [string]: { { any } } } = {
${rows.join('\n')}
}
local M = {}
function M.start()
	local props = Instance.new("Folder")
	props.Name = "Props"
	for name, parts in list do
		local m = Instance.new("Model")
		m.Name = name
		for _, p in parts do
			local x = Instance.new("Part")
			x.Name, x.Size, x.CFrame, x.Anchored = p[1], p[2], CFrame.new(p[3]), true
			x:SetAttribute("Glb", name .. "/" .. p[1])
			if p[1]:find("glow") then x.Material = Enum.Material.Neon end
			x.Parent = m
		end
		m.Parent = props
	end
	props.Parent = game:GetService("ReplicatedStorage")
	local function box(s: Vector3, at: CFrame, c: string, mat: Enum.Material?)
		local x = Instance.new("Part")
		x.Anchored, x.Size, x.CFrame, x.Color, x.Material = true, s, at, Color3.fromHex(c), mat or Enum.Material.SmoothPlastic
		x.Parent = workspace
		return x
	end
	box(Vector3.new(240, 1, 160), CFrame.new(0, -0.5, 0), "#4b4a4d")
	for i = 1, Places.PLOTS do
		local at = Places.plot(i)
		box(Vector3.new(26, 0.4, 16), at * CFrame.new(0, -0.2, 0), "#7d5a3c")
		box(Vector3.new(26, 11, 0.5), at * CFrame.new(0, 5.5, 8), "#2f5d63")
		box(Vector3.new(0.5, 11, 16), at * CFrame.new(-13, 5.5, 0), "#34676d")
		box(Vector3.new(0.5, 11, 16), at * CFrame.new(13, 5.5, 0), "#34676d")
		box(Vector3.new(26, 0.4, 16), at * CFrame.new(0, 11, 0), "#274b50")
		box(Vector3.new(6.4, 0.4, 2.6), at * Places.desk() * CFrame.new(0, 3, 0), "#a8713f")
		box(Vector3.new(3, 2, 0.3), at * Places.desk() * CFrame.new(0.4, 4.4, -0.6), "#15181a")
		box(Vector3.new(8.6, 0.3, 1.6), at * Places.desk() * CFrame.new(0, 7.2, -0.7), "#a8713f")
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = Color3.fromHex("#ffcf94"), 26, 2.2
		l.Parent = box(Vector3.new(3, 0.3, 0.6), at * CFrame.new(-2, 10.6, 0), "#ffe2b8", Enum.Material.Neon)
	end
	box(Vector3.new(52, 0.6, 52), CFrame.new(0, 0.3, 0), "#5c5a5e")
end
return M
`)
writeFileSync(out.replace('.luau', '.sizes.luau'), `--!strict\nreturn {\n${sizes.join('\n')}\n} :: any\n`)
