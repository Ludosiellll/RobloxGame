--!strict
-- Сетка турнира: половина пар слева, половина справа, финал посередине. Победитель пары переезжает на следующее место, свой путь — цветом фракции.
local Cup = require("./Cup")
local Factions = require("@game/ReplicatedStorage/Shared/data/Factions") :: any
local Portrait = require("./Portrait")
local State = require("./State")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local Bracket = {}
type Spot = { x: number, y: number }

-- Квадрат бойца: портрет, а пока промпт скрыт — значок ИИ на её цвете.
function Bracket.face(parent: Instance, x: number, y: number, size: number, s: Cup.Seat)
	local f = Ui.frame(parent, x, y, size, size, if s.prompt then State.deep(s.ai) else State.color(s.ai or "gpd"), 5, { ClipsDescendants = true, Name = "Face" })
	if s.prompt then
		Portrait.prompt(f, s.prompt, s.ai or "gpd", 0, 0, size, size)
	else
		Ui.icon(f, size * 0.16, size * 0.16, size * 0.68, "compute", State.deep(s.ai or "gpd"))
	end
end

local function card(parent: Instance, at: Spot, w: number, h: number, s: Cup.Seat): Frame
	local ink = if s.mine then C.ink else C.text
	local f = Ui.frame(parent, at.x, at.y, w, h, if s.mine then State.color() else C.plate2, 6, { Name = if s.mine then "Mine" else "Seat" })
	if s.won == false then
		f.BackgroundTransparency = if s.mine then 0.3 else 0.6
	end
	local two = h > 120 -- на просторной карточке имя в две строки
	local foot = if two then 54 else 27
	local size = h - foot - 6
	Bracket.face(f, 5, 5, size, s)
	local x = size + 13
	local a = if s.ai then Factions[s.ai] else nil
	local mark = if s.mine then tr("ты") elseif s.kind == "ghost" then tr("запись") elseif s.kind == "bot" then tr("бот") else nil
	local y = 4
	if mark then
		Ui.note(f, x, y, w - x - 4, mark, ink).FontFace = Ui.font.bold
		y += 20
	end
	if a then
		Ui.note(f, x, y, w - x - 4, a.name, if s.mine then C.ink else C.dim)
	end
	Ui.text(f, 8, h - foot - 1, w - 12, foot, s.nick, 20, ink, "bold", { Name = "Nick", TextWrapped = two })
	return f
end

function Bracket.draw(P: any, now: Cup.Now)
	local size = now.size :: number
	local cols, rows = size * 2 - 1, 2 ^ (size - 1)
	local gap = if size > 2 then 18 else 44
	local w = math.min(250, (P.w - gap * (cols - 1)) / cols)
	local left = (P.w - w * cols - gap * (cols - 1)) / 2
	local near, far = 5, 14 -- между соперниками и между парами
	local h = math.min(if size > 2 then 92 else 150, (P.h - near * rows / 2 - far * (rows / 2 - 1)) / rows)
	h = math.min(h, (P.h - 46) / 2) -- и две карточки финала с кубком между ними
	local pair_ = h * 2 + near
	local top = (P.h - pair_ * rows / 2 - far * (rows / 2 - 1)) / 2
	local mid = P.h / 2
	local function spot(level: number, i: number): Spot
		if level == size then
			return { x = left + (size - 1) * (w + gap), y = if i == 1 then mid - 22 - h else mid + 22 }
		end
		local half = 2 ^ (size - level)
		local right = i > half
		local col = if right then cols - level else level - 1
		local y
		if level == 1 then
			local r = (i - 1) % half
			y = top + r // 2 * (pair_ + far) + r % 2 * (h + near)
		else
			y = (spot(level - 1, i * 2 - 1).y + spot(level - 1, i * 2).y) / 2
		end
		return { x = left + col * (w + gap), y = y }
	end
	local wires = Ui.frame(P.f, 0, 0, P.w, P.h, nil, nil, { Name = "Wires" })
	local function wire(a: Spot, b: Spot, color: Color3, wide: number)
		local right = a.x > b.x
		local ax, bx = if right then a.x else a.x + w, if right then b.x + w else b.x
		local ay, by = a.y + h / 2, b.y + h / 2
		local m = (ax + bx) / 2
		Ui.frame(wires, math.min(ax, m), ay - wide / 2, math.abs(m - ax), wide, color)
		Ui.frame(wires, m - wide / 2, math.min(ay, by) - wide / 2, wide, math.abs(by - ay) + wide, color)
		Ui.frame(wires, math.min(m, bx), by - wide / 2, math.abs(bx - m), wide, color)
	end
	local lit: { { any } } = {} -- пройденный путь ложится поверх остальных линий
	for level = 1, size do
		for i = 1, 2 ^ (size - level + 1) do
			local at = spot(level, i)
			local s = Cup.seat(level, i)
			if level < size then
				local to = spot(level + 1, (i + 1) // 2)
				if s and s.won then
					table.insert(lit, { at, to, if s.mine then State.color() else C.dim, s.mine })
				else
					wire(at, to, C.line, 2)
				end
			end
			if not s then
				Ui.frame(P.f, at.x, at.y, w, h, C.plate2, 6, { BackgroundTransparency = 0.7, Name = "Empty" })
				continue
			end
			local f = card(P.f, at, w, h, s)
			f.ZIndex = 2
			local key = `{level}-{i}`
			if level > 1 and not now.shown[key] then
				-- откуда пришёл: место победителя в прошлом круге
				for k = i * 2 - 1, i * 2 do
					local b = Cup.seat(level - 1, k)
					if b and b.won then
						local from = spot(level - 1, k)
						f.Position, f.ZIndex = UDim2.fromOffset(from.x, from.y), 3
						Ui.tween(f, 0.6, { Position = UDim2.fromOffset(at.x, at.y) }, Enum.EasingStyle.Quint, 0.25)
						State.play("card", 1.1, 0.5)
					end
				end
			end
			now.shown[key] = true
			if level == size and s.won then
				local c = Ui.icon(P.f, at.x + w - 36, at.y + 6, 28, "crown", if s.mine then C.ink else State.color())
				c.ZIndex = 4
				Ui.pop(c, 1.6)
			end
			if s.live and i % 2 == 1 and level < size then -- этот бой ещё идёт
				local d = 28
				Ui.icon(Ui.frame(P.f, at.x + w - d - 6, at.y + h + near / 2 - d / 2, d, d, C.ink, 14, { ZIndex = 4, Name = "Live" }), 5, 5, d - 10, "fight", C.text)
			end
		end
	end
	for _, l in lit do
		wire(l[1], l[2], l[3], if l[4] then 5 else 3)
	end
	local x = left + (size - 1) * (w + gap)
	Ui.icon(P.f, x + w / 2 - 18, mid - 18, 36, "cup", State.color())
	if mid - 22 - h > 30 then
		Ui.text(P.f, x, mid - 22 - h - 30, w, 28, tr("Финал"), 20, C.text, "black", Ui.MIDDLE)
	end
end

return Bracket
