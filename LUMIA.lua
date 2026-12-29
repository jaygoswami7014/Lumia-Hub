--[[
	LUMIA Hub — Steal An Egg
	version 0.3.0
	public line:
	loadstring(game:HttpGet("https://raw.githubusercontent.com/jaygoswami7014/Lumia-Hub/main/LUMIA.lua"))()

	UI: floating draggable LH orb (click = open/close), black theme + crimson accent,
	2 icon categories with hover tooltips:
	  1) Steal An Egg — Anti Guard, Remove Animation
	  2) Player       — Anti Trap, Anti Hit, Invisible
]]

local CONFIG = {
	VERSION = "0.3.0",
	-- upload the LH png as a decal then put the id number here (nil = drawn mark)
	LOGO_ASSET_ID = nil,
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")

local lp = Players.LocalPlayer
local UIS = UserInputService

local env = (typeof(getgenv) == "function" and getgenv()) or _G
if type(env.LUMIA) ~= "table" then env.LUMIA = {} end

-- cleanup a previous run of this hub in the same session
if type(env.LUMIA.cleanup) == "function" then
	pcall(env.LUMIA.cleanup)
end
env.LUMIA = env.LUMIA or {}
env.LUMIA.carryRequest = nil
env.LUMIA.currentCarry = nil
env.LUMIA.recentHitUntil = 0
env.LUMIA.EggState = nil

local VERSION = CONFIG.VERSION
local alive = true
local conns = {}

local function track(c)
	conns[#conns + 1] = c
	return c
end

-- module state (the namecall hook reads this through env.__LUMIA_CFG)
local S = {
	AntiGuard = false,
	RemoveAnim = false,
	AntiTrap = false,
	AntiHit = false,
	Invisible = false,
}
env.__LUMIA_CFG = S

-- ============ tiny UI helpers ============

local COL = {
	bg = Color3.fromRGB(10, 10, 13),
	panel = Color3.fromRGB(18, 18, 23),
	card = Color3.fromRGB(21, 21, 27),
	border = Color3.fromRGB(40, 40, 50),
	text = Color3.fromRGB(245, 245, 248),
	muted = Color3.fromRGB(138, 138, 152),
	accent = Color3.fromRGB(225, 29, 72),
	accentBright = Color3.fromRGB(255, 92, 122),
	accentSoft = Color3.fromRGB(40, 16, 25),
	accentHover = Color3.fromRGB(58, 20, 34),
	track = Color3.fromRGB(52, 52, 64),
	white = Color3.fromRGB(255, 255, 255),
}

local function new(class, props, parent)
	local o = Instance.new(class)
	if props then
		for k, v in pairs(props) do
			o[k] = v
		end
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function corner(obj, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = obj
	return c
end

local function stroke(obj, color, thick, trans)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thick or 1
	s.Transparency = trans or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = obj
	return s
end

local function addShadow(obj, blur, spread, trans)
	pcall(function()
		local sh = Instance.new("UIShadow")
		sh.BlurRadius = blur or 18
		sh.Spread = spread or 0
		sh.Color = Color3.fromRGB(0, 0, 0)
		sh.Transparency = trans or 0.7
		sh.Parent = obj
	end)
end

local function gradient(obj, c1, c2, rot)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(c1, c2)
	g.Rotation = rot or 0
	g.Parent = obj
	return g
end

-- LUMIA mark: dark rounded tile, crimson border, corner brackets, slanted gradient LH
local MARK_PINK = Color3.fromRGB(255, 92, 122)
local MARK_CRIMSON = Color3.fromRGB(198, 14, 55)

local function markBar(parent, S2, cx, cy, len, thick, rot, color, z)
	local b = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(cx * S2, cy * S2),
		Size = UDim2.fromOffset(len * S2, thick * S2),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Rotation = rot or 0,
		ZIndex = z or 2,
	}, parent)
	corner(b, math.max(1, math.floor(thick * S2 / 2)))
	return b
end

local function drawLogo(parent, S2)
	local box = new("Frame", { Name = "Logo", Size = UDim2.fromOffset(S2, S2), BackgroundColor3 = Color3.fromRGB(20, 9, 14), BorderSizePixel = 0, ZIndex = 1 }, parent)
	corner(box, math.floor(S2 * 0.22))
	stroke(box, MARK_CRIMSON, math.max(1, S2 * 0.015), 0.15)
	gradient(box, Color3.fromRGB(42, 14, 24), Color3.fromRGB(12, 6, 9), 100)
	markBar(box, S2, 0.335, 0.132, 0.25, 0.03, 0, MARK_PINK, 2)
	markBar(box, S2, 0.158, 0.241, 0.245, 0.03, -65, MARK_PINK, 2)
	markBar(box, S2, 0.662, 0.867, 0.24, 0.03, 0, MARK_PINK, 2)
	markBar(box, S2, 0.836, 0.756, 0.25, 0.03, -64, MARK_PINK, 2)
	local function addPad(label)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, S2 * 0.13)
		pad.PaddingRight = UDim.new(0, S2 * 0.13)
		pad.PaddingTop = UDim.new(0, S2 * 0.2)
		pad.PaddingBottom = UDim.new(0, S2 * 0.2)
		pad.Parent = label
	end
	local sh = new("TextLabel", { Size = UDim2.new(1, 0, 1, 0), Position = UDim2.fromOffset(S2 * 0.028, S2 * 0.034), BackgroundTransparency = 1, Text = "LH", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.fromRGB(78, 13, 34), Rotation = -10, ZIndex = 2 }, box)
	addPad(sh)
	local txt = new("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "LH", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.fromRGB(255, 255, 255), Rotation = -10, ZIndex = 3 }, box)
	addPad(txt)
	gradient(txt, MARK_PINK, MARK_CRIMSON, 55)
	return box
end

-- ============ core helpers ============

local CollectionService = game:GetService("CollectionService")

local function getChar()
	local c = lp.Character
	if c then
		local h = c:FindFirstChildOfClass("Humanoid")
		local r = c:FindFirstChild("HumanoidRootPart")
		if h and r then
			return c, h, r
		end
	end
	return nil
end

local function findRemote(name)
	local packages = ReplicatedStorage:FindFirstChild("Packages")
	local networking = packages and packages:FindFirstChild("Networking")
	if not networking then
		return nil
	end
	local ok, found = pcall(function()
		return networking:FindFirstChild(name, true)
	end)
	if ok then
		return found
	end
	return nil
end

-- ============ ragdoll / limp defense ============

local function isRagdollObject(d)
	if d:GetAttribute("RagdollConstraint") ~= nil then
		return true
	end
	if d:GetAttribute("RagdollAttachment") ~= nil then
		return true
	end
	local head = string.sub(d.Name, 1, 17)
	return head == "RagdollConstraint" or head == "RagdollAttachment"
end

local function antiRagdoll(char, hum, root)
	local touched = false
	local st = hum:GetState()
	if st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown then
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end)
		touched = true
	end
	if hum.PlatformStand then
		hum.PlatformStand = false
		touched = true
	end
	if hum.Sit then
		hum.Sit = false
		touched = true
	end
	for _, d in ipairs(char:GetDescendants()) do
		local cls = d.ClassName
		if cls == "BallSocketConstraint" or cls == "HingeConstraint" or cls == "Attachment" then
			if isRagdollObject(d) then
				pcall(function()
					d:Destroy()
				end)
				touched = true
			end
		elseif cls == "Motor6D" or cls == "Weld" or cls == "WeldConstraint" then
			if d.Enabled == false then
				d.Enabled = true
			end
		end
	end
	if touched then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CanCollide = true
		pcall(function()
			hum.BreakJointsOnDeath = false
			hum.RequiresNeck = false
		end)
	end
	return touched
