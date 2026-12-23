--!strict
-- Счётчики для проверки идеи: нырял ли человек сам, жал ли «Вежливо», бил ли в гонг, начал ли сам третий заход.
-- Одна строка в журнал сервера на заход и таблица, которая уходит клиентам вместе с итогом.

local Types = require("@game/ReplicatedStorage/Shared/core/Types")

export type Row = {
	name: string,
	dives: number, -- нырнул сам
	swallowed: number,
	polite: number,
	gong: number,
	runs: number, -- какой это заход за вход на сервер
	third: boolean?, -- нажал ли сам «Ещё раз» перед третьим заходом; nil — до третьего не дошёл
}

local Metrics = {}

type Session = { runs: number, third: boolean? }
local sessions: { [number]: Session } = {}
local started = 0

local function session(id: number): Session
	local s = sessions[id]
	if not s then
		s = { runs = 0, third = nil } :: Session
		sessions[id] = s
	end
	return s
end

function Metrics.forget(id: number)
	sessions[id] = nil
end

-- pressed — кто сам нажал «Ещё раз» на прошлом итоге.
function Metrics.runStarted(ids: { number }, pressed: { [number]: boolean })
	started += 1
	for _, id in ids do
		local s = session(id)
		s.runs += 1
		if s.runs == 3 then
			s.third = pressed[id] == true
		end
	end
end

-- Вошёл посреди захода: для него это тоже заход.
function Metrics.joined(id: number)
	session(id).runs += 1
end

function Metrics.row(id: number, name: string, stats: Types.Stats): Row
	local s = session(id)
	return {
		name = name,
		dives = stats.dives,
		swallowed = stats.swallowed,
		polite = stats.polite,
		gong = stats.gong,
		runs = s.runs,
		third = s.third,
	}
end

function Metrics.line(row: Row): string
	local third = if row.third == nil then "" elseif row.third then ", третий начал сам" else ", третий начался без него"
	return `{row.name}: нырнул {row.dives}, проглочен {row.swallowed}, вежливо {row.polite}, гонг {row.gong}, заход {row.runs}{third}`
end

function Metrics.report(level: number, win: boolean, coins: number, seconds: number, rows: { Row })
	local parts = {}
	for _, row in rows do
		table.insert(parts, Metrics.line(row))
	end
	print(
		`[Проверка] заход {started}, уровень {level}, {if win then "побег" else "не успели"}, {math.round(seconds)} с, добыча {coins} | `
			.. table.concat(parts, " | ")
	)
end

return Metrics
