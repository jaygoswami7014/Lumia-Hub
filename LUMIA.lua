--[[
	LUMIA Hub — Steal An Egg
	version 0.2.0
	public line:
	loadstring(game:HttpGet("https://raw.githubusercontent.com/jaygoswami7014/Lumia-Hub/main/LUMIA.lua"))()

	UI: floating draggable LH logo orb (click = open/close), light theme (white + crimson/pink),
	2 icon categories with hover tooltips:
	  1) Steal An Egg — Anti Guard, Anti Trap, Anti Hit, Invisible
	  2) Player       — Walk Speed, Jump Power, Infinite Jump, Anti AFK
]]

local CONFIG = {
	VERSION = "0.2.1",
	-- upload the LH png as a decal/asset then paste the id here as "rbxassetid://1234567890"
	-- nil = procedural LH monogram drawn from UI shapes
	LOGO_ASSET_ID = nil,
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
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
env.__LUMIA_CFG = nil
env.LUMIA = env.LUMIA or {}
env.LUMIA.carryRequest = nil
env.LUMIA.currentCarry = nil
env.LUMIA.EggState = nil

local VERSION = CONFIG.VERSION
local alive = true
local conns = {}

local function track(c)
	conns[#conns + 1] = c
	return c
end

-- state table (the __namecall hook reads this through env.__LUMIA_CFG)
local S = {
	AntiGuard = false,
	AntiTrap = false,
	AntiHit = false,
	Invisible = false,
	Speed = false,
	SpeedValue = 40,
	Jump = false,
	JumpValue = 100,
	InfJump = false,
	AntiAFK = false,
}
env.__LUMIA_CFG = S

-- local references to other game systems (filled lazily)
local EggState = nil
local netMod = ReplicatedStorage:FindFirstChild("Packages") and ReplicatedStorage.Packages:FindFirstChild("Networking")

local function remote(name)
	if netMod then
		return netMod:FindFirstChild(name)
	end
	return nil
end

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

local COL = {
	bg = Color3.fromRGB(255, 255, 255),
	panel = Color3.fromRGB(251, 247, 248),
	cardTint = Color3.fromRGB(250, 245, 247),
	border = Color3.fromRGB(241, 226, 231),
	text = Color3.fromRGB(31, 20, 24),
	muted = Color3.fromRGB(139, 122, 128),
	accent = Color3.fromRGB(244, 63, 94),
	accentBright = Color3.fromRGB(255, 61, 110),
	accentDark = Color3.fromRGB(225, 29, 72),
	accentSoft = Color3.fromRGB(255, 232, 238),
	accentHover = Color3.fromRGB(255, 219, 228),
	track = Color3.fromRGB(238, 226, 230),
	dark = Color3.fromRGB(23, 10, 16),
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
		sh.Color = Color3.fromRGB(120, 40, 60)
		sh.Transparency = trans or 0.86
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

local function markBar(parent, S, cx, cy, len, thick, rot, color, z)
	local b = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(cx * S, cy * S),
		Size = UDim2.fromOffset(len * S, thick * S),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Rotation = rot or 0,
		ZIndex = z or 2,
	}, parent)
	corner(b, math.max(1, math.floor(thick * S / 2)))
	return b
end

local function drawLogo(parent, S)
	local box = new("Frame", { Name = "Logo", Size = UDim2.fromOffset(S, S), BackgroundColor3 = Color3.fromRGB(23, 9, 15), BorderSizePixel = 0, ZIndex = 1 }, parent)
	corner(box, math.floor(S * 0.22))
	stroke(box, MARK_CRIMSON, math.max(1, S * 0.015), 0.15)
	gradient(box, Color3.fromRGB(45, 14, 25), Color3.fromRGB(15, 7, 11), 100)
	-- top-left bracket (horizontal bar + diagonal down-left)
	markBar(box, S, 0.335, 0.132, 0.25, 0.03, 0, MARK_PINK, 2)
	markBar(box, S, 0.158, 0.241, 0.245, 0.03, -65, MARK_PINK, 2)
	-- bottom-right bracket (horizontal bar + diagonal up-right)
	markBar(box, S, 0.662, 0.867, 0.24, 0.03, 0, MARK_PINK, 2)
	markBar(box, S, 0.836, 0.756, 0.25, 0.03, -64, MARK_PINK, 2)
	-- extrusion shadow behind the letters
	local sh = new("TextLabel", { Size = UDim2.new(1, 0, 1, 0), Position = UDim2.fromOffset(S * 0.028, S * 0.034), BackgroundTransparency = 1, Text = "LH", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.fromRGB(78, 13, 34), Rotation = -10, ZIndex = 2 }, box)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, S * 0.13)
	pad.PaddingRight = UDim.new(0, S * 0.13)
	pad.PaddingTop = UDim.new(0, S * 0.2)
	pad.PaddingBottom = UDim.new(0, S * 0.2)
	pad.Parent = sh
	-- slanted letters with pink -> crimson gradient
	local txt = new("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "LH", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.fromRGB(255, 255, 255), Rotation = -10, ZIndex = 3 }, box)
	local pad2 = Instance.new("UIPadding")
	pad2.PaddingLeft = UDim.new(0, S * 0.13)
	pad2.PaddingRight = UDim.new(0, S * 0.13)
	pad2.PaddingTop = UDim.new(0, S * 0.2)
	pad2.PaddingBottom = UDim.new(0, S * 0.2)
	pad2.Parent = txt
	gradient(txt, MARK_PINK, MARK_CRIMSON, 55)
	return box
end

-- forward decls
local neutralizeTraps, neutralizeRagdoll, applyStateDisable, restoreStateEnable
local invisTick, restoreInvis, patchSpeed, restoreSpeed, restoreJump, startAntiAFK
local attemptRegrab, bindCharacter, hitBoostUntil
local statesDisabledHum = nil
local hiddenParts = {}
local trappedDebris = nil
local afkRunning = false
local FrameFn, IntegrityFn = nil, nil
local speedPatchTried = false
local regrabCooldown = 0
hitBoostUntil = 0

-- ============ ragdoll / stun defense ============

function neutralizeRagdoll(char, hum, root)
	local st = hum:GetState()
	local hit = false
	if st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown then
		hit = true
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
	end
	if hum.PlatformStand then
		hum.PlatformStand = false
		hit = true
	end
	if hum.Sit then
		hum.Sit = false
	end
	for _, d in ipairs(char:GetDescendants()) do
		local cls = d.ClassName
		if cls == "BallSocketConstraint" or cls == "HingeConstraint" or cls == "Attachment" then
			local isRag = d:GetAttribute("RagdollConstraint") ~= nil or d:GetAttribute("RagdollAttachment") ~= nil
				or d.Name:sub(1, 17) == "RagdollConstraint" or d.Name:sub(1, 17) == "RagdollAttachment"
			if isRag then
				hit = true
				pcall(function() d:Destroy() end)
			end
		elseif cls == "Motor6D" and d.Enabled == false then
			d.Enabled = true
		end
	end
	if hit then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CanCollide = true
		pcall(function() hum.BreakJointsOnDeath = false end)
	end
	return hit
end

function applyStateDisable(hum)
	if statesDisabledHum == hum then return end
	if statesDisabledHum ~= nil then restoreStateEnable() end
	statesDisabledHum = hum
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Physics, false) end)
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false) end)
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end)
	pcall(function() hum.BreakJointsOnDeath = false end)
	pcall(function() hum.RequiresNeck = false end)