end

-- ============ anti trap ============

local function neutralizeTrapInstance(d)
	if not d or not d.Parent then
		return
	end
	if d:GetAttribute("Owner") == lp.Name then
		return
	end
	if d:IsA("BasePart") then
		if d.CanTouch then
			d.CanTouch = false
		end
		if d.CanQuery then
			d.CanQuery = false
		end
	end
	for _, c in ipairs(d:GetChildren()) do
		if c:IsA("BasePart") then
			if c.CanTouch then
				c.CanTouch = false
			end
			if c.CanQuery then
				c.CanQuery = false
			end
			if c.Name == "Hitbox" then
				pcall(function()
					c.CFrame = CFrame.new(0, -999, 0)
				end)
			end
		end
	end
	local tt = d:FindFirstChildWhichIsA("TouchTransmitter", true)
	if tt then
		pcall(function()
			tt:Destroy()
		end)
	end
end

local function neutralizeTraps()
	local debris = Workspace:FindFirstChild("__DEBRIS")
	if debris then
		for _, c in ipairs(debris:GetChildren()) do
			if c.Name == "PlayerTrap" then
				neutralizeTrapInstance(c)
			end
		end
	end
	local okT, tagged = pcall(function()
		return CollectionService:GetTagged("PlacedTrap")
	end)
	if okT and type(tagged) == "table" then
		for _, c in ipairs(tagged) do
			neutralizeTrapInstance(c)
		end
	end
	local char = lp.Character
	if char and char:GetAttribute("IsTrapped") == true then
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart")
		if hum and root then
			if root.Anchored then
				root.Anchored = false
			end
			if hum.JumpHeight <= 0 then
				hum.JumpHeight = 7.2
			end
			if not hum.AutoRotate then
				hum.AutoRotate = true
			end
			if hum.PlatformStand then
				hum.PlatformStand = false
			end
		end
	end
