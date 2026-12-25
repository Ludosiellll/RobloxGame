--!strict
-- Страницы из Pages поверх базы: рамка страницы, переходы, перерисовка. Сам экран базы — Home, тосты — Toast, награды — Gain.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Economy = require("@game/ReplicatedStorage/Shared/core/Economy") :: any
local Gain = require("./Gain")
local Hardware = require("@game/ReplicatedStorage/Shared/data/Hardware") :: any
local Home = require("./Home")
local Nouns = require("@game/ReplicatedStorage/Shared/data/Nouns") :: any
local State = require("./State")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")
local Toast = require("./Toast")
local Ui = require("./Ui")

local tr, C = State.tr, Ui.C
local Hud = {}

-- Что страница получает для рисования.
export type Page = {
	f: Frame, w: number, h: number, arg: any,
	tick: (() -> ()) -> (), -- звать каждый кадр, пока страница открыта
	open: (name: string, arg: any?) -> (), close: () -> (), redraw: () -> (),
	title: (string) -> (),
	purse: (icon: string, n: number) -> (), -- число справа сверху; у токенов рисуется само
}
local MONEY = { buy = true, floor = true, gift = true, rooms = true } :: { [string]: boolean } -- где нужен кошелёк: на остальных страницах лишнее число
local pages: { [string]: { title: string, draw: (Page) -> (), keep: boolean? } } = {}
for _, name in { "Menu", "Buy", "Floor", "Rooms", "Train", "Night", "Album", "Ladder", "Daily", "Week", "Shop", "Cage", "Dealer", "Gift", "Codes", "Settings", "Looks", "Friends", "Season", "Endless", "Tour", "Round", "Guest", "Marks", "Words", "Poster" } do
	local m = script.Parent.Pages:FindFirstChild(name)
	if m then
		pages[name:lower()] = (require :: any)(m)
	end
end

local sheet = Ui.layer("Page", 10)
local paper = Ui.frame(sheet, 0, 0, 0, 0, nil, nil, { Name = "Paper", Size = UDim2.fromScale(1, 1) })
local turns: { () -> () } = {} -- страница

Hud.page = nil :: string?
Hud.arg = nil :: any

Hud.toast, Hud.reward, Hud.fly = Toast.say, Gain.reward, Gain.fly

--------------------------------------------------------------------------- страницы
local function drawPage()
	Ui.clear(paper)
	table.clear(turns)
	local name = Hud.page
	Ui.show("Page", name ~= nil)
	if not name then
		return
	end
	local W, H = Ui.size()
	local p = pages[name]
	-- комната темнеет целиком, окна посреди экрана нет
	Ui.frame(paper, -300, -200, W + 600, H + 400, C.veil, nil, { BackgroundTransparency = 0.07, Name = "Veil", Active = true })
	local x, top = Ui.top()
	local bar = math.max(54, top + 6)
	local title = Ui.text(paper, x, 0, W - x - 90, bar, tr(p.title), 28, C.text, "black", { Name = "Title" })
	Ui.button(paper, W - 72, 3, 64, 52, "", "plain", Hud.back, { icon = "close", name = "back", size = 20 })
	Gain.wallets.page = nil :: any
	local free = W - 84 -- докуда свободна строка названия: дальше кошелёк и крестик
	local function purse(icon: string, n: number): TextLabel
		local money = Ui.text(paper, W - 262, 0, 178, bar, Ui.num(math.max(0, n)), 24, C.text, "black", { TextXAlignment = Enum.TextXAlignment.Right, Name = if icon == "token" then "tokens" else icon })
		local coin = Ui.icon(paper, 0, bar / 2 - 13, 26, icon, State.color())
		local function place()
			local at = W - 90 - Ui.measure(money.Text, 24, "black") - 30
			coin.Position = UDim2.fromOffset(at, bar / 2 - 13)
			free = at - 12
		end
		place()
		table.insert(turns, place)
		return money
	end
	Toast.room = function()
		return x + Ui.measure(title.Text, title.TextSize, "black") + 18, free, bar, title
	end
	if MONEY[name] then
		Gain.wallets.page = purse("token", Gain.shown)
	end
	-- на большом экране содержимое не прилипает к верху: высота ограничена, остаток — поровну с уклоном вверх
	local w, room = W - 24, H - bar - 12
	local h = math.min(room, 390)
	local f = Ui.frame(paper, 12, bar + 4 + math.floor((room - h) * 0.42), w, h, nil, nil, { Name = "Body" })
	local P: Page = {
		f = f, w = w, h = h, arg = Hud.arg,
		tick = function(fn)
			table.insert(turns, fn)
		end,
		open = Hud.open, close = Hud.back, redraw = drawPage,
		title = function(s)
			title.Text = s
			title.TextSize = Ui.fit(s, W - x - (if MONEY[name] then 260 else 90), 28, "black", 20)
		end,
		purse = function(icon, n)
			purse(icon, n)
		end,
	}
	p.draw(P)
	if UserInputService.GamepadEnabled then
		GuiService:Select(paper)
	end
end
function Hud.open(name: string, arg: any?)
	if not pages[name] then
		return
	end
	local fresh = Hud.page ~= name
	Hud.page, Hud.arg = name, arg
	if State.screen == "base" or State.screen == "page" then
		State.screen = "page"
		Home.draw()
		drawPage()
		if fresh then
			State.play("open", 1, 0.6)
			local body = paper:FindFirstChild("Body") :: Frame?
			if body then
				Ui.rise(body, 18)
			end
		end
		State.changed()
	end
end
function Hud.back()
	if Hud.page then
		Hud.page = nil
		State.play("back")
		if State.screen == "page" then
			State.screen = "base"
		end
		drawPage()
		Home.draw(true)
		State.changed()
	end
end
Home.open = Hud.open
-- Матч начался: страница закрывается молча.
function Hud.drop()
	Hud.page = nil
	drawPage()
end

---------------------------------------------------------------------------- наружу
-- Есть ли железо лучше того, что стоит на этом месте, и пускает ли его этаж.
function Hud.improves(slot: string): boolean
	local now = Hardware.byId[State.me.base.slots[slot]]
	return now ~= nil and now.tier < Economy.tier(now.kind, State.me.base.floors) and now.tier < (if now.kind == "compute" then 12 else 5)
end
-- Сервер называет слово основой («собак»). Показываем, как его писал сам игрок.
function Hud.word(key: string): string
	local stems = { key }
	for _, n in Nouns do
		if n.id == key then
			stems = n.stems
		end
	end
	for _, a in State.me.album do
		for _, w in Text.words(a.p) do
			for _, s in stems do
				if Text.starts(Text.tokens(w)[1] or "", s) then
					return w
				end
			end
		end
	end
	for _, s in stems do
		if Text.latin(s) == (State.lang == "en") then
			return s
		end
	end
	return key
end
-- Страница перерисовывается, только когда поменялось что-то своё; где печатают (keep) — никогда.
local version = 0
function Hud.draw(force: boolean?)
	Home.draw(force)
	if Hud.page and State.screen == "page" and (force or version ~= State.version) and not pages[Hud.page].keep then
		version = State.version
		drawPage()
	end
end
function Hud.step(dt: number)
	local me = State.me
	if not me then
		return
	end
	if State.screen == "base" then
		Home.step()
	elseif State.screen == "page" then
		for _, fn in table.clone(turns) do
			fn()
		end
	end
	Gain.step(dt)
end
Ui.onSize(function()
	if State.me then
		Hud.draw(true)
	end
end)

return Hud
