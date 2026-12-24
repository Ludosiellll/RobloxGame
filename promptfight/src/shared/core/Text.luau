--!strict
-- Слова и буквы. Кириллица в Luau — байты, поэтому строчные буквы и длина считаются здесь.
local Text = {}

local function set(list: string): { [string]: boolean }
	local out = {}
	for w in list:gmatch("%S+") do
		out[w] = true
	end
	return out
end
Text.set = set

-- слова, которые не тратят контекст
local FREE = set("с со в во на и из к от для без а но у о за под над the a an of and with in on to")
Text.FREE = FREE

-- строчные буквы, «ё» как «е»; всё, что не буква и не цифра, разделяет слова
function Text.tokens(s: string): { string }
	local out, word = {}, {}
	if not utf8.len(s) then
		return out
	end
	for _, c in utf8.codes(s) do
		if c >= 0x410 and c <= 0x42F or c >= 65 and c <= 90 then
			c += 32
		elseif c == 0x401 or c == 0x451 then
			c = 0x435
		end
		if c >= 0x430 and c <= 0x44F or c >= 97 and c <= 122 or c >= 48 and c <= 57 then
			table.insert(word, utf8.char(c))
		elseif #word > 0 then
			table.insert(out, table.concat(word))
			table.clear(word)
		end
	end
	if #word > 0 then
		table.insert(out, table.concat(word))
	end
	return out
end

function Text.words(s: string): { string }
	local out = {}
	for _, w in Text.tokens(s) do
		if not FREE[w] then
			table.insert(out, w)
		end
	end
	return out
end

function Text.len(s: string): number
	return (utf8.len(s)) or #s
end

-- первые n знаков
function Text.cut(s: string, n: number): string
	if Text.len(s) <= n then
		return s
	end
	return s:sub(1, (utf8.offset(s, n + 1) :: number) - 1)
end

function Text.trim(s: string): string
	return (s:match("^%s*(.-)%s*$")) or ""
end

-- одна строка без управляющих знаков, не длиннее n знаков; битый UTF-8 превращается в пустую строку
function Text.clean(s: any, n: number): string
	if type(s) ~= "string" or #s > n * 8 or not utf8.len(s) then
		return ""
	end
	return Text.cut(Text.trim(((s :: string):gsub("%c", " "):gsub("%s+", " "))), n)
end

function Text.latin(w: string): boolean
	return w:match("^[a-z0-9]+$") ~= nil
end

function Text.starts(w: string, s: string): boolean
	return w:sub(1, #s) == s
end

return Text