end

-- ============ guard neutralization ============

local guardOrig = {}

local function forEachGuard(fn)
	local world = Workspace:FindFirstChild("World")
	local areas = world and world:FindFirstChild("Areas")
	local guardAreas = areas and areas:FindFirstChild("GuardAreas")
	if not guardAreas then
		return
	end
	for _, area in ipairs(guardAreas:GetChildren()) do
		for _, guard in ipairs(area:GetChildren()) do
			if guard:IsA("Model") and (guard.Name == "Guard" or guard.Name == "ForestGuardStaging") then
				fn(guard)
			end
		end
	end
end

local function neutralizeGuards()
	forEachGuard(function(guard)
		for _, d in ipairs(guard:GetDescendants()) do
			if d:IsA("BasePart") then
				if guardOrig[d] == nil then
					guardOrig[d] = { touch = d.CanTouch, coll = d.CanCollide, query = d.CanQuery, anchor = d.Anchored }
				end
				if d.CanTouch then
					d.CanTouch = false
				end
				if d.CanQuery then
					d.CanQuery = false
				end
				if d.Name == "HumanoidRootPart" and not d.Anchored then
					d.Anchored = true
				end
			end
		end
	end)
end

local function restoreGuards()
	for part, o in pairs(guardOrig) do
		if part.Parent then
			pcall(function()
				part.CanTouch = o.touch
				part.CanCollide = o.coll
				part.CanQuery = o.query
				part.Anchored = o.anchor
			end)
		end
	end
	table.clear(guardOrig)
end

-- ============ limp remote suppression ============

local limpConns = {}
local limpSeen = {}
local limpSuppressed = false

