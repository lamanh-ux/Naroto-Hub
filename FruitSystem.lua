local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FruitSystem = {}

-- ============================================================
-- CONFIG
-- ============================================================
local Config = {
	MenuTitle = "Võ lâm anh script admin",
	LogoImageId = "rbxassetid://100694617161270", -- thay 0 bằng ID ảnh logo đã upload
	MaxLevel = 2550,
	StartingBeli = 5000,
	RollCost = 2500,
	RollCooldown = 2,
	AutoSaveInterval = 60,
	DataStoreName = "FruitProfiles_v1",
	AdminUserIds = { 0 }, -- thay 0 bằng UserId của mày
	WelcomeNotice = "Chào mừng đến Võ lâm anh script admin! Bấm M để ẩn/hiện menu.",
	MaxNotices = 20,
	MaxNoticeLength = 200,
}

Config.Rarities = {
	{ Name = "Common",    Weight = 55, Color = Color3.fromRGB(190, 190, 190) },
	{ Name = "Uncommon",  Weight = 25, Color = Color3.fromRGB(90, 200, 90)   },
	{ Name = "Rare",      Weight = 12, Color = Color3.fromRGB(70, 130, 255)  },
	{ Name = "Legendary", Weight = 6,  Color = Color3.fromRGB(190, 80, 255)  },
	{ Name = "Mythical",  Weight = 2,  Color = Color3.fromRGB(255, 70, 70)   },
}

-- Ability types: "Projectile", "Dash", "Blast"
Config.Fruits = {
	Spark = {
		Rarity = "Common", Color = Color3.fromRGB(255, 240, 120),
		Abilities = {
			{ Name = "Spark Shot", Key = Enum.KeyCode.Z, Type = "Projectile", Cooldown = 2, Damage = 14, Speed = 110, Range = 100, BlastRadius = 5, UnlockLevel = 1 },
			{ Name = "Flash Step", Key = Enum.KeyCode.X, Type = "Dash",       Cooldown = 5, Power = 85,                                      UnlockLevel = 10 },
			{ Name = "Overload",   Key = Enum.KeyCode.C, Type = "Blast",      Cooldown = 9, Damage = 28, Radius = 16,                        UnlockLevel = 25 },
		},
	},
	Flame = {
		Rarity = "Uncommon", Color = Color3.fromRGB(255, 120, 30),
		Abilities = {
			{ Name = "Fire Bolt",     Key = Enum.KeyCode.Z, Type = "Projectile", Cooldown = 2.5, Damage = 22, Speed = 95, Range = 90, BlastRadius = 7, UnlockLevel = 1 },
			{ Name = "Blaze Dash",    Key = Enum.KeyCode.X, Type = "Dash",       Cooldown = 6,   Power = 95,                                         UnlockLevel = 10 },
			{ Name = "Inferno Burst", Key = Enum.KeyCode.C, Type = "Blast",      Cooldown = 10,  Damage = 45, Radius = 22,                           UnlockLevel = 25 },
		},
	},
	Ice = {
		Rarity = "Rare", Color = Color3.fromRGB(150, 220, 255),
		Abilities = {
			{ Name = "Ice Lance",     Key = Enum.KeyCode.Z, Type = "Projectile", Cooldown = 2.5, Damage = 26, Speed = 130, Range = 120, BlastRadius = 6, UnlockLevel = 1 },
			{ Name = "Glacier Slide", Key = Enum.KeyCode.X, Type = "Dash",       Cooldown = 7,   Power = 100,                                          UnlockLevel = 15 },
			{ Name = "Absolute Zero", Key = Enum.KeyCode.C, Type = "Blast",      Cooldown = 12,  Damage = 60, Radius = 26,                             UnlockLevel = 30 },
		},
	},
	Quake = {
		Rarity = "Legendary", Color = Color3.fromRGB(220, 200, 255),
		Abilities = {
			{ Name = "Tremor Orb",   Key = Enum.KeyCode.Z, Type = "Projectile", Cooldown = 3,  Damage = 40, Speed = 80, Range = 80, BlastRadius = 12, UnlockLevel = 1 },
			{ Name = "Fault Leap",   Key = Enum.KeyCode.X, Type = "Dash",       Cooldown = 6,  Power = 110,                                         UnlockLevel = 20 },
			{ Name = "World Shaker", Key = Enum.KeyCode.C, Type = "Blast",      Cooldown = 14, Damage = 90, Radius = 34,                            UnlockLevel = 40 },
		},
	},
	Dark = {
		Rarity = "Mythical", Color = Color3.fromRGB(60, 20, 90),
		Abilities = {
			{ Name = "Void Sphere", Key = Enum.KeyCode.Z, Type = "Projectile", Cooldown = 3,  Damage = 55, Speed = 100, Range = 110, BlastRadius = 14, UnlockLevel = 1 },
			{ Name = "Shadow Warp", Key = Enum.KeyCode.X, Type = "Dash",       Cooldown = 5,  Power = 130,                                          UnlockLevel = 20 },
			{ Name = "Black Hole",  Key = Enum.KeyCode.C, Type = "Blast",      Cooldown = 16, Damage = 130, Radius = 40,                            UnlockLevel = 40 },
		},
	},
}

function Config.XPForLevel(level)
	return math.floor(100 * level ^ 1.4)
end

function Config.GetRarity(name)
	for _, r in ipairs(Config.Rarities) do
		if r.Name == name then return r end
	end
end