end

function restoreStateEnable()
	local hum = statesDisabledHum
	statesDisabledHum = nil
	if hum and hum.Parent then
		pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Physics, true) end)
		pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true) end)
		pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true) end)
	end
end

-- ============ anti trap ============

function neutralizeTraps()
	local char = lp.Character
	local targets = {}
	local debris = Workspace:FindFirstChild("__DEBRIS")
	if debris then
		for _, c in ipairs(debris:GetChildren()) do
			targets[#targets + 1] = c
		end
	end
	local okT, tagged = pcall(function() return CollectionService:GetTagged("PlacedTrap") end)
	if okT and type(tagged) == "table" then
		for _, c in ipairs(tagged) do
			targets[#targets + 1] = c
		end
	end
	for _, d in ipairs(targets) do
		local isTrap = d.Name == "PlayerTrap" or (pcall(function() return CollectionService:HasTag(d, "PlacedTrap") end) and CollectionService:HasTag(d, "PlacedTrap"))
		if isTrap and d:GetAttribute("Owner") ~= lp.Name then
			if d:IsA("BasePart") then
				d.CanTouch = false
				d.CanQuery = false
				d.Transparency = 1
			end
			for _, c in ipairs(d:GetChildren()) do
				if c:IsA("BasePart") then
					c.CanTouch = false
					c.CanQuery = false
					if c.Name == "Hitbox" then
						c.CFrame = CFrame.new(0, -999, 0)
					end
				end
			end
			local tt = d:FindFirstChildWhichIsA("TouchTransmitter", true)
			if tt then
				pcall(function() tt:Destroy() end)
			end
		end
	end
	if char and char:GetAttribute("IsTrapped") == true then
		pcall(function() char:SetAttribute("IsTrapped", false) end)
	end
end

local function bindDebris()
	local d = Workspace:FindFirstChild("__DEBRIS")
	if d and d ~= trappedDebris then
		trappedDebris = d
		track(d.ChildAdded:Connect(function(child)
			if alive and S.AntiTrap and child.Name == "PlayerTrap" then
				task.delay(0.05, function()
					if alive and S.AntiTrap then pcall(neutralizeTraps) end
				end)
			end
		end))
	end
end

-- ============ invisible ============

local function hidePart(part)
	if hiddenParts[part] == nil then
		hiddenParts[part] = part.Transparency
	end
	if part.LocalTransparencyModifier ~= 1 then part.LocalTransparencyModifier = 1 end
	if part.Transparency ~= 1 then part.Transparency = 1 end
end

function invisTick()
	local char = lp.Character
	if char then
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") then
				hidePart(d)
			end
		end
	end
	local uid = env.LUMIA.currentCarry
	if not uid then
		local cr = env.LUMIA.carryRequest
		if cr and type(cr.Uid) == "string" then uid = cr.Uid end
	end
	if uid then
		local okM, model = pcall(function() return Workspace:FindFirstChild(uid, true) end)
		if okM and model then
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("BasePart") then hidePart(d) end
			end
		end
	end
end

function restoreInvis()
	for part, orig in pairs(hiddenParts) do
		if part and part.Parent then
			pcall(function()
				part.LocalTransparencyModifier = 0
				part.Transparency = orig
			end)
		end
	end
	table.clear(hiddenParts)
end

-- ============ walk speed (with Axonic integrity bypass) ============

local function hasConst(fn, value)
	local ok, constants = pcall(debug.getconstants, fn)
	if not ok or type(constants) ~= "table" then return false end
	for _, v in pairs(constants) do
		if v == value then return true end
	end
	return false
end

function patchSpeed()
	if speedPatchTried then return end
	speedPatchTried = true
	if type(getgc) ~= "function" or type(debug) ~= "table" then return end
	if not debug.getconstants or not debug.getupvalues or not debug.setupvalue then return end
	local ok, objects = pcall(getgc, false)
	if not ok or type(objects) ~= "table" then return end
	for _, fn in pairs(objects) do
		if type(fn) == "function" then
			local sno, ups = pcall(debug.getupvalues, fn)
			if sno and type(ups) == "table" then
				if #ups == 35 and not FrameFn then
					for _, v in pairs(ups) do
						if type(v) == "function" and (hasConst(v, "SetWalkSpeed") or hasConst(v, "BeginImpulse")) then
							FrameFn = fn
							break
						end
					end
				end
				if #ups == 19 and not IntegrityFn then
					if hasConst(fn, "Character integrity evaluator returned an invalid completion receipt") then
						IntegrityFn = fn
					end
				end
				if FrameFn and IntegrityFn then break end
			end
		end
	end
	if IntegrityFn then
		pcall(function()
			local okU, a, b = pcall(debug.getupvalue, IntegrityFn, 16)
			local receipt = (okU and b ~= nil) and b or a
			if receipt ~= nil then
				debug.setupvalue(IntegrityFn, 1, function() return receipt end)
			end
		end)
	end
end

function restoreSpeed()
	restoreStateEnable()
	local _, hum = getChar()
	if hum then pcall(function() hum.WalkSpeed = 16 end) end
	if FrameFn then
		pcall(debug.setupvalue, FrameFn, 17, 16)
		pcall(debug.setupvalue, FrameFn, 2, 16)
	end
end

function restoreJump()
	local _, hum = getChar()
	if hum then
		pcall(function()
			hum.UseJumpPower = true
			hum.JumpPower = 50
		end)
	end
end

-- ============ auto re-grab egg after hit ============

function attemptRegrab()
	if not S.AntiHit then return end
	local req = env.LUMIA.carryRequest
	if not req or type(req.Uid) ~= "string" then return end
	if os.clock() < regrabCooldown then return end
	regrabCooldown = os.clock() + 1.2
	local uid = req.Uid
	local slotKey = req.FirstAreaSlotKey
	task.spawn(function()
		local rf = remote("RF/EggWorld/AskFieldEggCarry")
		if not rf then return end
		for _ = 1, 6 do
			if not alive or not S.AntiHit then return end
			if env.LUMIA.currentCarry == uid then return end
			local ok, res = pcall(function()
				return rf:InvokeServer({ Uid = uid, FirstAreaSlotKey = slotKey })
			end)
			if ok and (res == true or type(res) == "table") then
				return
			end
			task.wait(0.18)
		end
	end)
end

-- ============ anti afk ============

function startAntiAFK()
	if afkRunning then return end
	afkRunning = true
	task.spawn(function()
		while alive and S.AntiAFK do
			pcall(function()
				local vu = game:GetService("VirtualUser")
				vu:CaptureController()
				vu:ClickButton1(Vector2.new(0, 0))
			end)
			task.wait(45)
		end
		afkRunning = false
	end)
end

-- ============ character binding ============

function bindCharacter(char)
	pcall(function()
		track(char:GetAttributeChangedSignal("RagdollEndTime"):Connect(function()
			if not alive then return end
			if S.AntiHit or S.AntiGuard then
				hitBoostUntil = os.clock() + 1.0
				if S.AntiHit then
					pcall(attemptRegrab)
				end
			end
		end))
	end)
end

-- ============ namecall hook: guard strike block + carry capture + guard attr ignore ============

pcall(function()
	if env.__LUMIA_NAME_HOOKED then return end
	local origNamecall
	origNamecall = hookmetamethod(game, "__namecall", function(self, ...)
		local method = getnamecallmethod()
		local cfg = env.__LUMIA_CFG
		if cfg and method then
			if method == "FireServer" then
				if typeof(self) == "Instance" and self:IsA("RemoteEvent") then
					local n = self.Name
					if (cfg.AntiGuard or cfg.Invisible) and n:find("GuardPatrol", 1, true) and (n:find("Strike", 1, true) or n:find("Attack", 1, true)) then
						return nil
					end
				end
			elseif method == "InvokeServer" then
				if typeof(self) == "Instance" then
					local n = self.Name
					if n == "RF/EggWorld/AskFieldEggCarry" then
						local arg1 = select(1, ...)
						if type(arg1) == "table" and type(arg1.Uid) == "string" then
							env.LUMIA.carryRequest = { Uid = arg1.Uid, FirstAreaSlotKey = arg1.FirstAreaSlotKey }
						end
					elseif n == "RF/EggWorld/AskFieldEggDrop" then
						env.LUMIA.carryRequest = nil
					end
				end
			elseif method == "SetAttribute" then
				if cfg.Invisible and typeof(self) == "Instance" and self.Name == "Guard" then
					local an = select(1, ...)
					local av = select(2, ...)
					if (an == "TargetPlayer" or an == "WakeTargetPlayer") and tostring(av) == tostring(lp.UserId) then
						return nil
					end
				end
			end
		end
		return origNamecall(self, ...)
	end)
	env.__LUMIA_NAME_HOOKED = true
end)

-- ============ game events ============

track(UIS.JumpRequest:Connect(function()
	if not alive or not S.InfJump then return end
	local _, hum = getChar()
	if hum and hum.Health > 0 then
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
	end
end))

track(lp.CharacterAdded:Connect(function(char)
	if alive then bindCharacter(char) end
end))
if lp.Character then
	bindCharacter(lp.Character)
end

task.spawn(function()
	local ok, mod = pcall(function()
		local client = ReplicatedStorage:WaitForChild("Client", 10)
		local es = client and client:WaitForChild("EggState", 10)
		if not es then return nil end
		return require(es)
	end)
	if ok and type(mod) == "table" then
		EggState = mod
		env.LUMIA.EggState = mod
		pcall(function()
			if mod.CarryChanged then
				track(mod.CarryChanged:Connect(function(data)
					if not alive or type(data) ~= "table" then return end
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

-- ============ main loop ============

local accFast, accSlow = 0, 0

track(RunService.Heartbeat:Connect(function(dt)
	if not alive then return end
	if not (S.AntiGuard or S.AntiTrap or S.AntiHit or S.Invisible or S.Speed or S.Jump) then return end

	accFast = accFast + dt
	local doFast = accFast >= 0.09
	if doFast then accFast = 0 end
	accSlow = accSlow + dt
	local doSlow = accSlow >= 0.3
	if doSlow then accSlow = 0 end

	local char, hum, root = getChar()
	if char and hum and root and hum.Health > 0 then
		if S.AntiHit or S.AntiGuard then
			applyStateDisable(hum)
			local st = hum:GetState()
			local rag = st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown
			if rag or hum.PlatformStand or doFast or os.clock() < hitBoostUntil then
				local hit = neutralizeRagdoll(char, hum, root)
				if hit and S.AntiHit then
					hitBoostUntil = os.clock() + 0.6
					pcall(attemptRegrab)
				end
			end
		end

		if S.Speed then
			local spd = S.SpeedValue
			if FrameFn then
				pcall(debug.setupvalue, FrameFn, 17, spd)
				pcall(debug.setupvalue, FrameFn, 2, spd)
			end
			if hum.WalkSpeed ~= spd then hum.WalkSpeed = spd end
			local dir = hum.MoveDirection
			if dir.Magnitude > 0.05 then
				local flat = Vector3.new(dir.X, 0, dir.Z)
				if flat.Magnitude > 0.01 then
					local vel = flat.Unit * spd
					root.AssemblyLinearVelocity = Vector3.new(vel.X, root.AssemblyLinearVelocity.Y, vel.Z)
				end
			end
		end

		if S.Jump then
			pcall(function()
				if hum.UseJumpPower ~= true then hum.UseJumpPower = true end
				if hum.JumpPower ~= S.JumpValue then hum.JumpPower = S.JumpValue end
			end)
		end
	end

	if doFast then
		if S.Invisible then pcall(invisTick) end
		if S.AntiTrap then
			bindDebris()
			if doSlow then pcall(neutralizeTraps) end
		end
	end
end))

-- ============ UI ============

local gui = new("ScreenGui", { Name = "LUMIA_Hub", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999999, IgnoreGuiInset = true })
local okH, hu = pcall(function() return gethui() end)
if okH and hu then gui.Parent = hu end
if not gui.Parent then
	local okC = pcall(function() gui.Parent = CoreGui end)
	if (not okC) or not gui.Parent then
		gui.Parent = lp:WaitForChild("PlayerGui")
	end
end

local cam = Workspace.CurrentCamera
local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
if vp.X < 200 then vp = Vector2.new(1280, 720) end

-- floating draggable orb
local ORB = 58
local orbX = tonumber(env.LUMIA.orbX) or math.floor(vp.X - ORB - 26)
local orbY = tonumber(env.LUMIA.orbY) or math.floor(vp.Y * 0.56)

local orb, orbHit
if CONFIG.LOGO_ASSET_ID then
	orb = new("ImageButton", { Name = "Orb", Size = UDim2.fromOffset(ORB, ORB), Position = UDim2.fromOffset(orbX, orbY), BackgroundTransparency = 1, Image = "rbxassetid://" .. tostring(CONFIG.LOGO_ASSET_ID), ScaleType = Enum.ScaleType.Fit, AutoButtonColor = false, ZIndex = 70 }, gui)
	corner(orb, 16)
	addShadow(orb, 22, 2, 0.76)
	orbHit = orb
else
	orb = new("Frame", { Name = "Orb", Size = UDim2.fromOffset(ORB, ORB), Position = UDim2.fromOffset(orbX, orbY), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 70 }, gui)
	addShadow(orb, 22, 2, 0.76)
	drawLogo(orb, ORB)
	orbHit = new("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 74 }, orb)
end

local WIN_W, WIN_H = 486, 344
local win = new("Frame", { Name = "Window", Visible = false, Size = UDim2.fromOffset(WIN_W, WIN_H), Position = UDim2.fromOffset(math.floor((vp.X - WIN_W) / 2), math.floor((vp.Y - WIN_H) / 2)), BackgroundColor3 = COL.bg, BorderSizePixel = 0, ClipsDescendants = false, ZIndex = 5 }, gui)
corner(win, 16)
stroke(win, COL.border, 1, 0)
addShadow(win, 30, 2, 0.8)

-- header
local header = new("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Active = true, ZIndex = 6 }, win)
local hLogo = new("Frame", { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(16, 11), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 7 }, header)
drawLogo(hLogo, 34)
new("TextLabel", { Position = UDim2.fromOffset(60, 9), Size = UDim2.fromOffset(200, 22), BackgroundTransparency = 1, Text = "LUMIA", Font = Enum.Font.GothamBlack, TextSize = 17, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 }, header)
new("TextLabel", { Position = UDim2.fromOffset(60, 30), Size = UDim2.fromOffset(280, 16), BackgroundTransparency = 1, Text = "Steal An Egg  ·  v" .. VERSION, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = COL.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 }, header)
local closeBtn = new("TextButton", { Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -42, 0, 14), BackgroundColor3 = COL.panel, Text = "×", TextColor3 = COL.muted, Font = Enum.Font.GothamBold, TextSize = 18, AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 8 }, header)
corner(closeBtn, 9)
closeBtn.MouseEnter:Connect(function()
	closeBtn.BackgroundColor3 = COL.accentSoft
	closeBtn.TextColor3 = COL.accent
end)
closeBtn.MouseLeave:Connect(function()
	closeBtn.BackgroundColor3 = COL.panel
	closeBtn.TextColor3 = COL.muted
end)
closeBtn.MouseButton1Click:Connect(function()
	win.Visible = false
end)
local hLine = new("Frame", { Position = UDim2.new(0, 14, 0, 55), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = COL.border, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 7 }, header)

-- category rail
local rail = new("Frame", { Position = UDim2.fromOffset(14, 70), Size = UDim2.fromOffset(58, 210), BackgroundTransparency = 1, ZIndex = 6 }, win)
local indicator = new("Frame", { Position = UDim2.fromOffset(-8, 10), Size = UDim2.fromOffset(3, 26), BackgroundColor3 = COL.accent, BorderSizePixel = 0, ZIndex = 8 }, rail)
corner(indicator, 2)

-- shared tooltip
local tip = new("Frame", { Visible = false, BackgroundColor3 = COL.bg, BorderSizePixel = 0, ZIndex = 40 }, win)
tip.Size = UDim2.fromOffset(220, 54)
corner(tip, 10)
stroke(tip, COL.border, 1, 0)
addShadow(tip, 16, 1, 0.84)
local tipTitle = new("TextLabel", { Position = UDim2.fromOffset(12, 7), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41 }, tip)
local tipDesc = new("TextLabel", { Position = UDim2.fromOffset(12, 24), Size = UDim2.new(1, -24, 0, 24), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = COL.muted, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, ZIndex = 41 }, tip)

local catBtns = {}
local function buildCatButton(id, order, kind, titleText, descText)
	local btn = new("TextButton", { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(0, (order - 1) * 56), BackgroundColor3 = COL.accentSoft, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 7 }, rail)
	corner(btn, 13)
	local parts = {}
	if kind == "egg" then
		local egg = new("Frame", { Size = UDim2.fromOffset(16, 21), Position = UDim2.fromOffset(15, 13), BackgroundColor3 = COL.accent, BorderSizePixel = 0, Rotation = -10, ZIndex = 8 }, btn)
		corner(egg, 10)
		parts[#parts + 1] = egg
		local shine = new("Frame", { Size = UDim2.fromOffset(4, 5), Position = UDim2.fromOffset(19, 16), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.35, BorderSizePixel = 0, Rotation = -10, ZIndex = 9 }, btn)
		corner(shine, 4)
	else
		local head = new("Frame", { Size = UDim2.fromOffset(11, 11), Position = UDim2.fromOffset(17, 9), BackgroundColor3 = COL.accent, BorderSizePixel = 0, ZIndex = 8 }, btn)
		corner(head, 999)
		local body = new("Frame", { Size = UDim2.fromOffset(22, 11), Position = UDim2.fromOffset(12, 24), BackgroundColor3 = COL.accent, BorderSizePixel = 0, ZIndex = 8 }, btn)
		corner(body, 8)
		parts[#parts + 1] = head
		parts[#parts + 1] = body
	end
	local info = { btn = btn, parts = parts, active = false, title = titleText, desc = descText, id = id }
	catBtns[#catBtns + 1] = info
	btn.MouseEnter:Connect(function()
		if not info.active then btn.BackgroundColor3 = COL.accentHover end
		local rel = btn.AbsolutePosition - win.AbsolutePosition
		tipTitle.Text = titleText
		tipDesc.Text = descText
		tip.Position = UDim2.fromOffset(rel.X + btn.AbsoluteSize.X + 14, rel.Y + btn.AbsoluteSize.Y / 2 - 27)
		tip.Visible = true
	end)
	btn.MouseLeave:Connect(function()
		if not info.active then btn.BackgroundColor3 = COL.accentSoft end
		tip.Visible = false
	end)
	return info
end

-- content header + lists
local headTitle = new("TextLabel", { Position = UDim2.fromOffset(86, 66), Size = UDim2.fromOffset(360, 20), BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 }, win)
local headDesc = new("TextLabel", { Position = UDim2.fromOffset(86, 86), Size = UDim2.fromOffset(384, 16), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = COL.muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 }, win)

local function makeList()
	local sf = new("ScrollingFrame", {
		Position = UDim2.fromOffset(86, 108),
		Size = UDim2.new(1, -102, 1, -122),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = COL.accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 7,
	}, win)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = sf
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 2)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = sf
	return sf
end

local function makeSlider(row, y, minV, maxV, startV, onValue)
	local bar = new("Frame", { Size = UDim2.new(1, -28, 0, 8), Position = UDim2.fromOffset(14, y), BackgroundColor3 = COL.track, BorderSizePixel = 0, Active = true, ZIndex = 8 }, row)
	corner(bar, 999)
	local fill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = COL.accent, BorderSizePixel = 0, ZIndex = 9 }, bar)
	corner(fill, 999)
	local knob = new("Frame", { Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = COL.bg, BorderSizePixel = 0, ZIndex = 10 }, bar)
	corner(knob, 999)
	stroke(knob, COL.accent, 2, 0)
	local value = startV
	local function setValue(v)
		v = math.clamp(math.floor(v + 0.5), minV, maxV)
		value = v
		local frac = (v - minV) / (maxV - minV)
		fill.Size = UDim2.new(frac, 0, 1, 0)
		knob.Position = UDim2.new(frac, 0, 0.5, 0)
		if onValue then onValue(v) end
	end
	local dragging = false
	local function fromX(x)
		local ax = bar.AbsolutePosition.X
		local aw = bar.AbsoluteSize.X
		if aw <= 0 then return end
		local frac = math.clamp((x - ax) / aw, 0, 1)
		setValue(minV + frac * (maxV - minV))
	end
	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromX(input.Position.X)
		end
	end)
	local cMove = UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			fromX(input.Position.X)
		end
	end)
	track(cMove)
	local cEnd = UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	track(cEnd)
	setValue(startV)
	return { setValue = setValue, getValue = function() return value end }
end

local function makeRow(parent, order, opts)
	local h = opts.Height or 60
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = COL.cardTint, BorderSizePixel = 0, LayoutOrder = order, ZIndex = 7 }, parent)
	corner(row, 12)
	stroke(row, COL.border, 1, 0.2)
	new("TextLabel", { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -130, 0, 18), BackgroundTransparency = 1, Text = opts.Title, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 }, row)
	new("TextLabel", { Position = UDim2.fromOffset(14, 28), Size = UDim2.new(1, -28, 0, 15), BackgroundTransparency = 1, Text = opts.Desc, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = COL.muted, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 8 }, row)

	local val = opts.Value or false
	if opts.Toggle ~= false then
		local sw = new("TextButton", { Size = UDim2.fromOffset(44, 24), Position = UDim2.new(1, -58, 0, 13), BackgroundColor3 = COL.track, Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 9 }, row)
		corner(sw, 999)
		local knob = new("Frame", { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, ZIndex = 10 }, sw)
		corner(knob, 999)
		addShadow(knob, 3, 0, 0.75)
		local ti = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local function apply(v, instant)
			val = v
			local bg = v and COL.accent or COL.track
			local kp = v and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
			if instant then
				sw.BackgroundColor3 = bg
				knob.Position = kp
			else
				TweenService:Create(sw, ti, { BackgroundColor3 = bg }):Play()
				TweenService:Create(knob, ti, { Position = kp }):Play()
			end
		end
		apply(val, true)
		sw.MouseButton1Click:Connect(function()
			apply(not val, false)
			if opts.OnToggle then opts.OnToggle(val) end
		end)
	end

	if opts.Slider then
		local valueLabel = new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -68, 0, 14), Size = UDim2.fromOffset(48, 18), BackgroundTransparency = 1, Text = tostring(opts.Slider.value), Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = COL.accent, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 8 }, row)
		makeSlider(row, 56, opts.Slider.min, opts.Slider.max, opts.Slider.value, function(v)
			valueLabel.Text = tostring(v)
			if opts.OnValue then opts.OnValue(v) end
		end)
	end
	return row