local function scanLimpConns()
	local remote = findRemote("RE/Limpness/WriteLimpness")
	if not remote then
		return false
	end
	if type(getconnections) ~= "function" then
		return false
	end
	local ok, list = pcall(getconnections, remote.OnClientEvent)
	if not ok or type(list) ~= "table" then
		return false
	end
	for _, c in ipairs(list) do
		if not limpSeen[c] then
			limpSeen[c] = true
			pcall(function()
				c:Disconnect()
			end)
			limpConns[#limpConns + 1] = c
		end
	end
	return true
end

local function updateLimp()
	local want = S.AntiGuard or S.AntiHit or S.Invisible
	if want then
		limpSuppressed = scanLimpConns() or limpSuppressed
	elseif limpSuppressed then
		limpSuppressed = false
		for _, c in ipairs(limpConns) do
			pcall(function()
				c:Reconnect()
			end)
		end
		table.clear(limpConns)
		table.clear(limpSeen)
	end
end

-- ============ egg prompt hold removal ============

local promptOrig = {}

local function defaultHold()
	if Workspace:GetAttribute("FastEggPickupTime") then
		return 0.25
	end
	return 1.2
end

local function forcePrompt(prompt)
	if not prompt or prompt.Name ~= "CarryAreaEgg" then
		return
	end
	if prompt.HoldDuration ~= 0 then
		if promptOrig[prompt] == nil then
			promptOrig[prompt] = prompt.HoldDuration
		end
		prompt.HoldDuration = 0
	end
end

local function scanPromptsIn(root)
	if not root then
		return
	end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("ProximityPrompt") and d.Name == "CarryAreaEgg" then
			forcePrompt(d)
		end
	end
end

local function scanPrompts()
	scanPromptsIn(Workspace:FindFirstChild("AreaEggSlotsClient"))
end

local function scanPromptsAll()
	scanPromptsIn(Workspace:FindFirstChild("AreaEggSlotsClient"))
	scanPromptsIn(Workspace:FindFirstChild("World"))
end

local function restorePrompts()
	local def = defaultHold()
	for prompt, orig in pairs(promptOrig) do
		if prompt.Parent then
			pcall(function()
				prompt.HoldDuration = orig or def
			end)
		end
	end
	table.clear(promptOrig)
end

-- ============ invisible (local render hide) ============

local hiddenParts = {}
local hiddenMisc = {}
local hiddenHumanoid = nil
local hiddenDisplayType = nil

local function hidePart(part)
	local rec = hiddenParts[part]
	if rec == nil then
		rec = { t = part.Transparency, l = part.LocalTransparencyModifier }
		hiddenParts[part] = rec
	end
	if part.Transparency ~= 1 then
		part.Transparency = 1
	end
	if part.LocalTransparencyModifier ~= 1 then
		part.LocalTransparencyModifier = 1
	end
end

local function hideFx(d)
	if hiddenMisc[d] == nil then
		hiddenMisc[d] = d.Enabled
	end
	if d.Enabled then
		pcall(function()
			d.Enabled = false
		end)
	end
end

local function hideInModel(model)
	if not model then
		return
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			hidePart(d)
		elseif d:IsA("Trail") or d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("BillboardGui") then
			hideFx(d)
		end
	end
end

local function invisTick()
	local char = lp.Character
	if char then
		hideInModel(char)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and hiddenHumanoid ~= hum then
			if hiddenHumanoid == nil then
				hiddenDisplayType = hum.DisplayDistanceType
			end
			hiddenHumanoid = hum
			pcall(function()
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end)
		end
	end
	local uid = env.LUMIA.currentCarry
	if not uid then
		local cr = env.LUMIA.carryRequest
		if cr and type(cr.Uid) == "string" then
			uid = cr.Uid
		end
	end
	if type(uid) == "string" and uid ~= "" then
		local ok, model = pcall(function()
			return Workspace:FindFirstChild(uid, true)
		end)
		if ok and model then
			hideInModel(model)
		end
	end
end

local function restoreInvis()
	for part, rec in pairs(hiddenParts) do
		if part.Parent then
			pcall(function()
				part.Transparency = rec.t
				part.LocalTransparencyModifier = rec.l
			end)
		end
	end
	table.clear(hiddenParts)
	for inst, en in pairs(hiddenMisc) do
		if inst.Parent then
			pcall(function()
				inst.Enabled = en
			end)
		end
	end
	table.clear(hiddenMisc)
	if hiddenHumanoid ~= nil then
		if hiddenHumanoid.Parent and hiddenDisplayType ~= nil then
			pcall(function()
				hiddenHumanoid.DisplayDistanceType = hiddenDisplayType
			end)
		end
		hiddenHumanoid = nil
		hiddenDisplayType = nil
	end
end

-- ============ remote hook (outgoing strike / limp block) ============

local origNamecall = nil
local hookStatus = "unavailable"

local function namecallHook(self, ...)
	local method = getnamecallmethod()
	local cfg = env.__LUMIA_CFG
	if cfg and method == "FireServer" then
		local n = self.Name
		if type(n) == "string" then
			local ln = string.lower(n)
			if (cfg.AntiGuard or cfg.Invisible) and (string.find(ln, "guardpatrol", 1, true) or string.find(ln, "foreststrike", 1, true) or string.find(ln, "foresthandoff", 1, true) or (string.find(ln, "guard", 1, true) and (string.find(ln, "strike", 1, true) or string.find(ln, "attack", 1, true) or string.find(ln, "hit", 1, true)))) then
				return nil
			end
			if (cfg.AntiHit or cfg.AntiGuard or cfg.Invisible) and (string.find(ln, "writelimpness", 1, true) or string.find(ln, "speedtoll", 1, true)) then
				return nil
			end
			if cfg.AntiHit and (string.find(ln, "takedamage", 1, true) or string.find(ln, "monsterhit", 1, true) or string.find(ln, "monsterattack", 1, true)) then
				return nil
			end
		end
	elseif cfg and method == "ChangeState" then
		if cfg.AntiHit or cfg.AntiGuard or cfg.Invisible or cfg.AntiTrap then
			local ch = lp.Character
			if ch ~= nil and self.Parent == ch then
				local state = select(1, ...)
				if state == Enum.HumanoidStateType.Physics or state == Enum.HumanoidStateType.Ragdoll or state == Enum.HumanoidStateType.FallingDown then
					return nil
				end
			end
		end
	end
	return origNamecall(self, ...)
end

local function installNamecall()
	if type(getnamecallmethod) ~= "function" then
		hookStatus = "unavailable"
		return
	end
	if type(hookmetamethod) == "function" then
		local ok, res = pcall(function()
			return hookmetamethod(game, "__namecall", namecallHook)
		end)
		if ok and res ~= nil then
			origNamecall = res
			hookStatus = "active"
			return
		end
	end
	if type(getrawmetatable) == "function" then
		local ok = pcall(function()
			local mt = getrawmetatable(game)
			local old = mt.__namecall
			if type(setreadonly) == "function" then
				setreadonly(mt, false)
			end
			origNamecall = old
			mt.__namecall = namecallHook
			if type(setreadonly) == "function" then
				setreadonly(mt, true)
			end
		end)
		if ok and type(origNamecall) == "function" then
			hookStatus = "active"
			return
		end
	end
	hookStatus = "unavailable"
end

installNamecall()

-- ============ module switch ============

local function setModule(id, on)
	S[id] = on
	if id == "Invisible" then
		if on then
			pcall(invisTick)
		else
			pcall(restoreInvis)
		end
	end
	if id == "AntiGuard" or id == "Invisible" then
		if on then
			pcall(neutralizeGuards)
		elseif not (S.AntiGuard or S.Invisible) then
			pcall(restoreGuards)
		end
	end
	if id == "RemoveAnim" then
		if on then
			task.spawn(function()
				pcall(scanPrompts)
				pcall(scanPromptsAll)
			end)
		else
			pcall(restorePrompts)
		end
	end
	if id == "AntiTrap" and on then
		task.spawn(function()
			pcall(neutralizeTraps)
		end)
	end
	pcall(updateLimp)
end

-- ============ game events ============

track(ProximityPromptService.PromptShown:Connect(function(prompt)
	if alive and S.RemoveAnim then
		forcePrompt(prompt)
	end
end))

track(ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, player)
	if alive and S.RemoveAnim and (player == nil or player == lp) then
		forcePrompt(prompt)
	end
end))

