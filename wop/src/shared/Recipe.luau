--!strict
-- По сети идёт не боец, а рецепт: слова и уровни. Боец из него у всех выходит одинаковый.
local Fight = require("./core/Fight")
local Lexicon = require("./core/Lexicon")
local Rng = require("./core/Rng")
local Rules = require("./core/Rules")

-- edge и tune — поправки силы для первых соперников и задания дня
export type Recipe = { prompt: string, hint: string?, ai: string, size: number, training: number, patches: number, seed: number, edge: number?, tune: number?, nick: string, user: number?, bot: boolean? }
-- place — номер арены; start — время сервера, с которого идут шаги
export type Match = { id: number, place: number, a: Recipe, b: Recipe, seed: number, start: number, patches: { { tick: number, who: number, text: string } }, kind: string, over: number? }

local Recipe = {}

function Recipe.build(r: Recipe): Rules.Fighter
	local raw = Lexicon.fromWords(r.prompt, r.hint)
	local f = Rules.hallucinate(Rules.normalize(raw, r.size, r.prompt), r.ai, r.training, Rng.new(r.seed))
	f.edge = r.edge or 0
	f.tune += r.tune or 0
	return f
end

function Recipe.fight(m: Match): Fight.Fight
	return Fight.new(Recipe.build(m.a), Recipe.build(m.b), { seed = m.seed, aiA = m.a.ai, aiB = m.b.ai, patchesA = m.a.patches, patchesB = m.b.patches })
end

-- Довести бой до нужного шага, применив дополнения к промпту в их шаги.
function Recipe.advance(F: Fight.Fight, m: Match, tick: number, on: ((e: any) -> ())?)
	while not F.win and F.tick < tick do
		for _, p in m.patches do
			if p.tick == F.tick then
				Fight.patch(F, p.who, p.text)
			end
		end
		for _, e in Fight.step(F) do
			if on then
				on(e)
			end
		end
	end
end

return Recipe
