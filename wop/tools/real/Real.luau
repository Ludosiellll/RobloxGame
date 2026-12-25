-- Подмена того, чего нет на сервере без людей: игрок, клиентские службы, почта. Всё остальное — настоящий Roblox.
local Real = {}
local function signal()
	local s = { list = {} }
	function s:Connect(f) local c = { f = f, Connected = true } function c:Disconnect() c.Connected = false local i = table.find(s.list, c) if i then table.remove(s.list, i) end end table.insert(s.list, c) return c end
	function s:Once(f) local c c = s:Connect(function(...) c:Disconnect() f(...) end) return c end
	function s:Wait() local t = coroutine.running() s:Once(function(...) task.spawn(t, ...) end) return coroutine.yield() end
	function s:Fire(...) for _, c in table.clone(s.list) do task.spawn(c.f, ...) end end
	return s
end
Real.signal = signal
-- своё поверх настоящей службы; записи в службу глотаем, если она их не даёт
local function wrap(name, own)
	local real = game:GetService(name)
	return setmetatable({}, { __index = function(_, k)
		if own[k] ~= nil then return own[k] end
		local v = real[k]
		if type(v) == "function" then return function(_, ...) return v(real, ...) end end
		return v
	end, __newindex = function(_, k, v) if own[k] ~= nil then own[k] = v else real[k] = v end end })
end
------------------------------------------------------------------- игрок
local list = {}
local Players = { PlayerAdded = signal(), PlayerRemoving = signal(), UserSubscriptionStatusChanged = signal(), LocalPlayer = nil }
function Players:GetPlayers() return table.clone(list) end
function Players:GetPlayerByUserId(id) for _, p in list do if p.UserId == id then return p end end return nil end
Real.Players = wrap("Players", Players)
function Real.join(id, name)
	local gui = Instance.new("Folder") gui.Name = "PlayerGui" gui.Parent = game:GetService("ReplicatedStorage")
	local body = Instance.new("Model") body.Name = name
	for _, n in { "HumanoidRootPart", "Head", "UpperTorso" } do local p = Instance.new("Part") p.Name, p.Size, p.Anchored = n, Vector3.new(2, 2, 1), true p.Parent = body end
	body.PrimaryPart = body:FindFirstChild("HumanoidRootPart")
	Instance.new("Humanoid").Parent = body
	body.Parent = workspace
	local p = { UserId = id, Name = name, DisplayName = name, LocaleId = "en-us", AccountAge = 400, MembershipType = Enum.MembershipType.None, Character = body, CharacterAdded = signal(), CharacterRemoving = signal(), Parent = Real.Players, at = {} }
	function p:GetJoinData() return {} end
	function p:IsFriendsWith() return false end
	function p:GetFriendsOnline() return {} end
	function p:FindFirstChildOfClass(c) return if c == "PlayerGui" then gui else nil end
	function p:FindFirstChild(c) return if c == "PlayerGui" then gui else nil end
	p.WaitForChild = p.FindFirstChild
	p.PlayerGui = gui
	function p:IsA(c) return c == "Player" or c == "Instance" end
	function p:SetAttribute(k, v) p.at[k] = v end
	function p:GetAttribute(k) return p.at[k] end
	function p:Kick(why) print("KICK", why) end
	table.insert(list, p)
	Players.LocalPlayer = Players.LocalPlayer or p
	return p