task.spawn(function()
	local ok, mod = pcall(function()
		local client = ReplicatedStorage:WaitForChild("Client", 10)
		local es = client and client:WaitForChild("EggState", 15)
		if not es then
			return nil
		end
		return require(es)
	end)
	if ok and type(mod) == "table" then
		env.LUMIA.EggState = mod
		pcall(function()
			if mod.CarryChanged then
				track(mod.CarryChanged:Connect(function(data)
					if not alive or type(data) ~= "table" then
						return
					end
					if data.IsCarrying and data.Uid then
						env.LUMIA.currentCarry = data.Uid
					else
						env.LUMIA.currentCarry = nil
					end
				end))
			end
		end)
	end
end)

local acc = 0
local lastLimpScan = 0

track(RunService.Heartbeat:Connect(function(dt)
	if not alive then
		return
	end
	if not (S.AntiGuard or S.AntiTrap or S.AntiHit or S.Invisible or S.RemoveAnim) then
		return
	end
	local char, hum, root = getChar()
	if char and hum and root and hum.Health > 0 then
		if S.AntiGuard or S.AntiTrap or S.AntiHit or S.Invisible then
			pcall(antiRagdoll, char, hum, root)
		end
	end
	acc = acc + dt
	if acc < 0.06 then
		return
	end
	acc = 0
	if S.AntiTrap then
		pcall(neutralizeTraps)
	end
	if S.AntiGuard or S.Invisible then
		pcall(neutralizeGuards)
	end
	if S.Invisible then
		pcall(invisTick)
	end
	if S.RemoveAnim then
		pcall(scanPrompts)
	end
	if os.clock() - lastLimpScan > 1 then
		lastLimpScan = os.clock()
		pcall(updateLimp)
	end
end))

-- ============ UI ============

local ORB_SIZE = 58

local gui = new("ScreenGui", { Name = "LUMIA_Hub", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999999, IgnoreGuiInset = true })
local okH, hu = pcall(function()
	return gethui()
end)
if okH and hu then
	gui.Parent = hu
end
if not gui.Parent then
	local okC = pcall(function()
		gui.Parent = CoreGui
	end)
	if (not okC) or not gui.Parent then
		gui.Parent = lp:WaitForChild("PlayerGui")
	end
end

local cam = Workspace.CurrentCamera
local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
if vp.X < 200 then
	vp = Vector2.new(1280, 720)
end

local orbX = tonumber(env.LUMIA.orbX) or math.floor(vp.X - ORB_SIZE - 26)
local orbY = tonumber(env.LUMIA.orbY) or math.floor(vp.Y * 0.56)

