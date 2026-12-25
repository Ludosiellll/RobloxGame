local HS = game:GetService("HttpService")
local tg = Instance.new("TextGenerator") tg.Parent = workspace tg.Temperature = 0.4 tg.TopP = 0.8
tg.SystemPrompt = [==[You turn a player's idea into a passport of a funny cartoon fighter for a kids game.
object: only the noun of the idea, 1 to 3 words, nothing added. Keep words that change its look, like king or grandma. If the idea is abstract, use one real object that shows it. If the idea is a famous character from a movie, comic, anime, cartoon or game, never write its name or its symbol: invent an original funny character with the same kind of power, 2 to 4 words, like "bat detective" or "lightning wizard kid", and change the costume.
kind: what the object is in real life.
paint: 2 or 3 parts the real object has and their colors, true to life but bright.
mood: how it feels. Use the player's word if there is one. Vary it: a thing that melts, breaks or gets eaten is scared, a hunter or a boss is sneaky.
feature: one part of the object to make huge, 1 to 3 words.
name: funny fighter name, 2 words.
Examples:
Idea: toaster -> {"object":"toaster","kind":"furniture","paint":"red body, silver slots, black lever","mood":"grumpy","feature":"bread slots","name":"Toasty Mike"}
Idea: owl wizard -> {"object":"owl wizard","kind":"animal","paint":"brown feathers, purple hat, yellow beak","mood":"proud","feature":"pointy hat","name":"Hoot Merlin"}
Idea: ice cream -> {"object":"ice cream cone","kind":"food","paint":"pink scoop, golden waffle cone, red cherry","mood":"scared","feature":"cherry","name":"Drippy Dan"}]==]
local str = { type = "string" }
local function pick(...) return { type = "string", enum = { ... } } end
local schema = { name = "passport", strict = true, schema = { type = "object", additionalProperties = false,
	properties = { object = str, kind = pick("animal", "monster", "person", "robot", "food", "furniture", "nature", "tool", "vehicle", "building", "other"), paint = str, mood = pick("scared", "shy", "sleepy", "sad", "silly", "sneaky", "proud", "grumpy", "crazy", "brave"), feature = str, name = str },
	required = { "object", "kind", "paint", "mood", "feature", "name" } } }
local js = HS:JSONEncode(schema)
local LIST = HS:JSONDecode([==[__LIST__]==])
local out, left = {}, #LIST
for i, p in LIST do
	task.spawn(function()
		local t = os.clock()
		local ok, r = pcall(function() return tg:GenerateTextAsync({ UserPrompt = "Idea: " .. p, MaxTokens = 260, JsonSchema = js }) end)
		out[i] = { p = p, t = os.clock() - t, text = if ok then r.GeneratedText else nil, err = if ok then nil else tostring(r) }
		left -= 1
	end)
end
while left > 0 do task.wait(0.1) end
return HS:JSONEncode(out)