end

local function setFlag(key, v)
	S[key] = v
	if key == "AntiHit" or key == "AntiGuard" then
		if v then
			hitBoostUntil = os.clock() + 0.5
		elseif (not S.AntiHit) and (not S.AntiGuard) then
			restoreStateEnable()
		end
	elseif key == "AntiTrap" then
		if v then pcall(neutralizeTraps) end
	elseif key == "Invisible" then
		if v then pcall(invisTick) else restoreInvis() end
	elseif key == "Speed" then
		if v then task.spawn(patchSpeed) else restoreSpeed() end
	elseif key == "Jump" then
		if not v then restoreJump() end
	elseif key == "AntiAFK" then
		if v then startAntiAFK() end
	end
end

-- category 1: Steal An Egg
local stealList = makeList()
local playerList = makeList()
playerList.Visible = false

makeRow(stealList, 1, { Title = "Anti Guard", Desc = "Guards egg protect karte rahenge — tum par attack kabhi nahi.", OnToggle = function(v) setFlag("AntiGuard", v) end })
makeRow(stealList, 2, { Title = "Anti Trap", Desc = "Player traps tumhe touch/stun nahi kar payenge.", OnToggle = function(v) setFlag("AntiTrap", v) end })
makeRow(stealList, 3, { Title = "Anti Hit", Desc = "Bat, gun, weapon ka stun/knockback block + auto egg re-grab.", OnToggle = function(v) setFlag("AntiHit", v) end })
makeRow(stealList, 4, { Title = "Invisible", Desc = "Character, tool aur carried egg invisible; guards ignore karte hain.", OnToggle = function(v) setFlag("Invisible", v) end })