local orb = new("Frame", { Name = "Orb", Size = UDim2.fromOffset(ORB_SIZE, ORB_SIZE), Position = UDim2.fromOffset(orbX, orbY), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 70 }, gui)
addShadow(orb, 22, 2, 0.76)
if CONFIG.LOGO_ASSET_ID then
	local img = new("ImageLabel", { Name = "OrbImage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxassetid://" .. tostring(CONFIG.LOGO_ASSET_ID), ScaleType = Enum.ScaleType.Fit, ZIndex = 71 }, orb)
	corner(img, 16)
else
	drawLogo(orb, ORB_SIZE)
end
local orbBtn = new("TextButton", { Name = "OrbBtn", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 76 }, orb)

local WIN_W, WIN_H = 540, 356
local winX = tonumber(env.LUMIA.winX) or math.floor((vp.X - WIN_W) / 2)
local winY = tonumber(env.LUMIA.winY) or math.floor((vp.Y - WIN_H) / 2)
if winX < 0 then
	winX = 0
end
if winY < 0 then
	winY = 0
end

local win = new("Frame", { Name = "Window", Visible = false, Size = UDim2.fromOffset(WIN_W, WIN_H), Position = UDim2.fromOffset(winX, winY), BackgroundColor3 = COL.bg, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 5 }, gui)
corner(win, 16)
stroke(win, COL.border, 1, 0.05)
gradient(win, Color3.fromRGB(14, 14, 18), Color3.fromRGB(8, 8, 11), 90)
addShadow(win, 28, 4, 0.65)

local setWindow
setWindow = function(open)
	win.Visible = open
	orb.Visible = not open
	if open then
		env.LUMIA.winX = win.Position.X.Offset
		env.LUMIA.winY = win.Position.Y.Offset
	end
end

-- drag helpers
local function addDrag(handle, target, onEnd)
	local active = false
	local startPos = nil
	local startFrame = nil
	track(handle.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		active = true
		startPos = Vector2.new(input.Position.X, input.Position.Y)
		startFrame = target.Position
		local conn
		conn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				active = false
				if conn then
					pcall(function()
						conn:Disconnect()
					end)
				end
				if onEnd then
					pcall(onEnd)
				end
			end
		end)
	end))
	track(UIS.InputChanged:Connect(function(input)
		if not active then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local cur = Vector2.new(input.Position.X, input.Position.Y)
		local d = cur - startPos
		target.Position = UDim2.new(startFrame.X.Scale, startFrame.X.Offset + d.X, startFrame.Y.Scale, startFrame.Y.Offset + d.Y)
	end))
end

-- orb drag + click
local orbActive = false
local orbMoved = false
local orbStartPos = nil
local orbStartFrame = nil
orbBtn.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	orbActive = true
	orbMoved = false
	orbStartPos = Vector2.new(input.Position.X, input.Position.Y)
	orbStartFrame = orb.Position
	local conn
	conn = input.Changed:Connect(function()
		if input.UserInputState == Enum.UserInputState.End then
			orbActive = false
			if conn then
				pcall(function()
					conn:Disconnect()
				end)
			end
			if orbMoved then
				env.LUMIA.orbX = orb.Position.X.Offset
				env.LUMIA.orbY = orb.Position.Y.Offset
			else
				setWindow(true)
			end
		end
	end)
end)

track(UIS.InputChanged:Connect(function(input)
	if not orbActive then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local cur = Vector2.new(input.Position.X, input.Position.Y)
	local d = cur - orbStartPos
	if d.Magnitude > 6 then
		orbMoved = true
	end
	orb.Position = UDim2.new(orbStartFrame.X.Scale, orbStartFrame.X.Offset + d.X, orbStartFrame.Y.Scale, orbStartFrame.Y.Offset + d.Y)
end))