function Config.PickFruit()
	local total = 0
	for _, r in ipairs(Config.Rarities) do total += r.Weight end

	local roll, picked = math.random() * total, Config.Rarities[1]
	for _, r in ipairs(Config.Rarities) do
		roll -= r.Weight
		if roll <= 0 then picked = r break end
	end

	local pool = {}
	for name, fruit in pairs(Config.Fruits) do
		if fruit.Rarity == picked.Name then table.insert(pool, name) end
	end
	if #pool == 0 then
		for name in pairs(Config.Fruits) do table.insert(pool, name) end
	end
	return pool[math.random(#pool)]
end

FruitSystem.Config = Config

-- ============================================================
-- SERVER
-- ============================================================
local function startServer()
	local Players = game:GetService("Players")
	local DataStoreService = game:GetService("DataStoreService")
	local TweenService = game:GetService("TweenService")
	local Debris = game:GetService("Debris")
	local TextService = game:GetService("TextService")
	local ServerStorage = game:GetService("ServerStorage")

	local Store = DataStoreService:GetDataStore(Config.DataStoreName)
	local KeyCfg = require(ServerStorage:WaitForChild("ServerKeys"))

	-- ---------- Remotes ----------
	local Remotes = Instance.new("Folder")
	Remotes.Name = "FruitRemotes"

	local function newRemote(class, name)
		local r = Instance.new(class)
		r.Name = name
		r.Parent = Remotes
		return r
	end

	local UseAbility = newRemote("RemoteEvent", "UseAbility")
	local RollFruit = newRemote("RemoteFunction", "RollFruit")
	local SyncEvent = newRemote("RemoteEvent", "Sync")
	local Notify = newRemote("RemoteEvent", "Notify")
	local PostNotice = newRemote("RemoteEvent", "PostNotice")
	local SubmitKey = newRemote("RemoteFunction", "SubmitKey")
	local Ready = newRemote("RemoteEvent", "Ready")

	Remotes.Parent = ReplicatedStorage

	local Profiles = {}
	local ClientReady = {}

	local DEFAULT_DATA = {
		Level = 1,
		XP = 0,
		Beli = Config.StartingBeli,
		Fruit = nil,
		KeyVersion = 0,
	}

	local function isUnlocked(profile)
		return profile ~= nil and profile.Data.KeyVersion == KeyCfg.Version
	end

	local function isAdmin(player)
		return table.find(Config.AdminUserIds, player.UserId) ~= nil
	end

	-- ---------- Data ----------
	local function reconcile(data)
		for k, v in pairs(DEFAULT_DATA) do
			if data[k] == nil then data[k] = v end
		end
		if data.Fruit and not Config.Fruits[data.Fruit] then data.Fruit = nil end
		return data
	end

	local function loadData(player)
		local key = "P_" .. player.UserId
		for attempt = 1, 3 do
			local ok, result = pcall(Store.GetAsync, Store, key)
			if ok then return reconcile(result or {}) end
			warn(("Load failed (%d/3) for %s: %s"):format(attempt, player.Name, tostring(result)))
			task.wait(2 ^ attempt)
		end
		return nil
	end

	local function saveData(player)
		local profile = Profiles[player]
		if not profile or profile.Saving then return end
		profile.Saving = true
		local key = "P_" .. player.UserId
		local snapshot = table.clone(profile.Data)
		local ok, err = pcall(Store.UpdateAsync, Store, key, function()
			return snapshot
		end)
		if not ok then warn("Save failed for " .. player.Name .. ": " .. tostring(err)) end
		profile.Saving = false
	end

	local function sync(player)
		local profile = Profiles[player]
		if not profile or not ClientReady[player] then return end
		local d = profile.Data
		SyncEvent:FireClient(player, {
			Level = d.Level,
			XP = d.XP,
			XPNeeded = Config.XPForLevel(d.Level),
			Beli = d.Beli,
			Fruit = d.Fruit,
			Unlocked = isUnlocked(profile),
		})
	end

	-- ---------- Progression ----------
	local function addXP(player, amount)
		local profile = Profiles[player]
		if not profile then return end
		local d = profile.Data
		if d.Level >= Config.MaxLevel then return end

		d.XP += amount
		while d.Level < Config.MaxLevel and d.XP >= Config.XPForLevel(d.Level) do
			d.XP -= Config.XPForLevel(d.Level)
			d.Level += 1
			d.Beli += 250
		end
		if d.Level >= Config.MaxLevel then d.XP = 0 end
		sync(player)
	end

	local function awardKill(player, humanoid)
		if Players:GetPlayerFromCharacter(humanoid.Parent) then return end -- không farm PvP
		local xp = humanoid:GetAttribute("XPReward") or math.floor(humanoid.MaxHealth * 0.25)
		local beli = humanoid:GetAttribute("BeliReward") or math.floor(xp * 0.5)
		local profile = Profiles[player]
		if profile then profile.Data.Beli += beli end
		addXP(player, xp)
	end

	local function scaledDamage(profile, base)
		return base * (1 + profile.Data.Level * 0.01)
	end

	-- ---------- Combat ----------
	local function damageHumanoid(player, humanoid, amount)
		if humanoid.Health <= 0 then return end
		humanoid:TakeDamage(amount)
		if humanoid.Health <= 0 then awardKill(player, humanoid) end
	end

	local function areaDamage(player, profile, center, radius, baseDamage)
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { player.Character }

		local seen = {}
		for _, part in ipairs(workspace:GetPartBoundsInRadius(center, radius, params)) do
			local model = part:FindFirstAncestorOfClass("Model")
			local hum = model and model:FindFirstChildOfClass("Humanoid")
			if hum and not seen[hum] then
				seen[hum] = true
				damageHumanoid(player, hum, scaledDamage(profile, baseDamage))
			end
		end
	end

	local function visualBurst(position, radius, color)
		local orb = Instance.new("Part")
		orb.Shape = Enum.PartType.Ball
		orb.Material = Enum.Material.Neon
		orb.Color = color
		orb.Anchored, orb.CanCollide, orb.CanQuery, orb.CanTouch = true, false, false, false
		orb.Transparency = 0.2
		orb.Size = Vector3.one
		orb.Position = position
		orb.Parent = workspace
		TweenService:Create(orb, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.one * radius * 2,
			Transparency = 1,
		}):Play()
		Debris:AddItem(orb, 0.5)
	end

	local Handlers = {}

	function Handlers.Projectile(player, profile, fruit, ability, hrp, dir)
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Ball
		part.Material = Enum.Material.Neon
		part.Color = fruit.Color
		part.Size = Vector3.one * math.max(2, ability.BlastRadius * 0.4)
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Position = hrp.Position + dir * 3 + Vector3.new(0, 1, 0)
		part.Parent = workspace

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { player.Character, part }

		local traveled = 0
		local conn
		conn = RunService.Heartbeat:Connect(function(dt)
			if not part.Parent then conn:Disconnect() return end
			local step = dir * ability.Speed * dt
			local result = workspace:Raycast(part.Position, step, params)
			if result then
				conn:Disconnect()
				part:Destroy()
				visualBurst(result.Position, ability.BlastRadius, fruit.Color)
				areaDamage(player, profile, result.Position, ability.BlastRadius, ability.Damage)
				return
			end
			part.Position += step
			traveled += step.Magnitude
			if traveled >= ability.Range then
				conn:Disconnect()
				part:Destroy()
			end
		end)
	end

	function Handlers.Dash(player, profile, fruit, ability, hrp, dir)
		local flat = Vector3.new(dir.X, 0, dir.Z)
		if flat.Magnitude < 0.01 then flat = hrp.CFrame.LookVector end
		hrp.AssemblyLinearVelocity = flat.Unit * ability.Power + Vector3.new(0, 12, 0)
		visualBurst(hrp.Position, 6, fruit.Color)
	end

	function Handlers.Blast(player, profile, fruit, ability, hrp)
		visualBurst(hrp.Position, ability.Radius, fruit.Color)
		areaDamage(player, profile, hrp.Position, ability.Radius, ability.Damage)
	end

	UseAbility.OnServerEvent:Connect(function(player, slot, aimDir)
		local profile = Profiles[player]
		if not profile or not profile.Data.Fruit then return end
		if not isUnlocked(profile) then return end
		if typeof(slot) ~= "number" or slot % 1 ~= 0 then return end

		local fruit = Config.Fruits[profile.Data.Fruit]
		local ability = fruit and fruit.Abilities[slot]
		if not ability then return end
		if profile.Data.Level < ability.UnlockLevel then return end

		local now = os.clock()
		if (profile.Cooldowns[slot] or 0) > now then return end

		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum or hum.Health <= 0 then return end

		if typeof(aimDir) ~= "Vector3" or aimDir.Magnitude ~= aimDir.Magnitude
			or aimDir.Magnitude < 0.01 or aimDir.Magnitude == math.huge then
			aimDir = hrp.CFrame.LookVector
		end

		profile.Cooldowns[slot] = now + ability.Cooldown
		Handlers[ability.Type](player, profile, fruit, ability, hrp, aimDir.Unit)
	end)

	RollFruit.OnServerInvoke = function(player)
		local profile = Profiles[player]
		if not profile then return false, "Đang tải dữ liệu..." end
		if not isUnlocked(profile) then return false, "Chưa mở khóa bằng key" end

		local now = os.clock()
		if now - profile.LastRoll < Config.RollCooldown then return false, "Từ từ thôi" end
		if profile.Data.Beli < Config.RollCost then return false, "Không đủ Beli" end

		profile.LastRoll = now
		profile.Data.Beli -= Config.RollCost
		profile.Data.Fruit = Config.PickFruit()
		table.clear(profile.Cooldowns)
		sync(player)
		return true, profile.Data.Fruit
	end

	-- ---------- Notices ----------
	local Notices = {
		{ Text = Config.WelcomeNotice, Author = "Hệ thống", Time = os.time() },
	}
	local lastPost = {}

	local function pushNotice(text, author)
		if typeof(text) ~= "string" or not utf8.len(text) then return end
		local cut = utf8.offset(text, Config.MaxNoticeLength + 1)
		if cut then text = string.sub(text, 1, cut - 1) end

		local notice = { Text = text, Author = author or "Hệ thống", Time = os.time() }
		table.insert(Notices, notice)
		if #Notices > Config.MaxNotices then table.remove(Notices, 1) end
		Notify:FireAllClients({ Kind = "New", Notice = notice })
	end
	FruitSystem.Announce = pushNotice -- require(FruitSystem).Announce("nội dung", "Tên")

	PostNotice.OnServerEvent:Connect(function(player, text)
		if not isAdmin(player) then return end
		if not isUnlocked(Profiles[player]) then return end
		if typeof(text) ~= "string" then return end
		text = text:match("^%s*(.-)%s*$")
		if text == "" then return end

		local now = os.clock()
		if now - (lastPost[player] or 0) < 3 then return end
		lastPost[player] = now

		local ok, filtered = pcall(function()
			return TextService:FilterStringAsync(text, player.UserId):GetNonChatStringForBroadcastAsync()
		end)
		if not ok or filtered == "" then return end

		pushNotice(filtered, player.DisplayName)
	end)

	-- ---------- Server Key ----------
	SubmitKey.OnServerInvoke = function(player, key)
		local profile = Profiles[player]
		if not profile then return false, "Đang tải dữ liệu..." end
		if isUnlocked(profile) then return true, "Đã mở khóa" end

		local now = os.clock()
		if profile.LockedUntil > now then
			return false, ("Bị khóa, thử lại sau %d giây"):format(math.ceil(profile.LockedUntil - now))
		end

		if typeof(key) ~= "string" or #key > 64 then return false, "Key không hợp lệ" end
		key = key:match("^%s*(.-)%s*$")

		if KeyCfg.Keys[key] then
			profile.Data.KeyVersion = KeyCfg.Version
			profile.Fails = 0
			sync(player)
			return true, "Mở khóa thành công"
		end

		profile.Fails += 1
		if profile.Fails >= KeyCfg.MaxAttempts then
			profile.Fails = 0
			profile.LockedUntil = now + KeyCfg.LockSeconds
			return false, "Sai quá nhiều lần, bị khóa tạm thời"
		end
		return false, ("Sai key (%d/%d)"):format(profile.Fails, KeyCfg.MaxAttempts)
	end

	-- ---------- Lifecycle ----------
	local function sendInit(player)
		local profile = Profiles[player]
		if not profile or not ClientReady[player] then return end
		sync(player)
		Notify:FireClient(player, { Kind = "Init", History = Notices, IsAdmin = isAdmin(player) })
	end

	Ready.OnServerEvent:Connect(function(player)
		ClientReady[player] = true
		sendInit(player)
	end)

	local function onPlayerAdded(player)
		local data = loadData(player)
		if not data then
			player:Kick("Không tải được dữ liệu. Vào lại sau một phút.")
			return
		end
		if player.Parent ~= Players then return end

		Profiles[player] = {
			Data = data,
			Cooldowns = {},
			LastRoll = 0,
			Saving = false,
			Fails = 0,
			LockedUntil = 0,
		}
		sendInit(player)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, p in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, p) end

	Players.PlayerRemoving:Connect(function(player)
		saveData(player)
		lastPost[player] = nil
		ClientReady[player] = nil
		Profiles[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(Config.AutoSaveInterval)
			for _, player in ipairs(Players:GetPlayers()) do
				task.spawn(saveData, player)
			end
		end
	end)

	game:BindToClose(function()
		for _, player in ipairs(Players:GetPlayers()) do
			task.spawn(saveData, player)
		end
		task.wait(3)
	end)
end

-- ============================================================
-- CLIENT
-- ============================================================
local function startClient()
	local Players = game:GetService("Players")
	local UserInputService = game:GetService("UserInputService")
	local TweenService = game:GetService("TweenService")
	local ContentProvider = game:GetService("ContentProvider")

	local player = Players.LocalPlayer
	local mouse = player:GetMouse()

	local Remotes = ReplicatedStorage:WaitForChild("FruitRemotes")
	local UseAbility = Remotes:WaitForChild("UseAbility")
	local RollFruit = Remotes:WaitForChild("RollFruit")
	local SyncEvent = Remotes:WaitForChild("Sync")
	local Notify = Remotes:WaitForChild("Notify")
	local PostNotice = Remotes:WaitForChild("PostNotice")
	local SubmitKey = Remotes:WaitForChild("SubmitKey")
	local Ready = Remotes:WaitForChild("Ready")

	local state = { Level = 1, XP = 0, XPNeeded = 100, Beli = 0, Fruit = nil, Unlocked = false }
	local cooldownEnd = {}
	local slotFrames = {}
	local firstSync = true
	local isAdmin = false
	local unread = 0

	local PURPLE = Color3.fromRGB(110, 70, 220)
	local DARK = Color3.fromRGB(20, 20, 28)
	local GOLD = Color3.fromRGB(255, 220, 80)
	local RED = Color3.fromRGB(255, 60, 60)

	-- ---------- Menu chính ----------
	local gui = Instance.new("ScreenGui")
	gui.Name = "FruitHUD"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.Name = "MainMenu"
	panel.Size = UDim2.fromOffset(290, 184)
	panel.Position = UDim2.new(0, 16, 1, -200)
	panel.BackgroundColor3 = DARK
	panel.BackgroundTransparency = 0.1
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Parent = gui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)

	local panelStroke = Instance.new("UIStroke")
	panelStroke.Color = Color3.fromRGB(150, 90, 255)
	panelStroke.Thickness = 1.5
	panelStroke.Parent = panel

	local titleBar = Instance.new("Frame")
	titleBar.Name = "TitleBar"
	titleBar.Size = UDim2.new(1, 0, 0, 32)
	titleBar.BackgroundColor3 = PURPLE
	titleBar.BorderSizePixel = 0
	titleBar.Parent = panel
	Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 10)

	local titleFix = Instance.new("Frame")
	titleFix.Size = UDim2.new(1, 0, 0, 10)
	titleFix.Position = UDim2.new(0, 0, 1, -10)
	titleFix.BackgroundColor3 = PURPLE
	titleFix.BorderSizePixel = 0
	titleFix.Parent = titleBar

	local titleLabel = Instance.new("TextLabel")
	titleLabel.BackgroundTransparency = 1
	titleLabel.Size = UDim2.new(1, -78, 1, 0)
	titleLabel.Position = UDim2.fromOffset(12, 0)
	titleLabel.Font = Enum.Font.SourceSansBold -- font này đủ dấu tiếng Việt
	titleLabel.TextSize = 17
	titleLabel.TextColor3 = Color3.new(1, 1, 1)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	titleLabel.Text = Config.MenuTitle
	titleLabel.Parent = titleBar

	local hintLabel = Instance.new("TextLabel")
	hintLabel.BackgroundTransparency = 1
	hintLabel.Size = UDim2.fromOffset(28, 32)
	hintLabel.Position = UDim2.new(1, -32, 0, 0)
	hintLabel.Font = Enum.Font.GothamBold
	hintLabel.TextSize = 13
	hintLabel.TextColor3 = Color3.fromRGB(230, 220, 255)
	hintLabel.Text = "[M]"
	hintLabel.Parent = titleBar

	-- ---------- Logo ----------
	local hasLogo = type(Config.LogoImageId) == "string"
		and Config.LogoImageId:match("^rbxassetid://%d+$") ~= nil
		and Config.LogoImageId ~= "rbxassetid://0"

	if hasLogo then
		titleLabel.Position = UDim2.fromOffset(40, 0)
		titleLabel.Size = UDim2.new(1, -110, 1, 0)

		local icon = Instance.new("ImageLabel")
		icon.Name = "LogoIcon"
		icon.Size = UDim2.fromOffset(26, 26)
		icon.Position = UDim2.fromOffset(8, 3)
		icon.BackgroundColor3 = Color3.new(0, 0, 0)
		icon.BorderSizePixel = 0
		icon.Image = Config.LogoImageId
		icon.ScaleType = Enum.ScaleType.Crop
		icon.ZIndex = 3
		icon.Parent = titleBar
		Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)

		local iconStroke = Instance.new("UIStroke")
		iconStroke.Color = RED
		iconStroke.Thickness = 1.5
		iconStroke.Parent = icon

		local banner = Instance.new("ImageLabel")
		banner.Name = "LogoBanner"
		banner.AnchorPoint = Vector2.new(0.5, 1)
		banner.Size = UDim2.fromOffset(120, 120)
		banner.Position = UDim2.new(0.5, 0, 0, -6)
		banner.BackgroundColor3 = Color3.new(0, 0, 0)
		banner.BorderSizePixel = 0
		banner.Image = Config.LogoImageId
		banner.ScaleType = Enum.ScaleType.Crop
		banner.Parent = panel
		Instance.new("UICorner", banner).CornerRadius = UDim.new(1, 0)

		local bannerStroke = Instance.new("UIStroke")
		bannerStroke.Color = RED
		bannerStroke.Thickness = 2.5
		bannerStroke.Parent = banner

		TweenService:Create(
			bannerStroke,
			TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Transparency = 0.7 }
		):Play()

		task.spawn(function()
			pcall(function() ContentProvider:PreloadAsync({ banner, icon }) end)
		end)
	end

	do -- kéo thả menu
		local dragging, dragStart, startPos
		titleBar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = panel.Position
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - dragStart
				panel.Position = UDim2.new(
					startPos.X.Scale, startPos.X.Offset + delta.X,
					startPos.Y.Scale, startPos.Y.Offset + delta.Y
				)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
	end

	local function makeLabel(y, size)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(12, y)
		l.Size = UDim2.new(1, -24, 0, size + 4)
		l.Font = Enum.Font.GothamBold
		l.TextSize = size
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Parent = panel
		return l
	end

	local levelLabel = makeLabel(40, 18)
	local beliLabel = makeLabel(64, 14)
	local fruitLabel = makeLabel(84, 14)

	local barBack = Instance.new("Frame")
	barBack.Position = UDim2.fromOffset(12, 108)
	barBack.Size = UDim2.new(1, -24, 0, 10)
	barBack.BackgroundColor3 = Color3.fromRGB(45, 45, 60)
	barBack.BorderSizePixel = 0
	barBack.Parent = panel
	Instance.new("UICorner", barBack).CornerRadius = UDim.new(1, 0)

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(0, 1)
	barFill.BackgroundColor3 = Color3.fromRGB(90, 200, 255)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBack
	Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

	local rollButton = Instance.new("TextButton")
	rollButton.Position = UDim2.fromOffset(12, 132)
	rollButton.Size = UDim2.new(1, -24, 0, 36)
	rollButton.BackgroundColor3 = PURPLE
	rollButton.Font = Enum.Font.GothamBold
	rollButton.TextSize = 15
	rollButton.TextColor3 = Color3.new(1, 1, 1)
	rollButton.Text = ("Roll Fruit (%d Beli)"):format(Config.RollCost)
	rollButton.Parent = panel
	Instance.new("UICorner", rollButton).CornerRadius = UDim.new(0, 8)

	-- ---------- Thanh chiêu thức + toast ----------
	local abilityBar = Instance.new("Frame")
	abilityBar.AnchorPoint = Vector2.new(0.5, 1)
	abilityBar.Position = UDim2.new(0.5, 0, 1, -16)
	abilityBar.Size = UDim2.fromOffset(300, 70)
	abilityBar.BackgroundTransparency = 1
	abilityBar.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 8)
	layout.Parent = abilityBar

	local toast = Instance.new("TextLabel")
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 90)
	toast.Size = UDim2.fromOffset(460, 40)
	toast.BackgroundTransparency = 1
	toast.Font = Enum.Font.SourceSansBold
	toast.TextSize = 24
	toast.TextTransparency = 1
	toast.TextStrokeTransparency = 1
	toast.Parent = gui

	local toastToken = 0
	local function showToast(text, color)
		toastToken += 1
		local mine = toastToken
		toast.Text = text
		toast.TextColor3 = color or Color3.new(1, 1, 1)
		toast.TextTransparency = 0
		toast.TextStrokeTransparency = 0.5
		task.delay(2.5, function()
			if mine == toastToken then
				toast.TextTransparency = 1
				toast.TextStrokeTransparency = 1
			end
		end)
	end

	-- ---------- Màn hình khóa (server key) ----------
	local lockFrame = Instance.new("Frame")
	lockFrame.Name = "LockScreen"
	lockFrame.Position = UDim2.fromOffset(0, 32)
	lockFrame.Size = UDim2.new(1, 0, 1, -32)
	lockFrame.BackgroundColor3 = DARK
	lockFrame.BorderSizePixel = 0
	lockFrame.ZIndex = 10
	lockFrame.Active = true
	lockFrame.Parent = panel
	Instance.new("UICorner", lockFrame).CornerRadius = UDim.new(0, 10)

	local lockTitle = Instance.new("TextLabel")
	lockTitle.BackgroundTransparency = 1
	lockTitle.Position = UDim2.fromOffset(12, 6)
	lockTitle.Size = UDim2.new(1, -24, 0, 22)
	lockTitle.Font = Enum.Font.SourceSansBold
	lockTitle.TextSize = 18
	lockTitle.TextColor3 = GOLD
	lockTitle.Text = "🔒 Nhập key để mở menu"
	lockTitle.ZIndex = 11
	lockTitle.Parent = lockFrame

	local keyBox = Instance.new("TextBox")
	keyBox.Position = UDim2.fromOffset(12, 40)
	keyBox.Size = UDim2.new(1, -24, 0, 34)
	keyBox.BackgroundColor3 = Color3.fromRGB(35, 35, 48)
	keyBox.BorderSizePixel = 0
	keyBox.Font = Enum.Font.GothamBold
	keyBox.TextSize = 15
	keyBox.TextColor3 = Color3.new(1, 1, 1)
	keyBox.PlaceholderText = "Dán key vào đây"
	keyBox.PlaceholderColor3 = Color3.fromRGB(140, 140, 160)
	keyBox.ClearTextOnFocus = false
	keyBox.Text = ""
	keyBox.ZIndex = 11
	keyBox.Parent = lockFrame
	Instance.new("UICorner", keyBox).CornerRadius = UDim.new(0, 6)

	local keyBtn = Instance.new("TextButton")
	keyBtn.Position = UDim2.fromOffset(12, 84)
	keyBtn.Size = UDim2.new(1, -24, 0, 32)
	keyBtn.BackgroundColor3 = PURPLE
	keyBtn.BorderSizePixel = 0
	keyBtn.Font = Enum.Font.GothamBold
	keyBtn.TextSize = 14
	keyBtn.TextColor3 = Color3.new(1, 1, 1)
	keyBtn.Text = "Mở khóa"
	keyBtn.ZIndex = 11
	keyBtn.Parent = lockFrame
	Instance.new("UICorner", keyBtn).CornerRadius = UDim.new(0, 6)

	local keyMsg = Instance.new("TextLabel")
	keyMsg.BackgroundTransparency = 1
	keyMsg.Position = UDim2.fromOffset(12, 120)
	keyMsg.Size = UDim2.new(1, -24, 0, 20)
	keyMsg.Font = Enum.Font.SourceSans
	keyMsg.TextSize = 15
	keyMsg.TextColor3 = Color3.fromRGB(255, 120, 120)
	keyMsg.Text = ""
	keyMsg.ZIndex = 11
	keyMsg.Parent = lockFrame

	local checking = false
	local function tryKey()
		if checking or not keyBox.Text:match("%S") then return end
		checking = true
		local ok, success, msg = pcall(function()
			return SubmitKey:InvokeServer(keyBox.Text)
		end)
		if ok then
			keyMsg.TextColor3 = success and Color3.fromRGB(120, 255, 140) or Color3.fromRGB(255, 120, 120)
			keyMsg.Text = tostring(msg)
			if success then keyBox.Text = "" end
		else
			keyMsg.TextColor3 = Color3.fromRGB(255, 120, 120)
			keyMsg.Text = "Lỗi kết nối server"
		end
		task.wait(0.5)
		checking = false
	end
	keyBtn.Activated:Connect(tryKey)
	keyBox.FocusLost:Connect(function(enter) if enter then tryKey() end end)

	-- ---------- Bảng thông báo ----------
	local bell = Instance.new("TextButton")
	bell.Name = "Bell"
	bell.Size = UDim2.fromOffset(30, 26)
	bell.Position = UDim2.new(1, -66, 0, 3)
	bell.BackgroundColor3 = Color3.fromRGB(90, 55, 190)
	bell.BorderSizePixel = 0
	bell.Text = "🔔"
	bell.TextSize = 16
	bell.TextColor3 = Color3.new(1, 1, 1)
	bell.Parent = titleBar
	Instance.new("UICorner", bell).CornerRadius = UDim.new(0, 6)

	local badge = Instance.new("TextLabel")
	badge.Size = UDim2.fromOffset(16, 16)
	badge.Position = UDim2.new(1, -9, 0, -5)
	badge.BackgroundColor3 = Color3.fromRGB(235, 60, 60)
	badge.BorderSizePixel = 0
	badge.Font = Enum.Font.GothamBold
	badge.TextSize = 10
	badge.TextColor3 = Color3.new(1, 1, 1)
	badge.Visible = false
	badge.ZIndex = 5
	badge.Parent = bell
	Instance.new("UICorner", badge).CornerRadius = UDim.new(1, 0)

	local noticePanel = Instance.new("Frame")
	noticePanel.Name = "NoticePanel"
	noticePanel.Size = UDim2.fromOffset(300, 260)
	noticePanel.Position = UDim2.new(1, 8, 0, 0)
	noticePanel.BackgroundColor3 = DARK
	noticePanel.BackgroundTransparency = 0.1
	noticePanel.BorderSizePixel = 0
	noticePanel.Visible = false
	noticePanel.Parent = panel
	Instance.new("UICorner", noticePanel).CornerRadius = UDim.new(0, 10)

	local noticeStroke = Instance.new("UIStroke")
	noticeStroke.Color = Color3.fromRGB(150, 90, 255)
	noticeStroke.Thickness = 1.5
	noticeStroke.Parent = noticePanel

	local noticeHeader = Instance.new("TextLabel")
	noticeHeader.BackgroundTransparency = 1
	noticeHeader.Position = UDim2.fromOffset(12, 6)
	noticeHeader.Size = UDim2.new(1, -24, 0, 24)
	noticeHeader.Font = Enum.Font.SourceSansBold
	noticeHeader.TextSize = 19
	noticeHeader.TextColor3 = GOLD
	noticeHeader.TextXAlignment = Enum.TextXAlignment.Left
	noticeHeader.Text = "Bảng thông báo"
	noticeHeader.Parent = noticePanel

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(8, 34)
	list.Size = UDim2.new(1, -16, 1, -44)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 4
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = noticePanel

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 6)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = list

	local composer = Instance.new("Frame")
	composer.Size = UDim2.new(1, -16, 0, 30)
	composer.Position = UDim2.new(0, 8, 1, -38)
	composer.BackgroundTransparency = 1
	composer.Visible = false
	composer.Parent = noticePanel

	local noticeInput = Instance.new("TextBox")
	noticeInput.Size = UDim2.new(1, -64, 1, 0)
	noticeInput.BackgroundColor3 = Color3.fromRGB(35, 35, 48)
	noticeInput.BorderSizePixel = 0
	noticeInput.Font = Enum.Font.SourceSans
	noticeInput.TextSize = 16
	noticeInput.TextColor3 = Color3.new(1, 1, 1)
	noticeInput.PlaceholderText = "Nhập thông báo..."
	noticeInput.PlaceholderColor3 = Color3.fromRGB(140, 140, 160)
	noticeInput.ClearTextOnFocus = false
	noticeInput.Text = ""
	noticeInput.TextXAlignment = Enum.TextXAlignment.Left
	noticeInput.Parent = composer
	Instance.new("UICorner", noticeInput).CornerRadius = UDim.new(0, 6)

	local sendBtn = Instance.new("TextButton")
	sendBtn.Size = UDim2.fromOffset(58, 30)
	sendBtn.Position = UDim2.new(1, -58, 0, 0)
	sendBtn.BackgroundColor3 = PURPLE
	sendBtn.BorderSizePixel = 0
	sendBtn.Font = Enum.Font.GothamBold
	sendBtn.TextSize = 13
	sendBtn.TextColor3 = Color3.new(1, 1, 1)
	sendBtn.Text = "Gửi"
	sendBtn.Parent = composer
	Instance.new("UICorner", sendBtn).CornerRadius = UDim.new(0, 6)

	local function layoutNotices()
		list.Size = UDim2.new(1, -16, 1, isAdmin and -78 or -44)
		composer.Visible = isAdmin
	end

	local function setUnread(n)
		unread = n
		badge.Visible = n > 0
		badge.Text = n > 9 and "9+" or tostring(n)
	end

	local noticeOrder = 0
	local function addNotice(notice, silent)
		noticeOrder += 1

		local entry = Instance.new("TextLabel")
		entry.LayoutOrder = -noticeOrder
		entry.Size = UDim2.new(1, -6, 0, 0)
		entry.AutomaticSize = Enum.AutomaticSize.Y
		entry.BackgroundColor3 = Color3.fromRGB(32, 32, 44)
		entry.BorderSizePixel = 0
		entry.Font = Enum.Font.SourceSans
		entry.TextSize = 16
		entry.TextColor3 = Color3.new(1, 1, 1)
		entry.TextWrapped = true
		entry.RichText = false
		entry.TextXAlignment = Enum.TextXAlignment.Left
		entry.TextYAlignment = Enum.TextYAlignment.Top
		entry.Text = ("[%s] %s: %s"):format(os.date("%H:%M", notice.Time), notice.Author, notice.Text)
		entry.Parent = list
		Instance.new("UICorner", entry).CornerRadius = UDim.new(0, 6)

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
		pad.Parent = entry

		local entries = {}
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("TextLabel") then table.insert(entries, c) end
		end
		if #entries > Config.MaxNotices then
			table.sort(entries, function(a, b) return a.LayoutOrder > b.LayoutOrder end)
			entries[1]:Destroy()
		end

		if not silent then
			showToast("📢 " .. notice.Text, GOLD)
			if not noticePanel.Visible then setUnread(unread + 1) end
		end
	end

	bell.Activated:Connect(function()
		if not state.Unlocked then
			showToast("Nhập key trước đã", Color3.fromRGB(255, 120, 120))
			return
		end
		noticePanel.Visible = not noticePanel.Visible
		if noticePanel.Visible then setUnread(0) end
	end)

	local function submitNotice()
		local text = noticeInput.Text
		if text:match("%S") then
			PostNotice:FireServer(text)
			noticeInput.Text = ""
		end
	end
	sendBtn.Activated:Connect(submitNotice)
	noticeInput.FocusLost:Connect(function(enter) if enter then submitNotice() end end)

	Notify.OnClientEvent:Connect(function(data)
		if data.Kind == "Init" then
			isAdmin = data.IsAdmin == true
			layoutNotices()
			for _, n in ipairs(data.History) do addNotice(n, true) end
			if #data.History > 0 then
				showToast("📢 " .. data.History[#data.History].Text, GOLD)
				setUnread(#data.History)
			end
		elseif data.Kind == "New" then
			addNotice(data.Notice, false)
		end
	end)

	layoutNotices()

	-- ---------- Thanh chiêu thức ----------
	local function rebuildAbilityBar()
		for _, f in ipairs(slotFrames) do f.Root:Destroy() end
		table.clear(slotFrames)
		table.clear(cooldownEnd)

		local fruit = state.Fruit and Config.Fruits[state.Fruit]
		if not fruit then return end

		for i, ability in ipairs(fruit.Abilities) do
			local root = Instance.new("Frame")
			root.Size = UDim2.fromOffset(90, 64)
			root.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
			root.BorderSizePixel = 0
			root.LayoutOrder = i
			root.Parent = abilityBar
			Instance.new("UICorner", root).CornerRadius = UDim.new(0, 8)

			local stroke = Instance.new("UIStroke")
			stroke.Color = fruit.Color
			stroke.Thickness = 2
			stroke.Parent = root

			local name = Instance.new("TextLabel")
			name.BackgroundTransparency = 1
			name.Size = UDim2.new(1, 0, 0.5, 0)
			name.Font = Enum.Font.GothamBold
			name.TextSize = 12
			name.TextColor3 = Color3.new(1, 1, 1)
			name.Text = ability.Name
			name.TextWrapped = true
			name.Parent = root

			local key = Instance.new("TextLabel")
			key.BackgroundTransparency = 1
			key.Position = UDim2.fromScale(0, 0.5)
			key.Size = UDim2.new(1, 0, 0.5, 0)
			key.Font = Enum.Font.GothamBlack
			key.TextSize = 18
			key.TextColor3 = fruit.Color
			key.Text = ability.Key.Name
			key.Parent = root

			local cover = Instance.new("Frame")
			cover.AnchorPoint = Vector2.new(0, 1)
			cover.Position = UDim2.fromScale(0, 1)
			cover.Size = UDim2.fromScale(1, 0)
			cover.BackgroundColor3 = Color3.new(0, 0, 0)
			cover.BackgroundTransparency = 0.45
			cover.BorderSizePixel = 0
			cover.Parent = root
			Instance.new("UICorner", cover).CornerRadius = UDim.new(0, 8)

			slotFrames[i] = { Root = root, Cover = cover, Name = name, Ability = ability }
		end
	end

	local function refreshHUD(previousFruit)
		lockFrame.Visible = not state.Unlocked
		levelLabel.Text = ("Level %d"):format(state.Level)
		beliLabel.Text = ("Beli: %s"):format(tostring(state.Beli))
		fruitLabel.Text = ("Fruit: %s"):format(state.Fruit or "None")
		barFill.Size = UDim2.fromScale(math.clamp(state.XP / math.max(state.XPNeeded, 1), 0, 1), 1)

		local fruit = state.Fruit and Config.Fruits[state.Fruit]
		if fruit then
			fruitLabel.TextColor3 = Config.GetRarity(fruit.Rarity).Color
		end
		if state.Fruit ~= previousFruit then rebuildAbilityBar() end
	end

	-- ---------- Events ----------
	SyncEvent.OnClientEvent:Connect(function(data)
		local previousFruit, previousLevel = state.Fruit, state.Level
		state = data
		refreshHUD(previousFruit)

		if firstSync then
			firstSync = false
		elseif data.Level > previousLevel then
			showToast("LEVEL UP! " .. data.Level, GOLD)
		end
	end)

	local rolling = false
	rollButton.Activated:Connect(function()
		if rolling then return end
		rolling = true
		local called, ok, result = pcall(function() return RollFruit:InvokeServer() end)
		if called and ok then
			local fruit = Config.Fruits[result]
			if fruit then
				showToast(result .. " (" .. fruit.Rarity .. ")", Config.GetRarity(fruit.Rarity).Color)
			end
		else
			showToast(called and tostring(result) or "Lỗi kết nối server", Color3.fromRGB(255, 90, 90))
		end
		task.wait(0.6)
		rolling = false
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then return end

		if input.KeyCode == Enum.KeyCode.M then
			panel.Visible = not panel.Visible
			return
		end

		if not state.Unlocked then return end
		local fruit = state.Fruit and Config.Fruits[state.Fruit]
		if not fruit then return end

		for i, ability in ipairs(fruit.Abilities) do
			if ability.Key == input.KeyCode then
				if state.Level < ability.UnlockLevel then
					showToast(("%s mở khóa ở Lv %d"):format(ability.Name, ability.UnlockLevel), Color3.fromRGB(255, 160, 80))
					return
				end
				if (cooldownEnd[i] or 0) > os.clock() then return end

				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				if not hrp then return end

				local aim = mouse.Hit.Position - hrp.Position
				cooldownEnd[i] = os.clock() + ability.Cooldown
				UseAbility:FireServer(i, aim.Magnitude > 0.01 and aim.Unit or hrp.CFrame.LookVector)
				return
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for i, slot in ipairs(slotFrames) do
			local ability = slot.Ability
			if state.Level < ability.UnlockLevel then
				slot.Cover.Size = UDim2.fromScale(1, 1)
				slot.Name.Text = ("Lv %d"):format(ability.UnlockLevel)
			else
				slot.Name.Text = ability.Name
				local remaining = (cooldownEnd[i] or 0) - now
				slot.Cover.Size = UDim2.fromScale(1, remaining > 0 and math.clamp(remaining / ability.Cooldown, 0, 1) or 0)
			end
		end
	end)

	refreshHUD(nil)
	task.defer(function()
		Ready:FireServer() -- báo server là client đã sẵn sàng nhận dữ liệu
	end)
end

-- ============================================================
-- ENTRY POINT
-- ============================================================
function FruitSystem.Start()
	if RunService:IsServer() then
		startServer()
	else
		startClient()
	end
end

return FruitSystem