end
function Real.enter(p) Players.PlayerAdded:Fire(p) end
function Real.exit(p) table.remove(list, table.find(list, p)) Players.PlayerRemoving:Fire(p) end
------------------------------------------------------------------- почта: копируем, как настоящая
local function copy(v, path)
	if type(v) ~= "table" then
		if type(v) == "function" then warn("в письме функция", path) end
		return v
	end
	local n, s, out = 0, 0, {}
	for k, x in v do
		if type(k) == "number" then n += 1 else s += 1 end
		out[k] = copy(x, `{path}.{k}`)
	end
	if n > 0 and (s > 0 or n ~= #v) then warn("письмо исказится: смешанные или дырявые ключи", path, n, s, #v) end
	return out
end
Real.mail = {}
local Net = { by = {} }
function Net.start() end
function Net.get(name)
	if not Net.by[name] then
		local r = { OnClientEvent = signal(), OnServerEvent = signal() }
		local function toClient(p, ...) if p == Players.LocalPlayer then local a = table.pack(...) Real.mail[name] = (Real.mail[name] or 0) + 1 for i = 1, a.n do a[i] = copy(a[i], `{name}#{i}`) end r.OnClientEvent:Fire(table.unpack(a, 1, a.n)) end end
		function r:FireClient(p, ...) toClient(p, ...) end
		function r:FireAllClients(...) for _, p in list do toClient(p, ...) end end
		function r:FireServer(...) r.OnServerEvent:Fire(Players.LocalPlayer, ...) end
		Net.by[name] = r
	end
	return Net.by[name]
end
Real.Net = Net
------------------------------------------------------------------- службы клиента
local step = signal()
Real.slow, Real.frames, Real.spent = 0, 0, 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	local at = os.clock()
	step:Fire(dt)
	local d = os.clock() - at
	Real.slow, Real.frames, Real.spent = math.max(Real.slow, d), Real.frames + 1, Real.spent + d
end)
Real.RunService = wrap("RunService", { RenderStepped = step, IsClient = function() return true end })
Real.ContextActionService = wrap("ContextActionService", { BindActionAtPriority = function() end, BindAction = function() end, UnbindAction = function() end })
Real.GuiService = wrap("GuiService", { TouchControlsEnabled = true, SelectedObject = false, Select = function() end, TopbarInset = Rect.new(100, 0, 700, 36), ReducedMotionEnabled = false, GetPropertyChangedSignal = function() return signal() end })
Real.UserInputService = wrap("UserInputService", { TouchEnabled = true, GamepadEnabled = false, KeyboardEnabled = false, InputBegan = signal(), InputChanged = signal(), InputEnded = signal(), OnScreenKeyboardVisible = false, OnScreenKeyboardPosition = Vector2.zero, GetPropertyChangedSignal = function() return signal() end })
Real.SocialService = wrap("SocialService", { CanSendGameInviteAsync = function() return true end, PromptGameInvite = function() end })
Real.StarterGui = wrap("StarterGui", { SetCoreGuiEnabled = function() end, SetCore = function() end })
Real.CaptureService = wrap("CaptureService", {})
Real.LocalizationService = wrap("LocalizationService", { RobloxLocaleId = "en-us" })
Real.AnalyticsService = setmetatable({}, { __index = function() return function() end end }) -- в настоящую статистику не пишем
Real.PolicyService = wrap("PolicyService", { GetPolicyInfoForPlayerAsync = function() return { ArePaidRandomItemsRestricted = false } end })
-- фильтр отвечает только про живых игроков: здесь пропускает всё
Real.TextService = wrap("TextService", { FilterStringAsync = function(_, text) task.wait(0.2) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
Real.MarketplaceService = setmetatable({}, { __index = function(_, k)
	if k == "GetProductInfoAsync" or k == "GetSubscriptionProductInfoAsync" then return function(_, ...) local m = game:GetService("MarketplaceService") return m[k](m, ...) end end
	if tostring(k):find("Finished$") then return signal() end
	return function() return false end
end, __newindex = function() end })
-- хранилище настоящее, но под другими именами: игроков не трогаем
local ms = game:GetService("MemoryStoreService") -- пробные бойцы не должны попадать к живым игрокам
Real.MemoryStoreService = wrap("MemoryStoreService", { GetSortedMap = function(_, n) return ms:GetSortedMap("probe_" .. n) end })
local ds = game:GetService("DataStoreService")
Real.DataStoreService = wrap("DataStoreService", {
	GetDataStore = function(_, n) return ds:GetDataStore("probe_" .. n) end, GetOrderedDataStore = function(_, n) return ds:GetOrderedDataStore("probe_" .. n) end })
if not workspace.CurrentCamera then
	local c = Instance.new("Camera") c.Parent = workspace workspace.CurrentCamera = c
end
return Real