-- category 2: Player
makeRow(playerList, 1, { Title = "Walk Speed", Height = 88, Desc = "Speed boost with integrity bypass.", Slider = { min = 16, max = 200, value = S.SpeedValue }, OnValue = function(v) S.SpeedValue = v end, OnToggle = function(v) setFlag("Speed", v) end })
makeRow(playerList, 2, { Title = "Jump Power", Height = 88, Desc = "Custom jump strength.", Slider = { min = 50, max = 400, value = S.JumpValue }, OnValue = function(v) S.JumpValue = v end, OnToggle = function(v) setFlag("Jump", v) end })
makeRow(playerList, 3, { Title = "Infinite Jump", Desc = "Hawa mein jitni baar chaho jump karo.", OnToggle = function(v) setFlag("InfJump", v) end })
makeRow(playerList, 4, { Title = "Anti AFK", Desc = "Auto click — AFK kick se safe.", OnToggle = function(v) setFlag("AntiAFK", v) end })

-- categories
local catSteal = buildCatButton("steal", 1, "egg", "Steal An Egg", "Egg steal protection — Anti Guard, Anti Trap, Anti Hit, Invisible.")
local catPlayer = buildCatButton("player", 2, "person", "Player", "Movement aur character utilities — speed, jump, anti AFK.")

