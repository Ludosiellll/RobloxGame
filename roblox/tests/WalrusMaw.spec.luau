--!strict
-- Пасть, веки и пуговицы моржа в поддельном движке: стоят на своих местах при любом развороте импорта, раскрываются от самих клипов.
-- Клипы и кости — из roblox/local; если его нет, проверяется только отказ без деталей.
local Engine = require("./engine/Engine") :: any
local WalrusKit = require("./WalrusKit")

local fs = (require)("@lune/fs") :: any
local ROOT = (debug.info(1, "s") :: string):gsub('^%[string "', ""):gsub('"%]$', ""):gsub("tests/WalrusMaw%.spec%.?l?u?a?u?$", "")

local STAGE = [[
	local Rig = require("./WalrusRig")
	local WalrusMaw = require("./WalrusMaw")
	local clips = require("@game/ReplicatedStorage/Shared/Clips")
	local function ok(v: any, text: string)
		if not v then error(text, 2) end
	end
	local HOME = CFrame.lookAlong(Vector3.new(10, 2, -5), Vector3.new(1, 0, 0.4))
	local function build(): Model
		local model = Instance.new("Model")
		local part = Instance.new("MeshPart")
		part.Size, part.CFrame = Vector3.new(4, 7, 3), CFrame.new(3, 0, -7) * CFrame.Angles(0, math.pi, 0)
		part.Parent = model
		model.PrimaryPart = part
		local made: { Bone } = {}
		for i, name in clips.bones do
			local b = Instance.new("Bone")
			b.Name = name
			b.CFrame = CFrame.new(clips.rest[i * 3 - 2], clips.rest[i * 3 - 1], clips.rest[i * 3])
			b.Parent = made[clips.parents[i] ] or part
			made[i] = b
		end
		model.Parent = workspace
		return model
	end
	-- детали в ряд, как в maw.glb; world — куда импорт повернул ряд, own — оси самой сетки
	local function pieces(world: number, own: number): Model
		local model = Instance.new("Model")
		for i, name in { "Maw", "Tongue", "Lid", "Button", "Fangs" } do
			local p = Instance.new("MeshPart")
			p.Name = name
			p.CFrame = CFrame.Angles(0, world, 0) * CFrame.new(0, 3, (i - 1) * 4) * CFrame.Angles(0, own, 0)
			p.Parent = model
		end
		return model
	end
]]

local OPEN = [[
	local rig = Rig.new(build(), clips, { height = 13 }) :: Rig.Rig
	rig.air = 0
	rig:place(HOME)
	ok(WalrusMaw.new(rig, clips, nil, workspace) == nil, "без деталей пасти нет")
	local first: { [string]: CFrame } = {}
	for turn, axes in { { 0, 0 }, { math.pi, 0 }, { math.pi, math.pi }, { 0, math.pi } } do
		local maw = WalrusMaw.new(rig, clips, pieces(axes[1], axes[2]), workspace) :: WalrusMaw.Maw
		ok(maw, "детали не приняты")
		rig:stop()
		rig:step(0, 1)
		rig:step(0.01, 1)
		maw:step()
		ok(maw.open < 0.03 and maw.pieces.Maw.part.Transparency == 1, "в покое рот закрыт")
		for i = 1, 3 do
			local at = HOME:PointToObjectSpace(maw.pieces["Button" .. i].part.Position)
			ok(at.X < -1 and at.Z < -0.5 and at.Y > 5 and at.Y < 11, `пуговица {i} не на куртке: {at}`)
			ok(maw:button(i).LookVector:Dot(HOME.LookVector) > 0.3, "пуговица смотрит внутрь")
		end
		maw.buttons = 1
		maw:step()
		ok(maw.pieces.Button1.part.Transparency == 1 and maw.pieces.Button3.part.Transparency == 0, "отлетают сверху")
		rig:play("yawn", { start = 0, fade = 0.01, loop = true })
		for t = 1.2, 5.3, 0.1 do
			rig:step(t, 0.1)
			maw:step()
			ok(maw.open > 0.9, `в {t} с рот раскрыт на {maw.open}`)
			ok(maw.shut.L > 0.9 and maw.shut.R > 0.9, "глаза открыты")
			local lips = HOME:ToObjectSpace(maw:mouth())
			ok(lips.Y > 3.5 and lips.Y < 6 and lips.Z < -5 and lips.LookVector.Z < -0.85, `рот не перед человеком в {t} с: {lips}`)
			ok(HOME:PointToObjectSpace(maw:core().Position).Z > lips.Z + 1, "Сердце не в глубине")
			ok(maw.pieces.Maw.part.Size.X > 3.5, "рот узкий")
			ok(maw.pieces.Fangs.part.Transparency == 0, "верхние зубы не выросли")
		end
		rig:step(3.1, 0.1)
		maw:step()
		if turn == 1 then print(`пасть {HOME:PointToObjectSpace(maw.pieces.Maw.part.Position)} веко {HOME:PointToObjectSpace(maw.pieces.LidL.part.Position)} пуговица {HOME:PointToObjectSpace(maw.pieces.Button3.part.Position)}`) end
		for id, piece in maw.pieces do
			if piece.part.Transparency == 1 then continue end
			-- в мире сетка должна стоять одинаково, как бы её ни повернул импорт
			local file = piece.part.CFrame * piece.turn:Inverse()
			local was = first[id] or file
			first[id] = file
			ok((file.Position - was.Position).Magnitude < 1e-3 and file.LookVector:Dot(was.LookVector) > 0.9999, `{id}: импорт {turn} стоит иначе`)
		end
		for name in WalrusMaw.GRIPS do
			local at = HOME:PointToObjectSpace(WalrusMaw.grip(rig, name).Position)
			ok(at.Magnitude < 14, "вещь не в руке")
		end
		maw:destroy()
	end
]]

return function(t: any)
	local raw = WalrusKit.real()
	if not raw or not raw.clips.yawn then
		print("WalrusMaw: roblox/local не собран, пасть не проверена")
		return
	end
	local files: { [string]: string } = {
		["src/client/Main.client.luau"] = STAGE .. OPEN .. '\nprint("ГОТОВО")',
		["src/server/Main.server.luau"] = "return",
		["src/shared/Clips.luau"] = fs.readFile(ROOT .. "local/WalrusClips.luau"),
	}
	for _, name in { "src/client/WalrusRig.luau", "src/client/WalrusMaw.luau", "src/shared/core/ClipMath.luau" } do
		files[name] = fs.readFile(ROOT .. name)
	end
	for i = 2, 9 do
		local part = ROOT .. `local/WalrusClips{i}.luau`
		if fs.isFile(part) then
			files[`src/shared/WalrusClips{i}.luau`] = fs.readFile(part)
		end
	end
	t.test("maw: opens with the yawn clip, stands the same for any import turn", function()
		local e = Engine.new({ files = files })
		e:start()
		e:join({ name = "A" })
		e:run(0.5)
		for _, x in e.errors do
			error(x.message)
		end
		local done = false
		for _, line in e.log do
			done = done or line.text:find("ГОТОВО", 1, true) ~= nil
			if line.text:find("пасть", 1, true) then print("WalrusMaw: " .. line.text) end
		end
		t.truthy(done, "сценарий не дошёл до конца")
	end)
end