-- header
local header = new("TextButton", { Name = "Header", Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 7 }, win)
local headerLogo = drawLogo(header, 34)
headerLogo.Position = UDim2.fromOffset(16, 12)
new("TextLabel", { Position = UDim2.fromOffset(60, 11), Size = UDim2.fromOffset(160, 24), BackgroundTransparency = 1, Text = "LUMIA", Font = Enum.Font.GothamBlack, TextSize = 19, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 }, header)
new("TextLabel", { Position = UDim2.fromOffset(60, 34), Size = UDim2.fromOffset(220, 14), BackgroundTransparency = 1, Text = "Steal An Egg  |  v" .. VERSION, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = COL.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 }, header)
local closeBtn = new("TextButton", { Name = "Close", Position = UDim2.new(1, -40, 0, 15), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(22, 22, 28), Text = "×", Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = COL.muted, AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 9 }, header)
corner(closeBtn, 8)
stroke(closeBtn, COL.border, 1, 0.3)
closeBtn.MouseEnter:Connect(function()
	closeBtn.TextColor3 = COL.white
end)
closeBtn.MouseLeave:Connect(function()
	closeBtn.TextColor3 = COL.muted
end)
closeBtn.MouseButton1Click:Connect(function()
	setWindow(false)
end)
addDrag(header, win, function()
	env.LUMIA.winX = win.Position.X.Offset
	env.LUMIA.winY = win.Position.Y.Offset
end)

new("Frame", { Name = "Divider", Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = COL.border, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 6 }, win)

-- sidebar
local SIDEBAR_W = 176
local sidebar = new("Frame", { Name = "Sidebar", Position = UDim2.fromOffset(0, 59), Size = UDim2.new(0, SIDEBAR_W, 1, -59), BackgroundTransparency = 1, ZIndex = 6 }, win)

-- clean centered icons (no rotation, AnchorPoint centered)
local function drawEggGlyph(box)
	local egg = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(12, 15), BackgroundColor3 = Color3.fromRGB(246, 241, 229), BorderSizePixel = 0, ZIndex = 13 }, box)
	corner(egg, 999)
	local shine = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.32, 0.3), Size = UDim2.fromOffset(3, 4), BackgroundColor3 = COL.white, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 14 }, egg)
	corner(shine, 999)
end

local function drawPersonGlyph(box)
	local head = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -4), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = Color3.fromRGB(236, 236, 242), BorderSizePixel = 0, ZIndex = 13 }, box)
	corner(head, 999)
	local body = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 5), Size = UDim2.fromOffset(16, 8), BackgroundColor3 = Color3.fromRGB(236, 236, 242), BorderSizePixel = 0, ZIndex = 13 }, box)
	corner(body, 999)
end

local catUI = {}
local selectCat

local function buildCatButton(idx, key, title, subtitle, glyph)
	local btn = new("TextButton", { Name = "Cat_" .. key, Position = UDim2.fromOffset(14, 14 + (idx - 1) * 62), Size = UDim2.fromOffset(148, 52), BackgroundColor3 = Color3.fromRGB(17, 17, 22), Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 8 }, sidebar)
	corner(btn, 11)
	local st = stroke(btn, COL.border, 1, 0.45)
	local tile = new("Frame", { Name = "Glyph", Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = Color3.fromRGB(26, 26, 33), BorderSizePixel = 0, ZIndex = 11 }, btn)
	corner(tile, 9)
	if glyph == "egg" then
		drawEggGlyph(tile)
	else
		drawPersonGlyph(tile)
	end
	new("TextLabel", { Position = UDim2.fromOffset(51, 10), Size = UDim2.fromOffset(92, 17), BackgroundTransparency = 1, Text = title, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, btn)
	new("TextLabel", { Position = UDim2.fromOffset(51, 27), Size = UDim2.fromOffset(92, 14), BackgroundTransparency = 1, Text = subtitle, Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = COL.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }, btn)
	catUI[key] = { btn = btn, stroke = st, tile = tile }
	btn.MouseButton1Click:Connect(function()
		if selectCat then
			selectCat(key)
		end
	end)
end

buildCatButton(1, "egg", "Steal An Egg", "2 modules", "egg")
buildCatButton(2, "player", "Player", "3 modules", "person")

local hookLabel = new("TextLabel", { Name = "HookStatus", Position = UDim2.new(0, 16, 1, -28), Size = UDim2.new(1, -32, 0, 14), BackgroundTransparency = 1, Text = "remote hook: " .. tostring(hookStatus), Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = COL.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 }, sidebar)

-- content pane
local CONTENT_X = 176
local content = new("Frame", { Name = "Content", Position = UDim2.fromOffset(CONTENT_X, 59), Size = UDim2.new(1, -CONTENT_X, 1, -59), BackgroundTransparency = 1, ZIndex = 6 }, win)
local catTitle = new("TextLabel", { Position = UDim2.fromOffset(8, 12), Size = UDim2.new(1, -16, 0, 20), BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 }, content)
local catSub = new("TextLabel", { Position = UDim2.fromOffset(8, 32), Size = UDim2.new(1, -16, 0, 14), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = COL.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 }, content)

local function makeModuleList()
	local f = new("Frame", { Position = UDim2.fromOffset(8, 56), Size = UDim2.new(1, -16, 1, -70), BackgroundTransparency = 1, Visible = false, ZIndex = 7 }, content)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Vertical }, f)
	return f
