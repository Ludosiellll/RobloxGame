local GS, HS, AS = game:GetService("GenerationService"), game:GetService("HttpService"), game:GetService("AssetService") :: any
local LIST = HS:JSONDecode([==[__LIST__]==])
local busy = false
local out, left = {}, #LIST
for i, q in LIST do
	task.spawn(function()
		task.wait((i - 1) * 1.2)
		local t = os.clock()
		local ok, m = pcall(function() return GS:GenerateModelAsync({ TextPrompt = q.p, Size = Vector3.new(q.s[1], q.s[2], q.s[3]), MaxTriangles = q.n or 3000 }, if q.g then { SchemaDefinition = { Groups = q.g } } else { PredefinedSchema = "Body1" }) end)
		local r: any = { p = q.p, id = q.id, t = os.clock() - t, err = if ok then nil else tostring(m) }
		out[i] = r
		if ok then
			local d = m:FindFirstChildWhichIsA("MeshPart", true)
			r.size = { d.Size.X, d.Size.Y, d.Size.Z }
			if q.drop then for _, x in m:GetChildren() do if table.find(q.drop, x.Name) then x:Destroy() end end end
			r.parts = {}
			for _, x in m:GetDescendants() do if x:IsA("MeshPart") then local c = x.CFrame table.insert(r.parts, { n = x.Name, up = x.Parent.Name, s = { x.Size.X, x.Size.Y, x.Size.Z }, cf = { c:GetComponents() } }) end end
			local ok2, res, id
			for try = 1, 14 do
				while busy do task.wait(0.1) end
				busy = true
				ok2, res, id = pcall(function() return AS:CreateAssetAsync(m, Enum.AssetType.Model, { Name = "prompts probe", Description = "probe", CreatorId = 1407395033, CreatorType = Enum.AssetCreatorType.User, IsPackage = false }) end)
				busy = false
				if type(id) == "number" then break end
				r.why = tostring(res) .. " " .. tostring(id)
				task.wait(4)
			end
			if ok2 and type(id) == "number" then
				local ok3, l = pcall(function() return game:GetService("InsertService"):LoadAsset(id) end)
				r.asset = id
				if ok3 then
					for _, x in l:GetDescendants() do if x:IsA("MeshPart") then for _, p in r.parts do if p.n == x.Name and p.up == x.Parent.Name then p.mesh, p.tex = x.MeshId:match("%d+"), x.TextureID:match("%d+") end end end end
					local x = l:FindFirstChildWhichIsA("MeshPart", true) r.mesh, r.tex = x.MeshId:match("%d+"), x.TextureID:match("%d+") else r.up = tostring(l) end
			else r.up = tostring(res) end
		end
		left -= 1
	end)
end
while left > 0 do task.wait(0.3) end
return HS:JSONEncode(out)