local function styleCat(info, active)
	info.active = active
	info.btn.BackgroundColor3 = active and COL.accent or COL.accentSoft
	for _, p in ipairs(info.parts) do
		p.BackgroundColor3 = active and Color3.fromRGB(255, 255, 255) or COL.accent
	end
end

local function showCategory(id)
	local isSteal = id == "steal"
	styleCat(catSteal, isSteal)
	styleCat(catPlayer, not isSteal)
	stealList.Visible = isSteal
	playerList.Visible = not isSteal
	headTitle.Text = isSteal and "Steal An Egg" or "Player"
	headDesc.Text = isSteal and "Guards, traps, hits — sabse safe raho." or "Speed, jump aur AFK utilities."
	TweenService:Create(indicator, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(-8, isSteal and 10 or 66) }):Play()
end

catSteal.btn.MouseButton1Click:Connect(function() showCategory("steal") end)
catPlayer.btn.MouseButton1Click:Connect(function() showCategory("player") end)
showCategory("steal")

-- orb drag + click toggle, window drag
local orbDrag, orbMoved = false, false
local orbGX, orbGY = 0, 0

orbHit.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		orbDrag = true
		orbMoved = false
		local ap = orb.AbsolutePosition
		orbGX = input.Position.X - ap.X
		orbGY = input.Position.Y - ap.Y
	end