end

local eggList = makeModuleList()
local playerList = makeModuleList()

local function buildRow(parent, order, id, title, desc)
	local row = new("Frame", { Name = "Row_" .. id, Size = UDim2.new(1, 0, 0, 68), BackgroundColor3 = COL.card, BorderSizePixel = 0, LayoutOrder = order, ZIndex = 8 }, parent)
	corner(row, 12)
	stroke(row, COL.border, 1, 0.25)
	new("TextLabel", { Position = UDim2.fromOffset(14, 11), Size = UDim2.new(1, -80, 0, 18), BackgroundTransparency = 1, Text = title, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 9 }, row)
	new("TextLabel", { Position = UDim2.fromOffset(14, 31), Size = UDim2.new(1, -76, 0, 28), BackgroundTransparency = 1, Text = desc, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = COL.muted, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = 9 }, row)
	local sw = new("TextButton", { Name = "Switch", Position = UDim2.new(1, -58, 0, 22), Size = UDim2.fromOffset(44, 24), BackgroundColor3 = COL.track, Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 10 }, row)
	corner(sw, 999)
	local knob = new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = COL.white, BorderSizePixel = 0, ZIndex = 11 }, sw)
	corner(knob, 999)
	addShadow(knob, 3, 0, 0.75)
	local on = S[id] == true
	local tweenInfo = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local function paint(v, instant)
		local bg = v and COL.accent or COL.track
		local kp = v and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
		if instant then
			sw.BackgroundColor3 = bg
			knob.Position = kp
		else
			TweenService:Create(sw, tweenInfo, { BackgroundColor3 = bg }):Play()
			TweenService:Create(knob, tweenInfo, { Position = kp }):Play()
		end
	end
	paint(on, true)
	sw.MouseButton1Click:Connect(function()
		on = not on
		paint(on, false)
		pcall(setModule, id, on)
	end)
	return row
end

-- Steal An Egg: Anti Guard, Remove Animation
buildRow(eggList, 1, "AntiGuard", "Anti Guard", "Blocks guard strikes and stops guards from reaching you.")
buildRow(eggList, 2, "RemoveAnim", "Remove Animation", "Skips the egg pickup hold - eggs are grabbed instantly.")

-- Player: Anti Trap, Anti Hit, Invisible
buildRow(playerList, 1, "AntiTrap", "Anti Trap", "Disables enemy traps so they cannot catch you.")
buildRow(playerList, 2, "AntiHit", "Anti Hit", "Blocks ragdoll and knockback from guard and player hits.")
buildRow(playerList, 3, "Invisible", "Invisible", "Hides your character, tools and carried egg locally; blocks guard hits.")

local CAT_META = {
	egg = { title = "Steal An Egg", sub = "Guard protection and instant egg pickup." },
	player = { title = "Player", sub = "Trap, hit and visibility protection." },
}

selectCat = function(key)
	eggList.Visible = key == "egg"
	playerList.Visible = key == "player"
	local meta = CAT_META[key] or CAT_META.egg
	catTitle.Text = meta.title
	catSub.Text = meta.sub
	for k, info in pairs(catUI) do
		local active = k == key
		info.btn.BackgroundColor3 = active and Color3.fromRGB(30, 14, 20) or Color3.fromRGB(17, 17, 22)
		info.stroke.Color = active and COL.accent or COL.border
		info.stroke.Transparency = active and 0.15 or 0.45
		info.tile.BackgroundColor3 = active and Color3.fromRGB(48, 18, 29) or Color3.fromRGB(26, 26, 33)
	end
end

selectCat("egg")

-- ============ cleanup ============

env.LUMIA.cleanup = function()
	alive = false
	S.AntiGuard = false
	S.RemoveAnim = false
	S.AntiTrap = false
	S.AntiHit = false
	S.Invisible = false
	for _, c in ipairs(conns) do
		pcall(function()
			c:Disconnect()
		end)
	end
	table.clear(conns)
	pcall(restoreInvis)
	pcall(restoreGuards)
	pcall(restorePrompts)
	pcall(updateLimp)
	pcall(function()
		gui:Destroy()
	end)
	env.LUMIA.cleanup = nil
end
