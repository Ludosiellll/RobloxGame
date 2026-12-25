--!strict
-- «Мой плакат»: своё слово на плакатах толпы неделю, во всех своих боях. Едет в рецепте (Recipe.poster), силы не даёт.
-- Другим видны только слова словаря, и то после фильтра Roblox; слово из сохранения фильтр проверяет заново при каждом входе, до ответа плакат пуст.

local Actions = require("./Actions")
local Filter = require("./Filter")
local Log = require("./Log")
local Public = require("@game/ReplicatedStorage/Shared/core/Public")
local Seat = require("./Seat")
local Shop = require("./Shop")
local Store = require("./Store")
local Text = require("@game/ReplicatedStorage/Shared/core/Text")

type Profile = Store.Profile
type Paper = { text: string, till: number }
local Poster = {}
Poster.TIME, Poster.LONG = 7 * 86400, 24
local fine: { [Player]: string } = {} -- что фильтр пропустил на этом сервере
local after: { [Player]: number } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end
local function paper(p: Profile): Paper?
	local x = p.more.poster
	return if type(x) == "table" and type(x.text) == "string" and type(x.till) == "number" and x.till > now() then x else nil
end
-- Слово на плакатах этого игрока; nil — плаката нет или фильтр ещё не ответил.
function Poster.text(player: Player): string?
	local p = Store.get(player)
	local x = if p then paper(p) else nil
	return if x and fine[player] == x.text then x.text else nil
end

-- Потратить купленный плакат. Висит прежний — слово меняется, неделя прибавляется.
function Poster.use(c: Actions.Ctx, raw: any)
	local player, p = c.player, c.p
	if (p.credits.poster or 0) < 1 then
		return
	end
	local word = Text.clean(raw, Poster.LONG)
	if word ~= "" and not Public.whole(word) then
		Seat.toast(player, "Этого слова нет в словаре, другим его показать нельзя. Возьми другое.")
		return
	end
	local text = Filter(player, word, Poster.LONG, 2)
	if not text or Seat.of(player) ~= c.seat or not Public.whole(text) or not Shop.take(player, "poster") then
		return
	end
	local old = paper(p)
	p.more.poster = { text = text, till = (if old then old.till else now()) + Poster.TIME }
	fine[player] = text
	Seat.tell(player, "reward", { kind = "poster", text = text, till = p.more.poster.till })
	Log.event(player, "poster")
	Seat.me(player)
end

function Poster.start()
	Seat.view(function(_, p, me)
		local x = paper(p)
		me.poster = if x then { text = x.text, till = x.till } else nil
	end)
end
function Poster.leave(player: Player)
	fine[player], after[player] = nil, nil
end
function Poster.step(t: number)
	for _, seat in Seat.list() do
		local player, p = seat.player, Store.get(seat.player)
		local x = if p then paper(p) else nil
		if x and fine[player] ~= x.text and t >= (after[player] or 0) then
			after[player] = t + 60
			task.spawn(function()
				if Public.whole(x.text) and Filter.stored(player, x.text) == x.text and Seat.of(player) == seat then
					fine[player] = x.text
				end
			end)
		end
	end
end

return Poster