end)

local winDrag, winGX, winGY = false, 0, 0
header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		winDrag = true
		local ap = win.AbsolutePosition
		winGX = input.Position.X - ap.X
		winGY = input.Position.Y - ap.Y
	end
end)

track(UIS.InputChanged:Connect(function(input)
	local isMove = input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
	if orbDrag and isMove then
		local c = Workspace.CurrentCamera
		local size = (c and c.ViewportSize) or vp
		local nx = math.clamp(input.Position.X - orbGX, 4, math.max(4, size.X - ORB - 4))
		local ny = math.clamp(input.Position.Y - orbGY, 4, math.max(4, size.Y - ORB - 4))
		if math.abs(nx - orbX) > 3 or math.abs(ny - orbY) > 3 then orbMoved = true end
		orbX, orbY = nx, ny
		orb.Position = UDim2.fromOffset(orbX, orbY)
	elseif winDrag and isMove then
		local c = Workspace.CurrentCamera
		local size = (c and c.ViewportSize) or vp
		local nx = math.clamp(input.Position.X - winGX, 60 - WIN_W, size.X - 60)
		local ny = math.clamp(input.Position.Y - winGY, 0, size.Y - 48)
		win.Position = UDim2.fromOffset(nx, ny)
	end
end))

track(UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if orbDrag then
			orbDrag = false
			env.LUMIA.orbX, env.LUMIA.orbY = orbX, orbY
			if not orbMoved then
				win.Visible = not win.Visible
			end
		end
		if winDrag then
			winDrag = false
		end
	end
end))

-- ============ cleanup ============

env.LUMIA.cleanup = function()
	alive = false
	for _, c in ipairs(conns) do
		pcall(function() c:Disconnect() end)
	end
	table.clear(conns)
	restoreStateEnable()
	restoreInvis()
	restoreSpeed()
	restoreJump()
	pcall(function()
		if gui then gui:Destroy() end
	end)
end

-- boot notify (one short line in chat)
pcall(function()
	local ok, StarterGui = pcall(function() return game:GetService("StarterGui") end)
	if ok and StarterGui then
		StarterGui:SetCore("SendNotification", {
			Title = "LUMIA",
			Text = "v" .. VERSION .. " loaded — LH orb click karo",
			Duration = 4,
		})
	end
end)



