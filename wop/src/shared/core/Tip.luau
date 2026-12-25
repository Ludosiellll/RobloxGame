--!strict
-- Совет проигравшему: одна главная причина, посчитанная по бою, и что сделать иначе. Приходит в событии win (v.tip).
local En = require("../data/en/Fight") :: any
local N = require("../data/Numbers")
local State = require("./State")

local Tip = {}
export type Tip = { key: string, ru: string, en: string }

local KEYS = { hit = { "Бей", "Hit" }, guard = { "Закройся", "Guard" }, dodge = { "Обойди", "Dodge" } } :: { [string]: { string } }
local GOT: { [string]: { string } } = {
	hit = { "Он бил, пока ты обходил", "They hit while you dodged" },
	guard = { "Ты бил, а он закрывался", "You hit while they guarded" },
	dodge = { "Ты закрывался, а он обходил", "You guarded while they dodged" },
}
local function times(n: number): string
	local a, b = n % 10, n % 100
	return `{n} {if a >= 2 and a <= 4 and (b < 12 or b > 14) then "раза" else "раз"}`
end
local function count(n: number): string
	return if n == 1 then "once" elseif n == 2 then "twice" else `{n} times`
end

-- стихия, которая бьёт стихию врага и сама её не боится
local function better(el: string): string?
	local best: string? = nil
	for x, row in N.strong do
		if row[el] and not (N.strong :: any)[el][x] and (best == nil or x < best) then
			best = x
		end
	end
	return best
end

function Tip.of(F: State.F, loser: number, by: string): Tip
	local me, foe = F.who[loser], F.who[3 - loser]
	local x = me.tally
	local list: { { w: number, key: string, ru: string, en: string } } = {}
	local function add(w: number, key: string, ru: string, en: string)
		table.insert(list, { w = w, key = key, ru = ru, en = en })
	end
	if x.idle >= 2 then
		add(x.idle * 11, "idle", `Ты {times(x.idle)} не нажал приказ. Нажатый приказ по своему замаху сильнее.`, `You gave no order {count(x.idle)}. Pressing your own wind-up hits harder.`)
	end
	if x.tricked >= 2 then
		add(x.tricked * 13, "tricked", `Ложный замах поймал тебя {times(x.tricked)}. Замечай, после чего он врёт.`, `A fake wind-up caught you {count(x.tricked)}. Notice what makes them lie.`)
	end
	if x.tired >= 1 then
		add(x.tired * 12, "tired", "Воля кончилась. Без точек жми то, на что замахнулся сам.", "You ran out of will. With no dots left, press your own wind-up.")
	end
	if x.bored >= 1 then
		add(x.bored * 9, "bored", "Третий одинаковый приказ подряд слабее. Меняй кнопки.", "The third same order in a row is weaker. Mix your buttons.")
	end
	for _, w in F.why do
		if w.who == foe.i then
			local el = if w.kind == "el" then better(foe.el) else nil
			add(w.v * 220, "why", w.text .. (if el then `. Попробуй против него стихию: {N.elements[el][1]}.` else ". Возьми другого бойца или допиши слово."), "")
			list[#list].en = (En[w.text] or "Bad matchup") .. (if el then `. Try this element against it: {el}.` else ". Pick another fighter or patch in a word.")
			break
		end
	end
	for o, n in x.lost do
		if n >= 2 then
			local reply = KEYS[N.counter[o]]
			add(n * 8, "order", `{GOT[o][1]}: {times(n)}. Показывает «{KEYS[o][1]}» — жми «{reply[1]}».`, `{GOT[o][2]}: {count(n)}. When they show {KEYS[o][2]}, press {reply[2]}.`)
		end
	end
	table.sort(list, function(a: any, b: any)
		return if a.w ~= b.w then a.w > b.w else a.key < b.key
	end)
	local main = list[1] or { key = "luck", ru = "Смотри на его замах и жми то, что его бьёт.", en = "Watch the wind-up and press what beats it." }
	-- насколько было близко: говорим, только если правда близко
	local gap = math.ceil(if by == "time" then foe.hp - me.hp else foe.hp)
	local near = gap > 0 and gap <= 25
	return {
		key = main.key,
		ru = (if near then `Не хватило {gap} здоровья. ` else "") .. main.ru,
		en = (if near then `{gap} health short. ` else "") .. main.en,
	}
end
return Tip
