--!strict
-- Помощники для прохождения игры на поддельном движке.
local Stage = require("./Stage") :: any

return function(t: any): any
	local function clean(e: any)
		t.eq(Stage.errors(e), "")
	end
	local function texts(c: any): string
		local out = {}
		for _, d in c:find(function(d: any)
			return d.desc.isa.TextLabel or d.desc.isa.TextButton
		end) do
			table.insert(out, d.props.Text or "")
		end
		return table.concat(out, "|")
	end
	local function has(c: any, text: string)
		t.truthy(texts(c):find(text, 1, true), `нет «{text}» на экране: {texts(c)}`)
	end
	local function press(c: any, name: string)
		local b = Stage.button(c, name)
		t.truthy(b, `нет кнопки {name}: {texts(c)}`)
		c:click(b)
	end
	local function wait(e: any, c: any, name: string, seconds: number)
		t.truthy(e:run(seconds, function()
			return Stage.button(c, name) ~= nil
		end), `не дождались {name}: {texts(c)}`)
	end
	local function write(c: any, text: string)
		c:type(Stage.button(c, "prompt"), text)
		press(c, "send")
	end
	local function enter(e: any, o: any, ai: string?): any
		local c = e:join(o)
		wait(e, c, "pick-" .. (ai or "gpd"), 8)
		press(c, "pick-" .. (ai or "gpd"))
		wait(e, c, "prompt", 4)
		return c
	end
	local function saved(e: any, id: number): any
		local _, store = next(e.stores)
		local row = store and store[`p{id}`]
		return row and row.data
	end
	return { clean = clean, texts = texts, has = has, press = press, wait = wait, write = write, enter = enter, saved = saved }
end
