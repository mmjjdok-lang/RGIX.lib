--!nocheck
--[[
	╔══════════════════════════════════════════════════════════════════╗
	║  TACTICAL UI v2 — Military Tactical Desktop UI Library (Luau)    ║
	║  Matte Black & Military Olive  |  IconsV2  |  30 FX              ║
	╚══════════════════════════════════════════════════════════════════╝

	الجديد في v2:
	 • Dock (أعلى اليمين تحت زر Roblox): زر OPEN + زر KEYS يظهران عند إخفاء الواجهة
	 • لوحة الاختصارات: كل أزرار/سويتشات الواجهة + خانة حرف لكل واحد (تشتغل والواجهة مقفلة)
	 • زر الإخفاء يخفي كل شيء (العنوان + الإطار) + أصوات open / hover
	 • زر إعدادات في الهيدر: خانة حرف لفتح/قفل الواجهة + قائمة 30 لون
	 • القوائم المنسدلة صارت إطار منبثق فوق الزر
	 • تبويب مشيات/رقصات:  Window:AddAnimationTab{ Title="...", Kind="Animation"|"Emote" }
	 • كل خانات الكتابة فيها أيقونة عدسة (lucide: search) في اليمين

	الأنظمة (Systems):
	 1. Window & Desktop Shell   : Library:CreateWindow{...}
	 2. Tabs + Sub-Tabs          : Window:AddTab{...} / Tab:AddSubTab{...}
	 3. Theme Tokens             : Window:SetTheme(...) / Window:SetAccent(color)
	 4. Controls                 : AddButton / AddToggle / AddSlider / AddDropdown / AddInput
	                               AddKeybind / AddColorPresets / AddLabel / AddSection / AddSearch
	 5. Players Grid + Action    : AddPlayersGrid{...}
	 6. Notifications            : Window:Notify{...}
	 7. Modal / Dialog           : Window:Dialog{...} / Window:Confirm(...)
	 8. Catalog (Anim / Emote)   : Window:AddAnimationTab{...} / Controls:AddCatalog{...}
	 9. State & Presets          : Flag=... / GetConfig / LoadConfig / SavePreset / LoadPreset
	10. Signals & Lifecycle      : Library.Signal / Library.Maid / Window:Destroy()

	الـ 30 أنيميشن (كل واحد موسوم في الكود بـ [FX n]):
	 1 Window Open Scale & Fade Pop          16 Dropdown Expand & Collapse Reveal
	 2 Window Close Shrink & Fade Out        17 Dropdown Chevron Rotation
	 3 Minimize / Restore Collapse           18 Dropdown Option Hover Slide & Tint
	 4 Drag Tilt / Micro-Scale Lift          19 Input Focus Border Pulse
	 5 Tab Slide-In Transition               20 Section Accordion Expand/Collapse
	 6 Tab Cross-Fade Transition             21 Section Arrow Rotation
	 7 Active Tab Pill Glide                 22 Player Card Staggered Fade & Rise
	 8 Tab Icon Hover Bounce                 23 Player Card Hover Elevation & Border
	 9 Button Hover Luminance & Scale        24 Avatar Hover Zoom / Ring Pulse
	10 Button Press Squash                   25 Card Action Icon Pop & Press
	11 Button Ripple / Flash Sweep           26 Toast Slide-In
	12 Toggle Knob Slide                     27 Toast Slide-Out & Collapse
	13 Toggle Track Color Morph              28 Toast Progress Bar Drain
	14 Slider Thumb Hover Expand & Glow      29 Modal Backdrop Dim & Dialog Spring Pop
	15 Slider Fill Smooth Tracking           30 Skeleton / Shimmer Loading Pulse

	الاستخدام: ضع الملف في المنفذ (executor) كما هو — المثال في الأسفل يعمل مباشرة.
	لاستخدامه كمكتبة فقط: اجعل RUN_EXAMPLE = false في آخر الملف (يرجع Library).
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local ContentProvider = game:GetService("ContentProvider")
local MarketplaceService = game:GetService("MarketplaceService")
local InsertService = game:GetService("InsertService")
local LocalPlayer = Players.LocalPlayer

local Library = { Version = "2.0.0", Windows = {}, Cache = {} }

local EASE_OUT = Enum.EasingStyle.Quint
local EASE_BACK = Enum.EasingStyle.Back
local EASE_QUAD = Enum.EasingStyle.Quad
local DIR_OUT = Enum.EasingDirection.Out
local DIR_IN = Enum.EasingDirection.In
local FULL = UDim2.fromScale(1, 1)

local SND_OPEN = "rbxassetid://6895079853"
local SND_CLOSE = "rbxassetid://6895079853"

------------------------------------------------------------------------
-- Class tables (inheritance: Tab / SubTab / Section  ->  Controls)
------------------------------------------------------------------------
local Window = {}
Window.__index = Window
local Controls = {}
Controls.__index = Controls
local Tab = setmetatable({}, { __index = Controls })
Tab.__index = Tab
local SubTab = setmetatable({}, { __index = Controls })
SubTab.__index = SubTab
local Section = setmetatable({}, { __index = Controls })
Section.__index = Section

------------------------------------------------------------------------
-- Signal (lightweight event)
------------------------------------------------------------------------
local Signal = {}
Signal.__index = Signal
function Signal.new()
	return setmetatable({ _h = {} }, Signal)
end
function Signal:Connect(fn)
	local conn = { Connected = true, _fn = fn, _sig = self }
	function conn:Disconnect()
		if not self.Connected then return end
		self.Connected = false
		local i = table.find(self._sig._h, self)
		if i then table.remove(self._sig._h, i) end
	end
	table.insert(self._h, conn)
	return conn
end
function Signal:Once(fn)
	local c
	c = self:Connect(function(...)
		c:Disconnect()
		fn(...)
	end)
	return c
end
function Signal:Fire(...)
	for _, c in ipairs(table.clone(self._h)) do
		if c.Connected then task.spawn(c._fn, ...) end
	end
end
function Signal:Destroy()
	table.clear(self._h)
end
Library.Signal = Signal

------------------------------------------------------------------------
-- Maid (connection / instance / function cleanup tracker)
------------------------------------------------------------------------
local Maid = {}
Maid.__index = Maid
function Maid.new()
	return setmetatable({ _t = {} }, Maid)
end
function Maid:Add(x)
	table.insert(self._t, x)
	return x
end
function Maid:Clean()
	local t = self._t
	self._t = {}
	for _, x in ipairs(t) do
		pcall(function()
			local ty = typeof(x)
			if ty == "RBXScriptConnection" then
				x:Disconnect()
			elseif ty == "Instance" then
				x:Destroy()
			elseif ty == "function" then
				x()
			elseif ty == "table" then
				if x.Disconnect then x:Disconnect() elseif x.Destroy then x:Destroy() end
			end
		end)
	end
end
Library.Maid = Maid

------------------------------------------------------------------------
-- Small helpers
------------------------------------------------------------------------
local function new(class, props)
	local inst = Instance.new(class)
	local parent
	if props then
		for k, v in pairs(props) do
			if k == "Parent" then parent = v else inst[k] = v end
		end
	end
	if parent then inst.Parent = parent end
	return inst
end

local function corner(p, r)
	local rad = typeof(r) == "UDim" and r or UDim.new(0, r or 6)
	return new("UICorner", { CornerRadius = rad, Parent = p })
end

local function stroke(p, color, thick, transp)
	return new("UIStroke", {
		Color = color or Color3.new(),
		Thickness = thick or 1,
		Transparency = transp or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = p,
	})
end

local function padding(p, l, t, r, b)
	return new("UIPadding", {
		PaddingLeft = UDim.new(0, l or 0),
		PaddingTop = UDim.new(0, t or l or 0),
		PaddingRight = UDim.new(0, r or l or 0),
		PaddingBottom = UDim.new(0, b or t or l or 0),
		Parent = p,
	})
end

local function list(p, pad, dir, ha, va)
	return new("UIListLayout", {
		Padding = UDim.new(0, pad or 0),
		FillDirection = dir or Enum.FillDirection.Vertical,
		HorizontalAlignment = ha or Enum.HorizontalAlignment.Left,
		VerticalAlignment = va or Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = p,
	})
end

local function lighten(c, a) return c:Lerp(Color3.new(1, 1, 1), a) end
local function darken(c, a) return c:Lerp(Color3.new(0, 0, 0), a) end
local function H(hex) return Color3.fromHex(hex) end

local function decimalsOf(n)
	local d = tostring(n):match("%.(%d+)")
	return d and #d or 0
end

local function safe(fn, ...)
	if type(fn) ~= "function" then return end
	local ok, err = pcall(fn, ...)
	if not ok then warn("[TacticalUI] callback error: " .. tostring(err)) end
end

local function iconProp(obj)
	return obj:IsA("ImageLabel") and "ImageColor3" or "TextColor3"
end

local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

-- Key <-> single character helpers (shortcut keys / toggle key)
local DIGITS = { "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
local function keyFromChar(t)
	t = tostring(t or ""):gsub("%s", "")
	if t == "" or t == "None" then return nil end
	if #t == 1 then
		local u = t:upper()
		if u:match("%a") then
			local ok, k = pcall(function() return Enum.KeyCode[u] end)
			return ok and k or nil
		elseif u:match("%d") then
			return Enum.KeyCode[DIGITS[tonumber(u) + 1]]
		end
		return nil
	end
	local ok, k = pcall(function() return Enum.KeyCode[t] end)
	return ok and k or nil
end
local function charFromKey(k)
	if not k then return "" end
	local n = k.Name
	if #n == 1 then return n end
	for i, d in ipairs(DIGITS) do
		if d == n then return tostring(i - 1) end
	end
	return n
end

------------------------------------------------------------------------
-- IconsV2  (safe loading + safe GetIcon, supports lucide / sfsymbols: / asset ids)
------------------------------------------------------------------------
local IconsV2
do
	local ok, res = pcall(function()
		return loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/Footagesus/Icons/main/Main-v2.lua"))()
	end)
	if ok and type(res) == "table" then
		IconsV2 = res
		pcall(function() IconsV2.SetIconsType("lucide") end) -- lucide, craft, ...
	else
		warn("[TacticalUI] IconsV2 failed to load; falling back to text glyphs.")
	end
end
Library.IconsV2 = IconsV2

local iconCache = {}
--- Resolve any icon spec -> { Image, RectSize?, RectOffset? } | nil  (never errors)
function Library.ResolveIcon(name)
	if name == nil or name == "" then return nil end
	local key = tostring(name)
	if iconCache[key] ~= nil then return iconCache[key] or nil end
	local res
	if type(name) == "number" or key:match("^%d+$") then
		res = { Image = "rbxassetid://" .. key }
	elseif key:find("^rbxasset") or key:find("^http") then
		res = { Image = key }
	elseif IconsV2 then
		local ok, icon = pcall(function() return IconsV2.GetIcon(key) end)
		if ok and icon then
			if type(icon) == "string" then
				res = { Image = icon }
			elseif type(icon) == "table" then
				local img = icon.Image or icon[1]
				if img then
					res = {
						Image = img,
						RectSize = icon.ImageRectSize,
						RectOffset = icon.ImageRectPosition or icon.ImageRectOffset,
					}
				end
			end
		end
	end
	iconCache[key] = res or false
	return res
end

------------------------------------------------------------------------
-- Themes (Design Tokens)
------------------------------------------------------------------------
Library.Themes = {
	Tactical = {
		Background = H("#0B0D0C"), Surface = H("#121613"), Card = H("#181E19"), CardHover = H("#212A22"),
		Border = H("#2A332B"), AccentDark = H("#4B5320"), Accent = H("#556B2F"), AccentBright = H("#6B8E23"),
		Text = H("#D8DDD2"), TextDim = H("#A3B18A"), Status = H("#30FF6A"), StatusAlt = H("#4ADE80"),
		Danger = H("#D64545"), Warning = H("#E0B341"), Info = H("#5B9BD5"),
	},
	OP = {
		Background = H("#06050C"), Surface = H("#0C0918"), Card = H("#130E24"), CardHover = H("#1D1538"),
		Border = H("#2A1F55"), AccentDark = H("#6D28D9"), Accent = H("#8B5CF6"), AccentBright = H("#C084FC"),
		Text = H("#F5F3FF"), TextDim = H("#B4A7E8"), Status = H("#00F5D4"), StatusAlt = H("#FFD60A"),
		Danger = H("#FF2E63"), Warning = H("#FFB703"), Info = H("#38BDF8"),
	},
	Desert = {
		Background = H("#14110C"), Surface = H("#1B1710"), Card = H("#241F15"), CardHover = H("#31291B"),
		Border = H("#3B3220"), AccentDark = H("#6B5A2E"), Accent = H("#8A7640"), AccentBright = H("#C2A94F"),
		Text = H("#EDE4CE"), TextDim = H("#BFAE85"), Status = H("#F2D16B"), StatusAlt = H("#E6C65A"),
		Danger = H("#D2553F"), Warning = H("#E8A33D"), Info = H("#6FA8C9"),
	},
	Stealth = {
		Background = H("#050606"), Surface = H("#0B0D0D"), Card = H("#111414"), CardHover = H("#1A1F1F"),
		Border = H("#222929"), AccentDark = H("#1F3B2E"), Accent = H("#2B5A43"), AccentBright = H("#3FAE7A"),
		Text = H("#CFE3D8"), TextDim = H("#7FA08D"), Status = H("#3DFFB0"), StatusAlt = H("#2EE6A0"),
		Danger = H("#E04B5A"), Warning = H("#E0B341"), Info = H("#4FA3D9"),
	},
}

-- 30 accent colors (name, hex)
local ACCENTS = {
	{ "OP Violet", "#A855F7" }, { "OG Gold", "#FFD60A" }, { "Neon Cyan", "#00F5D4" },
	{ "Military Olive", "#556B2F" }, { "Forest Green", "#228B22" }, { "Emerald", "#2ECC71" },
	{ "Mint", "#3EB489" }, { "Lime", "#7FDB1F" }, { "Neon Green", "#30FF6A" },
	{ "Teal", "#1ABC9C" }, { "Cyan", "#00BCD4" }, { "Sky Blue", "#3FA9F5" },
	{ "Ocean Blue", "#1E6FD9" }, { "Royal Blue", "#3F51B5" }, { "Navy", "#2C4A8A" },
	{ "Indigo", "#5C4BCF" }, { "Violet", "#8E44AD" }, { "Purple", "#9B59B6" },
	{ "Magenta", "#D63AAE" }, { "Hot Pink", "#FF4F9A" }, { "Rose", "#E84A6F" },
	{ "Crimson", "#DC143C" }, { "Red", "#D64545" }, { "Blood Red", "#A61E22" },
	{ "Orange", "#F08A24" }, { "Amber", "#FFB300" }, { "Gold", "#E0B341" },
	{ "Yellow", "#F2D16B" }, { "Sand", "#C2A94F" }, { "Desert Tan", "#BFA77A" },
	{ "Brown", "#8B5A2B" }, { "Steel", "#7F8C9A" }, { "Silver", "#B0B7BF" },
}
Library.Accents = ACCENTS

------------------------------------------------------------------------
-- Catalog data (animations / emotes) + thumbnails
------------------------------------------------------------------------
local function fetchAllAnimations(includeOffsale)
	local function fetchJson(url)
		local ok, result = pcall(function()
			return HttpService:JSONDecode(game:HttpGet(url)).data or {}
		end)
		return ok and result or {}
	end

	local animations, seen = {}, {}
	local function add(items, prefix)
		for _, item in pairs(items) do
			local id = tonumber(item.id)
			if id and id > 0 and not seen[id] then
				seen[id] = true
				table.insert(animations, {
					id = id,
					name = item.name or (prefix .. id),
					bundledItems = item.bundledItems,
				})
			end
		end
	end

	add(fetchJson("https://raw.githubusercontent.com/7yd7/sniper-Emote/refs/heads/test/AnimationSniper.json"), "Animation_")
	if includeOffsale ~= false then
		add(fetchJson("https://raw.githubusercontent.com/7yd7/sniper-Emote/refs/heads/test/AnimationSniperoffsale.json"), "Animation_Offsale_")
	end
	return animations
end

local function fetchAllEmotes()
	local ok, result = pcall(function()
		local json = game:HttpGet("https://raw.githubusercontent.com/7yd7/sniper-Emote/refs/heads/test/EmoteSniper.json")
		return HttpService:JSONDecode(json).data or {}
	end)

	local emotes = {}
	if ok and result then
		for _, item in pairs(result) do
			local id = tonumber(item.id)
			if id and id > 0 then
				table.insert(emotes, { id = id, name = item.name or ("Emote_" .. id) })
			end
		end
	end
	return emotes
end

-- صورة الرقصة
local function getEmoteImage(id)
	return "rbxthumb://type=Asset&id=" .. tostring(id) .. "&w=420&h=420"
end

-- صورة المشية (Bundle)
local function getAnimationImage(id)
	return "rbxthumb://type=BundleThumbnail&id=" .. tostring(id) .. "&w=420&h=420"
end

-- تحميل مسبق للصورة
local function preloadThumbnail(imageLabel)
	-- intentionally empty: ImageLabels load their own images; preloading hundreds caused lag
end

-- تطبيق الصورة على ImageLabel
local function setItemImage(imageLabel, data, isAnimation)
	local url = isAnimation and getAnimationImage(data.id) or getEmoteImage(data.id)
	imageLabel.Image = url
	preloadThumbnail(imageLabel)
end

------------------------------------------------------------------------
-- Animation helpers (bundle resolve / apply / emote)
------------------------------------------------------------------------
local function httpGet(url)
	local ok, res = pcall(function() return game:HttpGet(url) end)
	if ok and type(res) == "string" and #res > 0 then return res end
	local req = (typeof(request) == "function" and request) or (typeof(http_request) == "function" and http_request) or nil
	if req then
		local ok2, r = pcall(function() return req({ Url = url, Method = "GET" }) end)
		if ok2 and type(r) == "table" and r.Body and #r.Body > 0 then return r.Body end
	end
	return nil
end

local function loadAsset(id)
	for _ = 1, 2 do
		local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
		if ok and type(objs) == "table" and objs[1] then return objs[1] end
		local ok2, model = pcall(function() return InsertService:LoadAsset(id) end)
		if ok2 and model then return model end
		task.wait(0.4)
	end
	return nil
end

-- يطلع الـ ids من أي شكل لـ bundledItems (أرقام / جداول / نصوص)
local function extractItems(v, out, seen, depth)
	depth = depth or 0
	if depth > 4 or v == nil then return end
	local t = type(v)
	if t == "number" or t == "string" then
		local n = tonumber(v)
		if n and n > 0 and not seen[n] then seen[n] = true table.insert(out, { id = n }) end
	elseif t == "table" then
		local id = tonumber(v.id or v.Id or v.assetId or v.AssetId)
		local ty = v.type or v.Type
		if id then
			if (ty == nil or ty == "Asset") and not seen[id] then
				seen[id] = true
				table.insert(out, { id = id, name = v.name or v.Name })
			end
		else
			for _, c in pairs(v) do extractItems(c, out, seen, depth + 1) end
		end
	end
end

-- لو الـ JSON ما فيه bundledItems نجيبها من كتالوج روبلوكس
local function fetchBundleItems(bundleId)
	local urls = {
		"https://catalog.roblox.com/v1/bundles/" .. bundleId .. "/details",
		"https://catalog.roproxy.com/v1/bundles/" .. bundleId .. "/details",
	}
	for _, url in ipairs(urls) do
		local body = httpGet(url)
		if body then
			local ok, js = pcall(function() return HttpService:JSONDecode(body) end)
			if ok and type(js) == "table" then
				local out = {}
				extractItems(js.items or js.bundledItems, out, {})
				if #out > 0 then return out end
			end
		end
	end
	return {}
end

local function classify(text)
	text = string.lower(tostring(text or ""))
	if text:find("swimidle") or text:find("swim idle") then return "swimidle" end
	if text:find("swim") then return "swim" end
	if text:find("climb") then return "climb" end
	if text:find("jump") then return "jump" end
	if text:find("fall") then return "fall" end
	if text:find("run") then return "run" end
	if text:find("walk") then return "walk" end
	if text:find("idle") then return "idle" end
	return nil
end

local bundleCache = {}
--- bundle -> { idle = {ids}, walk = {ids}, run = ..., jump, fall, climb, swim, swimidle }, reason
local function resolveBundle(data)
	if bundleCache[data.id] then return bundleCache[data.id] end
	local items = {}
	extractItems(data.bundledItems, items, {})
	items = (function(list)
		local r = {}
		for _, it in ipairs(list) do if it.id ~= data.id then table.insert(r, it) end end
		return r
	end)(items)
	if #items == 0 then items = fetchBundleItems(data.id) end
	if #items == 0 then return {}, "no bundle items (catalog blocked?)" end

	local out, pending, loadedAny = {}, #items, false
	for _, item in ipairs(items) do
		task.spawn(function()
			local okRun = pcall(function()
				local obj = loadAsset(item.id)
				if not obj then return end
				loadedAny = true
				local anims = {}
				if obj:IsA("Animation") then table.insert(anims, obj) end
				for _, d in ipairs(obj:GetDescendants()) do
					if d:IsA("Animation") then table.insert(anims, d) end
				end
				local pname
				for _, a in ipairs(anims) do
					local slot = classify(a.Name) or classify(item.name)
					local p = a.Parent
					while p and not slot do
						slot = classify(p.Name)
						p = p.Parent
					end
					if not slot then
						if pname == nil then
							local ok, info = pcall(function() return MarketplaceService:GetProductInfo(item.id) end)
							pname = (ok and info and info.Name) or ""
						end
						slot = classify(pname)
					end
					if slot and a.AnimationId ~= "" then
						out[slot] = out[slot] or {}
						table.insert(out[slot], a.AnimationId)
					end
				end
			end)
			pending -= 1
		end)
	end
	local t0 = os.clock()
	while pending > 0 and os.clock() - t0 < 20 do task.wait(0.1) end

	if next(out) ~= nil then
		bundleCache[data.id] = out
		return out
	end
	return {}, loadedAny and "assets loaded but no animations found" or "GetObjects failed on all items"
end

local ANIM_PATHS = {
	walk = { "walk", "WalkAnim" }, run = { "run", "RunAnim" }, jump = { "jump", "JumpAnim" },
	fall = { "fall", "FallAnim" }, climb = { "climb", "ClimbAnim" },
	swim = { "swim", "Swim" }, swimidle = { "swimidle", "SwimIdle" },
}

local function applyToCharacter(char, resolved, slots)
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local animate = char:FindFirstChild("Animate") or char:WaitForChild("Animate", 5)
	if not (hum and animate) then return false end
	animate.Disabled = true
	for _, tr in ipairs(hum:GetPlayingAnimationTracks()) do
		pcall(function() tr:Stop(0) end)
	end
	local function setId(folder, name, id)
		local f = animate:FindFirstChild(folder)
		local a = f and f:FindFirstChild(name)
		if a and id then
			a.AnimationId = id
			return true
		end
		return false
	end
	local applied = {}
	for slot, ids in pairs(resolved) do
		if (slots.all or slots[slot]) and #ids > 0 then
			local ok = false
			if slot == "idle" then
				ok = setId("idle", "Animation1", ids[1])
				setId("idle", "Animation2", ids[2] or ids[1])
			elseif ANIM_PATHS[slot] then
				ok = setId(ANIM_PATHS[slot][1], ANIM_PATHS[slot][2], ids[1])
			end
			if ok then table.insert(applied, slot) end
		end
	end
	animate.Disabled = false
	return #applied > 0, applied
end

------------------------------------------------------------------------
-- Window: tween / theme / icon helpers
------------------------------------------------------------------------
--- Tracked tween (cancelled automatically on Destroy)
function Window:Tween(obj, dur, props, style, dir)
	local t = TweenService:Create(obj, TweenInfo.new(dur or 0.2, style or EASE_OUT, dir or DIR_OUT), props)
	self._tweens[t] = true
	t.Completed:Connect(function() self._tweens[t] = nil end)
	t:Play()
	return t
end

--- Apply props instantly or via tween
function Window:Set(obj, props, instant, dur, style, dir)
	if instant then
		for k, v in pairs(props) do obj[k] = v end
	else
		self:Tween(obj, dur or 0.2, props, style, dir)
	end
end

--- Bind static props to theme tokens: Paint(obj, {BackgroundColor3 = "Card"})
function Window:Paint(owner, props)
	local e = { owner = owner, props = props }
	table.insert(self._themed, e)
	for prop, token in pairs(props) do
		local c = self.Theme[token]
		if c then owner[prop] = c end
	end
	return owner
end

--- Register a state-dependent renderer, re-run (instant=true) on theme change
function Window:React(owner, fn)
	table.insert(self._reactive, { owner = owner, fn = fn })
	fn(true)
	return fn
end

function Window:_spinSeq()
	local t = self.Theme
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, t.AccentBright), ColorSequenceKeypoint.new(0.35, t.Status),
		ColorSequenceKeypoint.new(0.7, t.StatusAlt), ColorSequenceKeypoint.new(1, t.AccentBright),
	})
end

--- Turns a UIStroke into a slowly rotating gradient border
function Window:SpinStroke(st, thickness)
	if not st then return end
	st.Color = Color3.new(1, 1, 1)
	if thickness then st.Thickness = thickness end
	local g = new("UIGradient", { Parent = st })
	g.Color = self:_spinSeq()
	table.insert(self._spin, g)
	return g
end

function Window:_refreshSpin()
	for _, g in ipairs(self._spin) do
		if g.Parent then g.Color = self:_spinSeq() end
	end
end

function Window:SetTheme(theme)
	if type(theme) == "string" then theme = Library.Themes[theme] end
	if type(theme) ~= "table" then return end
	for k, v in pairs(theme) do
		if typeof(v) == "Color3" then self.Theme[k] = v end
	end
	for i = #self._themed, 1, -1 do
		local e = self._themed[i]
		if not e.owner:IsDescendantOf(self.Gui) then
			table.remove(self._themed, i)
		else
			for prop, token in pairs(e.props) do
				local c = self.Theme[token]
				if c then e.owner[prop] = c end
			end
		end
	end
	for i = #self._reactive, 1, -1 do
		local e = self._reactive[i]
		if not e.owner:IsDescendantOf(self.Gui) then
			table.remove(self._reactive, i)
		else
			pcall(e.fn, true)
		end
	end
	if self._refreshSpin then self:_refreshSpin() end
	self.ThemeChanged:Fire(self.Theme)
end

--- Derive a full theme from one accent color (Color3 or "#hex")
function Window:SetAccent(c)
	if type(c) == "string" then
		local ok, res = pcall(H, (c:gsub("^#", "")))
		if not ok then return end
		c = res
	end
	if typeof(c) ~= "Color3" then return end
	local h, s = c:ToHSV()
	local sat = math.clamp(s, 0, 1) * 0.32
	local function hsv(sv, vv) return Color3.fromHSV(h, math.clamp(sv, 0, 1), math.clamp(vv, 0, 1)) end
	self._accent = c
	self:SetTheme({
		Background = hsv(sat, 0.045), Surface = hsv(sat, 0.075), Card = hsv(sat, 0.105), CardHover = hsv(sat, 0.15),
		Border = hsv(sat * 1.1, 0.2),
		AccentDark = darken(c, 0.35), Accent = c, AccentBright = lighten(c, 0.18),
		Status = hsv(math.clamp(s * 0.9, 0.15, 0.85), 1), StatusAlt = hsv(math.clamp(s * 0.8, 0.12, 0.75), 0.95),
		Text = hsv(sat * 0.15, 0.88), TextDim = hsv(math.clamp(s * 0.35, 0.05, 0.4), 0.72),
	})
end

--- Create an icon (ImageLabel via IconsV2, or a TextLabel glyph fallback). Returns nil if no icon & no fallback.
function Window:Icon(parent, name, px, token, fallback, tint)
	local r = Library.ResolveIcon(name)
	local obj
	if r then
		obj = new("ImageLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromOffset(px, px), Image = r.Image,
			ImageRectSize = r.RectSize or Vector2.zero, ImageRectOffset = r.RectOffset or Vector2.zero,
			ScaleType = Enum.ScaleType.Fit, ImageColor3 = self.Theme.Text,
		})
	elseif fallback then
		obj = new("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromOffset(px, px), Text = fallback,
			Font = Enum.Font.GothamBold, TextSize = px, TextColor3 = self.Theme.Text,
		})
	else
		return nil
	end
	local prop = iconProp(obj)
	if typeof(tint) == "Color3" then
		obj[prop] = tint
	elseif token then
		self:Paint(obj, { [prop] = token })
	end
	obj.Parent = parent
	return obj
end

function Window:Text(parent, text, size, token, font, props)
	local l = new("TextLabel", {
		BackgroundTransparency = 1, Text = text or "", TextSize = size or 13,
		Font = font or Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, 0, 0, (size or 13) + 4),
		TextColor3 = self.Theme.Text,
	})
	if props then for k, v in pairs(props) do l[k] = v end end
	l.Parent = parent
	if token then self:Paint(l, { TextColor3 = token }) end
	return l
end

--- Position of inst relative to ref, in UI-local units (DPI-corrected)
function Window:_rel(inst, ref)
	local s = self._uiscale.Scale
	local d = inst.AbsolutePosition - ref.AbsolutePosition
	return Vector2.new(d.X / s, d.Y / s)
end

function Window:_play()
	local snd = self._sndClick
	if not snd then return end
	local now = os.clock()
	if now - (self._lastClick or 0) < 0.06 then return end -- avoid double-fire
	self._lastClick = now
	pcall(function()
		snd.TimePosition = 0
		snd:Play()
	end)
end

--- [FX 30] Skeleton / Shimmer loading pulse. Returns a stop function.
function Window:Shimmer(frame)
	frame.BackgroundTransparency = 0.1
	local t = TweenService:Create(frame, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.6 })
	self._tweens[t] = true
	t:Play()
	return function()
		t:Cancel()
		self._tweens[t] = nil
		if frame.Parent then frame.BackgroundTransparency = 0 end
	end
end

--- Text field with a lucide magnifier icon pinned at its right end.
--- returns holder, textbox, strokeObj
local function makeField(win, parent, o)
	local iconPx = o.IconSize or 14
	local holder = new("Frame", {
		AnchorPoint = o.AnchorPoint or Vector2.zero, Position = o.Position or UDim2.new(), Size = o.Size or UDim2.new(1, 0, 0, 26),
		BorderSizePixel = 0, LayoutOrder = o.LayoutOrder or 0, Parent = parent,
	})
	corner(holder, 5)
	win:Paint(holder, { BackgroundColor3 = o.Bg or "Surface" })
	local st = stroke(holder, win.Theme.Border, 1)
	win:Paint(st, { Color = "Border" })
	local ic = win:Icon(holder, "search", iconPx, "TextDim", "⌕")
	ic.AnchorPoint = Vector2.new(1, 0.5)
	ic.Position = UDim2.new(1, -8, 0.5, 0)
	local box = new("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -(16 + iconPx + 4), 1, 0),
		Font = o.Font or Enum.Font.Code, TextSize = o.TextSize or 12, TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = o.ClearOnFocus == true, Text = o.Text or "", PlaceholderText = o.Placeholder or "",
		TextTruncate = Enum.TextTruncate.AtEnd, Parent = holder,
	})
	win:Paint(box, { TextColor3 = o.TextToken or "Text", PlaceholderColor3 = "TextDim" })
	return holder, box, st
end

--- Drag tracker (mouse + touch) with guaranteed cleanup
local function trackDrag(win, onMove, onEnd, origin)
	-- origin = the InputObject that started the drag; with touch, only THAT finger is followed
	local isTouch = origin ~= nil and origin.UserInputType == Enum.UserInputType.Touch
	local conns, done = {}, false
	local stop
	stop = function()
		if done then return end
		done = true
		for _, c in ipairs(conns) do c:Disconnect() end
		win._dragStops[stop] = nil
		if onEnd then onEnd() end
	end
	win._dragStops[stop] = true
	table.insert(conns, UserInputService.InputChanged:Connect(function(i)
		if isTouch then
			if i ~= origin then return end
		elseif i.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		onMove(Vector2.new(i.Position.X, i.Position.Y))
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(i)
		if isTouch then
			if i == origin then stop() end
		elseif i.UserInputType == Enum.UserInputType.MouseButton1 then
			stop()
		end
	end))
	return stop
end

--- [FX 11] Ripple + highlight flash sweep. `host` must have ClipsDescendants = true
local function pressFx(win, host, centered)
	if not host.Parent then return end
	local s = win._uiscale.Scale
	local ap, as = host.AbsolutePosition, host.AbsoluteSize
	local x, y
	if centered then
		x, y = as.X / s / 2, as.Y / s / 2
	else
		local mouse = UserInputService:GetMouseLocation()
		x = math.clamp((mouse.X - ap.X) / s, 0, as.X / s)
		y = math.clamp((mouse.Y - ap.Y) / s, 0, as.Y / s)
	end
	local r = new("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(0, 0),
		Parent = host,
	})
	corner(r, UDim.new(1, 0))
	local d = math.max(as.X, as.Y) / s * 2.2
	win:Tween(r, 0.5, { Size = UDim2.fromOffset(d, d), BackgroundTransparency = 1 })
	task.delay(0.55, function() r:Destroy() end)
	local sweep = new("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.9, BorderSizePixel = 0,
		Size = UDim2.new(0, 26, 2, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, -30, 0.5, 0),
		Rotation = 18, Parent = host,
	})
	win:Tween(sweep, 0.45, { Position = UDim2.new(1, 30, 0.5, 0) }, EASE_QUAD)
	task.delay(0.5, function() sweep:Destroy() end)
end

------------------------------------------------------------------------
-- CreateWindow
------------------------------------------------------------------------
local HEAD_H, SIDE_W, TAB_H, TAB_GAP, SUB_H = 40, 150, 32, 3, 32

local function mountGui(gui)
	local candidates = {}
	pcall(function() if gethui then table.insert(candidates, gethui()) end end)
	table.insert(candidates, CoreGui)
	if LocalPlayer then
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then table.insert(candidates, pg) end
	end
	for _, p in ipairs(candidates) do
		local ok = pcall(function() gui.Parent = p end)
		if ok and gui.Parent == p then return true end
	end
	return false
end

function Library:CreateWindow(opts)
	opts = opts or {}
	local self = setmetatable({}, Window)
	self.Title = opts.Title or "TACTICAL OPS"
	self.Subtitle = opts.Subtitle or "SECURE // ONLINE"
	self.ToggleKey = opts.Keybind or Enum.KeyCode.RightShift
	self.ConfigFolder = opts.ConfigFolder or "TacticalUI"
	self.Maid = Maid.new()
	self.Closed = Signal.new()
	self.ThemeChanged = Signal.new()
	self.VisibilityChanged = Signal.new()
	self.Theme = table.clone(Library.Themes.Tactical)
	self.Tabs, self.Flags, self.Presets = {}, {}, {}
	self._tweens, self._themed, self._reactive, self._dragStops = {}, {}, {}, {}
	self._shortcuts, self._scConns, self._scOpen = {}, {}, false
	self._user = opts.Scale or 1
	self._dpi = 1
	self._notifOrder = 0
	self._emoteKeep, self._emoteSpeed, self._respawnReapply = true, 1, true
	self._spin, self._spinSpeed, self._spinAngle = {}, 40, 0
	self.Maid:Add(RunService.Heartbeat:Connect(function(dt)
		if not self._visible then return end
		self._spinAngle = (self._spinAngle + dt * (self._spinSpeed or 40)) % 360
		local rot = self._spinAngle
		for i = #self._spin, 1, -1 do
			local g = self._spin[i]
			if g.Parent then g.Rotation = rot else table.remove(self._spin, i) end
		end
	end))
	self._animState = {}
	self._visible = false
	self._minimized = false
	local baseSize = opts.Size or Vector2.new(586, 339)
	local minSize = opts.MinSize or Vector2.new(440, 280)
	self._baseSize = baseSize
	if opts.Theme then self:SetTheme(opts.Theme) end

	-- ScreenGui ------------------------------------------------------
	local gui = new("ScreenGui", {
		Name = "TacticalUI_" .. HttpService:GenerateGUID(false):sub(1, 6), ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true, DisplayOrder = 1000,
	})
	if not mountGui(gui) then warn("[TacticalUI] could not mount ScreenGui") end
	self.Gui = gui

	-- Sounds (open when the window opens, hover when it closes)
	self._sndClick = new("Sound", { Name = "ClickSnd", SoundId = SND_OPEN, Volume = 0.7, Parent = gui })
	self._sndOpen, self._sndClose = self._sndClick, self._sndClick
	-- every button / input in the UI plays the same sound
	local function hookClick(inst)
		if inst:IsA("GuiButton") then
			inst.MouseButton1Down:Connect(function() self:_play() end)
		elseif inst:IsA("TextBox") then
			inst.Focused:Connect(function() self:_play() end)
		end
	end
	for _, d in ipairs(gui:GetDescendants()) do hookClick(d) end
	self.Maid:Add(gui.DescendantAdded:Connect(hookClick))

	-- Root (scaled, draggable) --------------------------------------
	local root = new("Frame", {
		Name = "Root", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(baseSize.X, baseSize.Y),
		Visible = false, Parent = gui,
	})
	local uiscale = new("UIScale", { Parent = root })
	self._root, self._uiscale = root, uiscale

	local shadow = new("ImageLabel", {
		Name = "Shadow", BackgroundTransparency = 1, Image = "rbxassetid://6014261993", ImageColor3 = Color3.new(0, 0, 0),
		ImageTransparency = 1, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(49, 49, 450, 450),
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 64, 1, 64),
		ZIndex = 0, Parent = root,
	})
	local main = new("CanvasGroup", { Name = "Main", Size = FULL, BorderSizePixel = 0, GroupTransparency = 1, Parent = root })
	corner(main, 8)
	self:Paint(main, { BackgroundColor3 = "Background" })
	self._main = main

	local borderFrame = new("Frame", { Name = "Border", BackgroundTransparency = 1, Size = FULL, ZIndex = 60, Active = false, Parent = root })
	corner(borderFrame, 8)
	local borderStroke = stroke(borderFrame, Color3.new(1, 1, 1), 2, 1)
	self:SpinStroke(borderStroke)

	-- popup layer (dropdown frames float here, above the window content)
	self._popups = new("Frame", { Name = "Popups", BackgroundTransparency = 1, Size = FULL, ZIndex = 70, Active = false, Parent = root })

	-- visual state values (pop / visibility / lift)
	local pop = new("NumberValue", { Value = 0.88 })
	local vis = new("NumberValue", { Value = 0 })
	local lift = new("NumberValue", { Value = 1 })
	self._pop, self._vis, self._lift = pop, vis, lift
	local function applyScale() uiscale.Scale = self._dpi * self._user * pop.Value * lift.Value end
	local function applyVis()
		local v = vis.Value
		main.GroupTransparency = 1 - v
		shadow.ImageTransparency = 1 - 0.65 * v
		borderStroke.Transparency = 1 - v
	end
	self.Maid:Add(pop.Changed:Connect(applyScale))
	self.Maid:Add(lift.Changed:Connect(applyScale))
	self.Maid:Add(vis.Changed:Connect(applyVis))
	self.Maid:Add(pop)
	self.Maid:Add(vis)
	self.Maid:Add(lift)

	-- DPI scaling (responsive)
	local function computeDpi()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		self._dpi = math.clamp(math.min(vp.X / (baseSize.X + 40), vp.Y / (baseSize.Y + 40)), 0.5, 1)
		applyScale()
		if self._toastScale then self._toastScale.Scale = self._dpi end
		if self._dockScale then self._dockScale.Scale = self._dpi end
	end
	self._computeDpi = computeDpi
	computeDpi()
	if workspace.CurrentCamera then
		self.Maid:Add(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(computeDpi))
	end

	-- Header --------------------------------------------------------
	local header = new("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, HEAD_H), BorderSizePixel = 0, Parent = main })
	self:Paint(header, { BackgroundColor3 = "Surface" })
	local hLine = new("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BorderSizePixel = 0, Parent = header })
	self:Paint(hLine, { BackgroundColor3 = "Border" })
	local topBar = new("Frame", { Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0, ClipsDescendants = true, Parent = header })
	self:Paint(topBar, { BackgroundColor3 = "AccentDark" })
	local sweep = new("Frame", { Size = UDim2.new(0, 140, 1, 0), Position = UDim2.new(-0.3, 0, 0, 0), BorderSizePixel = 0, Parent = topBar })
	self:Paint(sweep, { BackgroundColor3 = "Status" })
	new("UIGradient", {
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }),
		Parent = sweep,
	})
	do -- scan-line sheen loop
		local t = TweenService:Create(sweep, TweenInfo.new(3.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 0.6), { Position = UDim2.new(1.1, 0, 0, 0) })
		self._tweens[t] = true
		t:Play()
	end

	local titleRow = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Parent = header })
	list(titleRow, 10, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	local logo = self:Icon(titleRow, opts.Icon or "shield", 20, "Status", "◆")
	logo.LayoutOrder = 1
	local titleL = self:Text(titleRow, string.upper(self.Title), 20, "Text", Enum.Font.Creepster, { Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, TextTruncate = Enum.TextTruncate.None })
	local badge = new("Frame", { Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BorderSizePixel = 0, LayoutOrder = 3, Parent = titleRow })
	corner(badge, 4)
	self:Paint(badge, { BackgroundColor3 = "Card" })
	local bst = stroke(badge, self.Theme.Border, 1)
	self:Paint(bst, { Color = "Border" })
	padding(badge, 8, 0, 8, 0)
	list(badge, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	local dot = new("Frame", { Size = UDim2.fromOffset(6, 6), BorderSizePixel = 0, LayoutOrder = 1, Parent = badge })
	corner(dot, UDim.new(1, 0))
	self:Paint(dot, { BackgroundColor3 = "Status" })
	do
		local t = TweenService:Create(dot, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.7 })
		self._tweens[t] = true
		t:Play()
	end
	self:Text(badge, string.upper(self.Subtitle), 11, "TextDim", Enum.Font.SpecialElite, { Size = UDim2.fromOffset(0, 12), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, TextTruncate = Enum.TextTruncate.None })

	local right = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Parent = header })
	list(right, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
	self._crumb = self:Text(right, "", 11, "TextDim", Enum.Font.Code, { Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, TextTruncate = Enum.TextTruncate.None, TextXAlignment = Enum.TextXAlignment.Right })

	local function headerBtn(iconName, fallback, order, hoverToken)
		local b = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1, LayoutOrder = order, Parent = right })
		corner(b, 6)
		self:Paint(b, { BackgroundColor3 = hoverToken or "CardHover" })
		local ic = self:Icon(b, iconName, 16, "TextDim", fallback)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.fromScale(0.5, 0.5)
		b.MouseEnter:Connect(function() self:Tween(b, 0.15, { BackgroundTransparency = 0.2 }) end)
		b.MouseLeave:Connect(function() self:Tween(b, 0.15, { BackgroundTransparency = 1 }) end)
		return b
	end
	local hideBtn = headerBtn("eye-off", "–", 2)
	local settingsBtn = headerBtn("settings", "⚙", 3)
	local closeBtn = headerBtn("x", "×", 4, "Danger")
	hideBtn.MouseButton1Click:Connect(function() self:Hide() end)
	settingsBtn.MouseButton1Click:Connect(function() self:ToggleSettings() end)
	closeBtn.MouseButton1Click:Connect(function() self:Destroy() end)

	-- Sidebar -------------------------------------------------------
	local side = new("Frame", { Name = "Sidebar", Position = UDim2.fromOffset(0, HEAD_H), Size = UDim2.new(0, SIDE_W, 1, -HEAD_H), BorderSizePixel = 0, Parent = main })
	self:Paint(side, { BackgroundColor3 = "Surface" })
	local sLine = new("Frame", { Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0), BorderSizePixel = 0, Parent = side })
	self:Paint(sLine, { BackgroundColor3 = "Border" })
	local sideScroll = new("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, -1, 1, -52), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 0, Parent = side,
	})
	local tabHolder = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = sideScroll })
	list(tabHolder, TAB_GAP)
	local pill = new("Frame", { Name = "Pill", Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, TAB_H), BorderSizePixel = 0, BackgroundTransparency = 1, ZIndex = 0, Parent = sideScroll })
	corner(pill, 6)
	self:Paint(pill, { BackgroundColor3 = "AccentDark" })
	local pillBar = new("Frame", { Size = UDim2.new(0, 3, 0.6, 0), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), BorderSizePixel = 0, Parent = pill })
	corner(pillBar, 2)
	self:Paint(pillBar, { BackgroundColor3 = "Status" })
	self._tabHolder, self._pill, self._pillBar = tabHolder, pill, pillBar

	local footer = new("Frame", { Position = UDim2.new(0, 0, 1, -52), Size = UDim2.new(1, -1, 0, 52), BackgroundTransparency = 1, Parent = side })
	local fLine = new("Frame", { Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, Parent = footer })
	self:Paint(fLine, { BackgroundColor3 = "Border" })
	local opName = LocalPlayer and LocalPlayer.DisplayName or "OPERATOR"
	self:Text(footer, "OPERATOR", 9, "TextDim", Enum.Font.Code, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 12) })
	self:Text(footer, string.upper(opName), 12, "Text", Enum.Font.GothamBold, { Position = UDim2.fromOffset(14, 24), Size = UDim2.new(1, -28, 0, 16) })

	-- Pages area ----------------------------------------------------
	local pages = new("Frame", { Name = "Pages", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(SIDE_W, HEAD_H), Size = UDim2.new(1, -SIDE_W, 1, -HEAD_H), Parent = main })
	self._pages = pages
	self._bgTrans = 0.5
	self._bgImage = new("ImageLabel", {
		Name = "BgImage", BackgroundTransparency = 1, Size = FULL, ZIndex = 0, Active = false, Visible = false,
		ScaleType = Enum.ScaleType.Crop, Image = "", ImageTransparency = 0.5, Parent = pages,
	})

	-- Resize grip ---------------------------------------------------
	local grip = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -2, 1, -2), Size = UDim2.fromOffset(18, 18), ZIndex = 55, Parent = main })
	local gi = self:Icon(grip, "move-diagonal-2", 12, "TextDim", "◢")
	gi.AnchorPoint = Vector2.new(0.5, 0.5)
	gi.Position = UDim2.fromScale(0.5, 0.5)
	self._grip = grip

	-- [FX 4] Drag with tilt + micro-scale lift ------------------------
	header.InputBegan:Connect(function(input)
		if not isPointer(input) or self._dragging then return end
		self._dragging = true
		local start = Vector2.new(input.Position.X, input.Position.Y)
		local startPos = root.Position
		local lastX = start.X
		self:Tween(lift, 0.18, { Value = 1.015 })
		trackDrag(self, function(p)
			local d = p - start
			root.Position = startPos + UDim2.fromOffset(d.X, d.Y)
			local vel = p.X - lastX
			lastX = p.X
			local target = math.clamp(vel * 0.35, -2.5, 2.5)
			root.Rotation = root.Rotation + (target - root.Rotation) * 0.3
		end, function()
			self._dragging = false
			self:Tween(lift, 0.25, { Value = 1 }, EASE_BACK)
			self:Tween(root, 0.35, { Rotation = 0 }, EASE_BACK)
		end, input)
	end)

	-- Resize ---------------------------------------------------------
	grip.InputBegan:Connect(function(input)
		if not isPointer(input) or self._minimized then return end
		local start = Vector2.new(input.Position.X, input.Position.Y)
		local base = Vector2.new(root.Size.X.Offset, root.Size.Y.Offset)
		local startPos = root.Position
		local s = uiscale.Scale
		trackDrag(self, function(p)
			local d = (p - start) / s
			local ns = Vector2.new(math.max(minSize.X, base.X + d.X), math.max(minSize.Y, base.Y + d.Y))
			local real = ns - base
			root.Size = UDim2.fromOffset(ns.X, ns.Y)
			root.Position = startPos + UDim2.fromOffset(real.X * s / 2, real.Y * s / 2)
		end, nil, input)
	end)

	-- Toggle keybind + shortcut keys (work even while the window is hidden)
	self.Maid:Add(UserInputService.InputBegan:Connect(function(input, gp)
		if gp or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if self._capturing then return end
		if input.KeyCode == self.ToggleKey then
			self:Toggle()
			return
		end
		for _, e in ipairs(self._shortcuts) do
			if e.key and e.key == input.KeyCode then
				if e.kind == "button" then e.api:Press() else e.api:Toggle() end
			end
		end
	end))

	-- Toast holder (bottom-right) -----------------------------------
	local toasts = new("Frame", {
		Name = "Toasts", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.fromOffset(400, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 150, Parent = gui,
	})
	self._toastScale = new("UIScale", { Scale = self._dpi, Parent = toasts })
	list(toasts, 10, Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom)
	self._toasts = toasts

	-- Dock: OPEN + KEYS buttons (top-right, under the Roblox button) --
	local dock = new("Frame", {
		Name = "Dock", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 52),
		Size = UDim2.fromOffset(340, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 140, Parent = gui,
	})
	self._dock = dock
	self._dockScale = new("UIScale", { Scale = self._dpi, Parent = dock })
	list(dock, 8, Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Right)
	local dockRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 1, Parent = dock })
	list(dockRow, 8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)

	local function dockBtn(text, iconName, fallback, order)
		local b = new("TextButton", {
			Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X,
			BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = order, Parent = dockRow,
		})
		corner(b, 8) -- soft square corners (not a circle)
		self:Paint(b, { BackgroundColor3 = "Surface" })
		local st = stroke(b, self.Theme.AccentDark, 1.5)
		self:Paint(st, { Color = "AccentDark" })
		padding(b, 12, 0, 12, 0)
		local inner = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Parent = b })
		list(inner, 8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
		local ic = self:Icon(inner, iconName, 16, "Status", fallback)
		ic.LayoutOrder = 1
		self:Text(inner, text, 11, "Text", Enum.Font.GothamBold, { Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, TextTruncate = Enum.TextTruncate.None })
		b.MouseEnter:Connect(function()
			self:Tween(b, 0.15, { BackgroundColor3 = self.Theme.CardHover })
			self:Tween(st, 0.15, { Color = self.Theme.AccentBright })
		end)
		b.MouseLeave:Connect(function()
			self:Tween(b, 0.2, { BackgroundColor3 = self.Theme.Surface })
			self:Tween(st, 0.2, { Color = self.Theme.AccentDark })
		end)
		b.MouseButton1Click:Connect(function() pressFx(self, b, true) end)
		return b
	end
	local keysBtn = dockBtn("KEYS", "keyboard", "⌨", 1)
	local openBtn = dockBtn("OPEN", "panel-top-open", "▣", 2)
	openBtn.MouseButton1Click:Connect(function() self:Show() end)
	keysBtn.MouseButton1Click:Connect(function() self:ToggleShortcuts() end)

	-- Shortcuts panel (drops under the dock buttons)
	local panel = new("CanvasGroup", { Name = "Shortcuts", Size = UDim2.new(1, 0, 0, 380), BorderSizePixel = 0, GroupTransparency = 1, Visible = false, LayoutOrder = 2, Parent = dock })
	corner(panel, 10)
	self:Paint(panel, { BackgroundColor3 = "Surface" })
	local pst = stroke(panel, self.Theme.AccentDark, 1.5)
	self:Paint(pst, { Color = "AccentDark" })
	self._scPanel = panel
	self._scScale = new("UIScale", { Parent = panel })
	local pHead = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38), Parent = panel })
	self:Text(pHead, "SHORTCUTS", 12, "Text", Enum.Font.GothamBold, { Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 0, 16) })
	self:Text(pHead, "type a key per item • works while the window is hidden", 9, "TextDim", Enum.Font.Code, { Position = UDim2.fromOffset(12, 22), Size = UDim2.new(1, -24, 0, 12) })
	local pLine = new("Frame", { Position = UDim2.fromOffset(0, 37), Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, Parent = panel })
	self:Paint(pLine, { BackgroundColor3 = "Border" })
	local pList = new("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 1, -38),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollingEnabled = true, Parent = panel,
	})
	self:Paint(pList, { ScrollBarImageColor3 = "Accent" })
	list(pList, 6)
	padding(pList, 8, 8, 10, 10)
	self._scList = pList

	-- re-apply the chosen walk animation after respawn
	if LocalPlayer then
		self.Maid:Add(LocalPlayer.CharacterAdded:Connect(function(char)
			if self._respawnReapply == false then return end
			local state = self._animState
			if state and next(state) ~= nil then
				task.wait(0.6)
				pcall(applyToCharacter, char, state, { all = true })
				task.wait(1.2) -- second pass in case the game reset the Animate script
				pcall(applyToCharacter, char, state, { all = true })
			end
		end))
	end

	table.insert(Library.Windows, self)
	self:_buildSettings()
	self:Show(true)
	return self
end

------------------------------------------------------------------------
-- Window visibility / minimize / destroy
------------------------------------------------------------------------
--- [FX 1] Open: scale + fade pop (plays open.wav, hides the dock)
function Window:Show(silent)
	if self._destroyed then return end
	self._visible = true
	self._root.Visible = true
	self._pop.Value = 0.88
	self:Tween(self._pop, 0.4, { Value = 1 }, EASE_BACK)
	self:Tween(self._vis, 0.28, { Value = 1 }, EASE_QUAD)
	if self._dock then self._dock.Visible = false end
	self:ToggleShortcuts(false, true)
	if not silent then self:_play(self._sndOpen) end
	self.VisibilityChanged:Fire(true)
end

--- [FX 2] Close: shrink + fade out (plays hover.wav, shows the dock)
function Window:Hide(cb, noDock)
	self._visible = false
	self:Tween(self._pop, 0.22, { Value = 0.9 }, EASE_QUAD, DIR_IN)
	self:Tween(self._vis, 0.22, { Value = 0 }, EASE_QUAD, DIR_IN)
	if not noDock then self:_play(self._sndClose) end
	task.delay(0.24, function()
		if not self._visible and self._root.Parent then
			self._root.Visible = false
			if not noDock and not self._destroyed and self._dock then self._dock.Visible = true end
		end
		if cb then cb() end
	end)
	self.VisibilityChanged:Fire(false)
end

function Window:Toggle()
	if self._visible then self:Hide() else self:Show() end
end

function Window:SetToggleKey(key) self.ToggleKey = key end

--- Background image behind the buttons (empty id clears it)
function Window:SetBackgroundImage(id)
	local bg = self._bgImage
	if not bg then return end
	id = tostring(id or ""):gsub("%s", "")
	if id == "" then
		bg.Image, bg.Visible = "", false
		return true
	end
	if id:match("^%d+$") then id = "rbxassetid://" .. id end
	bg.Image = id
	bg.ImageTransparency = self._bgTrans
	bg.Visible = true
	return true
end

function Window:SetBackgroundTransparency(t)
	self._bgTrans = math.clamp(tonumber(t) or 0.5, 0, 1)
	if self._bgImage then self._bgImage.ImageTransparency = self._bgTrans end
end
function Window:SetScale(n) self._user = math.clamp(n, 0.4, 2); self._computeDpi() end

--- Shortcuts panel open / close
function Window:ToggleShortcuts(force, instant)
	local p, sc = self._scPanel, self._scScale
	if not p then return end
	local open = force
	if open == nil then open = not self._scOpen end
	if open == self._scOpen and not instant then return end
	self._scOpen = open
	if open then
		p.Visible = true
		if instant then
			p.GroupTransparency = 0
			sc.Scale = 1
		else
			p.GroupTransparency = 1
			sc.Scale = 0.92
			self:Tween(p, 0.25, { GroupTransparency = 0 })
			self:Tween(sc, 0.35, { Scale = 1 }, EASE_BACK)
		end
	else
		if instant then
			p.Visible = false
			p.GroupTransparency = 1
		else
			self:Tween(p, 0.18, { GroupTransparency = 1 })
			self:Tween(sc, 0.18, { Scale = 0.94 }, EASE_QUAD, DIR_IN)
			task.delay(0.2, function() if not self._scOpen and p.Parent then p.Visible = false end end)
		end
	end
end

--- [FX 3] Minimize / restore smooth collapse (top edge stays fixed)
function Window:ToggleMinimize()
	local root, s = self._root, self._uiscale.Scale
	local w = root.Size.X.Offset
	if not self._minimized then
		self._fullH = root.Size.Y.Offset
		self._minimized = true
		self._grip.Visible = false
		local dh = HEAD_H - self._fullH
		self:Tween(root, 0.35, { Size = UDim2.fromOffset(w, HEAD_H), Position = root.Position + UDim2.fromOffset(0, dh * s / 2) })
	else
		self._minimized = false
		local dh = self._fullH - HEAD_H
		self:Tween(root, 0.4, { Size = UDim2.fromOffset(w, self._fullH), Position = root.Position + UDim2.fromOffset(0, dh * s / 2) }, EASE_BACK)
		task.delay(0.4, function() if not self._destroyed then self._grip.Visible = true end end)
	end
end
Window.Minimize = function(self) if not self._minimized then self:ToggleMinimize() end end
Window.Restore = function(self) if self._minimized then self:ToggleMinimize() end end

function Window:Destroy()
	if self._destroyed then return end
	self._destroyed = true
	if self._dock then self._dock.Visible = false end
	self:Hide(function()
		for t in pairs(self._tweens) do pcall(function() t:Cancel() end) end
		for stop in pairs(table.clone(self._dragStops)) do pcall(stop) end
		self.Maid:Clean()
		if self.Gui then self.Gui:Destroy() end
		local i = table.find(Library.Windows, self)
		if i then table.remove(Library.Windows, i) end
		self.Closed:Fire()
		self.Closed:Destroy()
		self.ThemeChanged:Destroy()
		self.VisibilityChanged:Destroy()
	end, true)
end

------------------------------------------------------------------------
-- Shortcuts registry (buttons / toggles -> panel rows + hotkeys)
------------------------------------------------------------------------
function Window:_queueShortcuts()
	if self._scQueued then return end
	self._scQueued = true
	task.defer(function()
		self._scQueued = false
		if not self._destroyed then self:_rebuildShortcuts() end
	end)
end

function Window:_addShortcut(title, kind, api, defKey)
	if type(defKey) == "string" then defKey = keyFromChar(defKey) end
	local e = { title = title, kind = kind, api = api, key = defKey }
	table.insert(self._shortcuts, e)
	local flag = "shortcut:" .. title
	if not self.Flags[flag] then
		self.Flags[flag] = {
			Get = function() return e.key and e.key.Name or "None" end,
			Set = function(v)
				e.key = keyFromChar(v)
				self:_queueShortcuts()
			end,
		}
	end
	self:_queueShortcuts()
	return e
end

function Window:_removeShortcut(e)
	local i = table.find(self._shortcuts, e)
	if i then table.remove(self._shortcuts, i) end
	self:_queueShortcuts()
end

function Window:_rebuildShortcuts()
	local scroll = self._scList
	if not scroll or not scroll.Parent then return end
	for _, ch in ipairs(scroll:GetChildren()) do
		if ch:IsA("GuiObject") then ch:Destroy() end
	end
	for _, c in ipairs(self._scConns) do c:Disconnect() end
	self._scConns = {}

	if #self._shortcuts == 0 then
		self:Text(scroll, "No buttons registered yet.", 11, "TextDim", Enum.Font.Code, { Size = UDim2.new(1, 0, 0, 20) })
		return
	end

	for i, e in ipairs(self._shortcuts) do
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 38), BorderSizePixel = 0, LayoutOrder = i, Parent = scroll })
		corner(row, 6)
		self:Paint(row, { BackgroundColor3 = "Card" })
		local rst = stroke(row, self.Theme.Border, 1)
		self:Paint(rst, { Color = "Border" })
		self:Text(row, e.title, 12, "Text", Enum.Font.GothamMedium, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -160, 1, 0) })

		-- key letter field (magnifier icon at the right end)
		local _, box = makeField(self, row, {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(64, 26),
			Text = charFromKey(e.key), Placeholder = "key", IconSize = 12, TextToken = "Status",
		})
		box.FocusLost:Connect(function()
			local k = keyFromChar(box.Text)
			e.key = k
			box.Text = charFromKey(k)
		end)

		if e.kind == "button" then
			local b = new("TextButton", {
				AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -80, 0.5, 0), Size = UDim2.fromOffset(62, 26),
				BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 10, Text = "PRESS", ClipsDescendants = true, Parent = row,
			})
			corner(b, 5)
			self:Paint(b, { BackgroundColor3 = "AccentDark", TextColor3 = "Text" })
			local bst = stroke(b, self.Theme.AccentBright, 1)
			self:Paint(bst, { Color = "AccentBright" })
			b.MouseEnter:Connect(function() self:Tween(b, 0.15, { BackgroundColor3 = lighten(self.Theme.AccentDark, 0.12) }) end)
			b.MouseLeave:Connect(function() self:Tween(b, 0.2, { BackgroundColor3 = self.Theme.AccentDark }) end)
			b.MouseButton1Click:Connect(function()
				pressFx(self, b)
				e.api:Press()
			end)
		else
			local track = new("TextButton", {
				Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -80, 0.5, 0),
				Size = UDim2.fromOffset(40, 20), BorderSizePixel = 0, Parent = row,
			})
			corner(track, 10)
			local tst = stroke(track, self.Theme.Border, 1)
			local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, 10, 0.5, 0), BorderSizePixel = 0, Parent = track })
			corner(knob, 7)
			local function render(instant)
				local s = e.api:Get()
				self:Set(track, { BackgroundColor3 = s and self.Theme.AccentBright or self.Theme.Surface }, instant, 0.22)
				self:Set(tst, { Color = s and self.Theme.Status or self.Theme.Border }, instant, 0.22)
				self:Set(knob, { Position = UDim2.new(0, s and 30 or 10, 0.5, 0), BackgroundColor3 = s and self.Theme.Text or self.Theme.TextDim }, instant, 0.3, EASE_BACK)
			end
			self:React(track, render)
			table.insert(self._scConns, e.api.Changed:Connect(function() render(false) end))
			track.MouseButton1Click:Connect(function() e.api:Toggle() end)
		end
	end
end

------------------------------------------------------------------------
-- Pages / Tabs / Sub-Tabs
------------------------------------------------------------------------
local function newPage(win, parent)
	local holder = new("CanvasGroup", { Name = "Page", BackgroundTransparency = 1, Size = FULL, Visible = false, Parent = parent })
	local scroll = new("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Size = FULL, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollingEnabled = true, Parent = holder,
	})
	win:Paint(scroll, { ScrollBarImageColor3 = "Accent" })
	list(scroll, 8)
	padding(scroll, 12, 12, 14, 14)
	return holder, scroll
end

--- [FX 5][FX 6] Slide-in + cross-fade page swap
function Window:_swap(newH, oldH, dx, instant)
	self._swapId = (self._swapId or 0) + 1
	local id = self._swapId
	if oldH and oldH ~= newH then
		oldH:SetAttribute("Tok", id)
		if instant then
			oldH.Visible = false
		else
			self:Tween(oldH, 0.16, { GroupTransparency = 1, Position = UDim2.fromOffset(-dx * 0.5, 0) }, EASE_QUAD, DIR_IN)
			task.delay(0.17, function()
				if oldH.Parent and oldH:GetAttribute("Tok") == id then oldH.Visible = false end
			end)
		end
	end
	newH:SetAttribute("Tok", id)
	newH.Visible = true
	if instant then
		newH.GroupTransparency = 0
		newH.Position = UDim2.new()
	else
		newH.GroupTransparency = 1
		newH.Position = UDim2.fromOffset(dx, 0)
		self:Tween(newH, 0.32, { GroupTransparency = 0, Position = UDim2.new() })
	end
end

function Window:_makeTab(o, hidden)
	o = type(o) == "string" and { Title = o } or o or {}
	local tab = setmetatable({
		_win = self, Title = o.Title or o.Name or "Tab", Order = hidden and 999 or (#self.Tabs + 1),
		_reg = {}, _subs = {}, _active = false, Hidden = hidden,
	}, Tab)

	if not hidden then
		table.insert(self.Tabs, tab)
		local btn = new("TextButton", { Name = "Tab", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, TAB_H), LayoutOrder = tab.Order, Parent = self._tabHolder })
		corner(btn, 6)
		self:Paint(btn, { BackgroundColor3 = "CardHover" })
		local row = new("Frame", { BackgroundTransparency = 1, Size = FULL, Parent = btn })
		padding(row, 12, 0, 8, 0)
		list(row, 10, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
		local icon = self:Icon(row, o.Icon or "circle", 18, nil, "•")
		icon.LayoutOrder = 1
		local iscale = new("UIScale", { Parent = icon })
		local label = self:Text(row, string.upper(tab.Title), 12, nil, Enum.Font.GothamBold, { Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, TextTruncate = Enum.TextTruncate.None })
		local badge = new("TextLabel", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X,
			BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 10, Text = tostring(o.Badge or ""), Visible = o.Badge ~= nil, Parent = btn,
		})
		corner(badge, 8)
		padding(badge, 6, 0, 6, 0)
		self:Paint(badge, { BackgroundColor3 = "Accent", TextColor3 = "Text" })
		tab._badge = badge

		self:React(btn, function(instant)
			local a = tab._active
			self:Set(icon, { [iconProp(icon)] = a and self.Theme.Status or self.Theme.TextDim }, instant, 0.2)
			self:Set(label, { TextColor3 = a and self.Theme.Text or self.Theme.TextDim }, instant, 0.2)
		end)
		tab._render = function(instant)
			local a = tab._active
			self:Set(icon, { [iconProp(icon)] = a and self.Theme.Status or self.Theme.TextDim }, instant, 0.2)
			self:Set(label, { TextColor3 = a and self.Theme.Text or self.Theme.TextDim }, instant, 0.2)
		end

		-- [FX 8] icon hover bounce
		btn.MouseEnter:Connect(function()
			self:Tween(iscale, 0.25, { Scale = 1.28 }, EASE_BACK)
			if not tab._active then self:Tween(btn, 0.15, { BackgroundTransparency = 0.6 }) end
		end)
		btn.MouseLeave:Connect(function()
			self:Tween(iscale, 0.3, { Scale = 1 }, EASE_BACK)
			self:Tween(btn, 0.15, { BackgroundTransparency = 1 })
		end)
		btn.MouseButton1Click:Connect(function() self:SelectTab(tab) end)
	else
		tab._render = function() end
	end

	-- page holder
	local holder = new("CanvasGroup", { Name = "TabPage_" .. tab.Title, BackgroundTransparency = 1, Size = FULL, Visible = false, Parent = self._pages })
	local subBar = new("ScrollingFrame", {
		Name = "SubBar", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, SUB_H), Visible = false,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X, Parent = holder,
	})
	local subRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Parent = subBar })
	padding(subRow, 10, 0, 10, 0)
	list(subRow, 2, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	local subLine = new("Frame", { Position = UDim2.fromOffset(0, SUB_H - 1), Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, Visible = false, Parent = holder })
	self:Paint(subLine, { BackgroundColor3 = "Border" })
	local subInd = new("Frame", { Name = "Indicator", Size = UDim2.fromOffset(0, 2), Position = UDim2.fromOffset(0, SUB_H - 2), BorderSizePixel = 0, ZIndex = 3, Parent = subBar })
	self:Paint(subInd, { BackgroundColor3 = "Status" })
	local body = new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = FULL, Parent = holder })
	tab._holder, tab._subBar, tab._subRow, tab._subLine, tab._subInd, tab._body = holder, subBar, subRow, subLine, subInd, body
	tab._rootHolder, tab._container = newPage(self, body)
	tab._rootHolder.Visible = true

	if not hidden and o.Order == nil and #self.Tabs == 1 then self:SelectTab(tab, true) end
	return tab
end

function Window:AddTab(o)
	return self:_makeTab(o, false)
end

function Window:SelectTab(tab, instant)
	if self._activeTab == tab then return end
	local old = self._activeTab
	self._activeTab = tab
	local dir = (old and old.Order > tab.Order) and -1 or 1
	self:_swap(tab._holder, old and old._holder, 26 * dir, instant or old == nil)
	for _, t in ipairs(self.Tabs) do
		t._active = (t == tab)
		t._render(false)
	end
	-- [FX 7] pill glide
	if tab.Hidden then
		self:Tween(self._pill, 0.2, { BackgroundTransparency = 1 })
	else
		local y = 8 + (tab.Order - 1) * (TAB_H + TAB_GAP)
		if instant or old == nil then
			self._pill.Position = UDim2.fromOffset(8, y)
			self._pill.BackgroundTransparency = 0.55
		else
			self:Tween(self._pill, 0.38, { Position = UDim2.fromOffset(8, y), BackgroundTransparency = 0.55 }, EASE_BACK)
		end
	end
	self._crumb.Text = "// " .. string.upper(tab.Title)
end

--- Header settings button: open / close the settings page
function Window:ToggleSettings()
	local st = self._settings
	if not st then return end
	if self._activeTab == st then
		local back = self._prevTab or self.Tabs[1]
		if back then self:SelectTab(back) end
	else
		self._prevTab = self._activeTab
		self:SelectTab(st)
	end
end

function Tab:SetBadge(text)
	if not self._badge then return end
	self._badge.Visible = text ~= nil
	self._badge.Text = tostring(text or "")
end

--- Sub-tab strip: attached flush to the top edge of the tab frame, no outer wrapper box
function Tab:AddSubTab(o)
	o = type(o) == "string" and { Title = o } or o or {}
	local win = self._win
	if not self._hasSubs then
		self._hasSubs = true
		self._subBar.Visible = true
		self._subLine.Visible = true
		self._body.Position = UDim2.fromOffset(0, SUB_H)
		self._body.Size = UDim2.new(1, 0, 1, -SUB_H)
		self._rootHolder.Visible = false -- tab root page is replaced by the sub-pages
	end
	local sub = setmetatable({ _win = win, _tab = self, Title = o.Title or o.Name or "Sub", _reg = {}, _active = false }, SubTab)
	table.insert(self._subs, sub)

	local btn = new("TextButton", {
		Name = "SubTab", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, -2),
		AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = #self._subs, Parent = self._subRow,
	})
	local inner = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Parent = btn })
	padding(inner, 12, 0, 12, 0)
	list(inner, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local icon = o.Icon and win:Icon(inner, o.Icon, 15, nil, nil, o.IconColor)
	if icon then icon.LayoutOrder = 1 end
	local label = win:Text(inner, string.upper(sub.Title), 11, nil, Enum.Font.GothamBold, { Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, TextTruncate = Enum.TextTruncate.None })

	local hovering = false
	local function render(instant)
		local c = sub._active and win.Theme.Text or (hovering and win.Theme.TextDim:Lerp(win.Theme.Text, 0.5) or win.Theme.TextDim)
		win:Set(label, { TextColor3 = c }, instant, 0.15)
		if icon and typeof(o.IconColor) ~= "Color3" then
			win:Set(icon, { [iconProp(icon)] = sub._active and win.Theme.Status or win.Theme.TextDim }, instant, 0.15)
		end
	end
	win:React(btn, render)
	sub._render = render
	btn.MouseEnter:Connect(function() hovering = true; render(false) end)
	btn.MouseLeave:Connect(function() hovering = false; render(false) end)
	btn.MouseButton1Click:Connect(function() self:SelectSubTab(sub) end)
	sub._btn = btn

	sub._holder, sub._container = newPage(win, self._body)
	-- keep indicator snapped under the active button after layout changes
	local function snap()
		if self._activeSub == sub and btn.AbsoluteSize.X > 0 then
			local p = win:_rel(btn, self._subRow)
			self._subInd.Position = UDim2.fromOffset(p.X, SUB_H - 2)
			self._subInd.Size = UDim2.fromOffset(btn.AbsoluteSize.X / win._uiscale.Scale, 2)
		end
	end
	btn:GetPropertyChangedSignal("AbsoluteSize"):Connect(snap)
	btn:GetPropertyChangedSignal("AbsolutePosition"):Connect(snap)
	sub._snap = snap

	if #self._subs == 1 then self:SelectSubTab(sub, true) end
	return sub
end

function Tab:SelectSubTab(sub, instant)
	if self._activeSub == sub then return end
	local win = self._win
	local old = self._activeSub
	self._activeSub = sub
	local dir = 1
	if old then dir = (table.find(self._subs, old) or 0) > (table.find(self._subs, sub) or 0) and -1 or 1 end
	win:_swap(sub._holder, old and old._holder, 22 * dir, instant or old == nil)
	for _, s in ipairs(self._subs) do
		s._active = (s == sub)
		s._render(false)
	end
	task.defer(function()
		local btn = sub._btn
		if not btn.Parent then return end
		local p = win:_rel(btn, self._subRow)
		local props = { Position = UDim2.fromOffset(p.X, SUB_H - 2), Size = UDim2.fromOffset(btn.AbsoluteSize.X / win._uiscale.Scale, 2) }
		if instant or old == nil then
			self._subInd.Position, self._subInd.Size = props.Position, props.Size
		else
			win:Tween(self._subInd, 0.35, props, EASE_BACK)
		end
	end)
end

------------------------------------------------------------------------
-- Controls (shared by Tab / SubTab / Section)
------------------------------------------------------------------------
local ELEM_H = 38

local function nextOrder(self)
	self._order = (self._order or 0) + 1
	return self._order
end

local function newElement(self, height, searchText, class)
	local win = self._win
	local f = new(class or "Frame", { Name = "Element", Size = UDim2.new(1, 0, 0, height or ELEM_H), BorderSizePixel = 0, LayoutOrder = nextOrder(self) })
	if f:IsA("TextButton") then
		f.Text = ""
		f.AutoButtonColor = false
	end
	f.Parent = self._container
	corner(f, 6)
	local st = stroke(f, win.Theme.Border, 1)
	win:Paint(f, { BackgroundColor3 = "Card" })
	win:Paint(st, { Color = "Border" })
	if searchText and self._reg then
		table.insert(self._reg, { frame = f, text = string.lower(tostring(searchText)) })
	end
	return f, st
end

local function registerFlag(win, o, getter, setter)
	if o.Flag then win.Flags[o.Flag] = { Get = getter, Set = setter } end
end

-- Button -------------------------------------------------------------
--- AddButton{ Title/Text/Name, Icon, IconColor, IconPosition="Left"|"Right", Style="default"|"primary"|"danger", Callback, Key, Shortcut=false }
function Controls:AddButton(o)
	o = type(o) == "string" and { Title = o } or o or {}
	local win = self._win
	local text = o.Title or o.Text or o.Name or ""
	local style = string.lower(o.Style or "default")
	local baseToken = style == "primary" and "AccentDark" or (style == "danger" and "Danger" or "Card")
	local btn, st = newElement(self, o.Height or ELEM_H, text, "TextButton")
	btn.ClipsDescendants = true
	win:Paint(btn, { BackgroundColor3 = baseToken })
	local scale = new("UIScale", { Parent = btn })
	local content = new("Frame", { BackgroundTransparency = 1, Size = FULL, Parent = btn })
	list(content, 8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)

	local api = { Frame = btn, Callback = o.Callback }
	local icon, label
	local function build()
		if icon then icon:Destroy() icon = nil end
		if label then label:Destroy() label = nil end
		icon = o.Icon and win:Icon(content, o.Icon, 18, "Text", nil, o.IconColor)
		if icon then icon.LayoutOrder = (o.IconPosition == "Right") and 3 or 1 end
		if text ~= "" then
			label = win:Text(content, text, 13, "Text", Enum.Font.GothamBold, { Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, TextTruncate = Enum.TextTruncate.None })
		end
	end
	build()

	local hover = false
	-- [FX 9] hover luminance + subtle scale
	btn.MouseEnter:Connect(function()
		hover = true
		win:Tween(btn, 0.15, { BackgroundColor3 = lighten(win.Theme[baseToken], 0.1) })
		win:Tween(st, 0.15, { Color = win.Theme.AccentBright })
		win:Tween(scale, 0.18, { Scale = 1.015 })
	end)
	btn.MouseLeave:Connect(function()
		hover = false
		win:Tween(btn, 0.2, { BackgroundColor3 = win.Theme[baseToken] })
		win:Tween(st, 0.2, { Color = win.Theme.Border })
		win:Tween(scale, 0.2, { Scale = 1 })
	end)
	-- [FX 10] press squash
	btn.MouseButton1Down:Connect(function() win:Tween(scale, 0.08, { Scale = 0.95 }, EASE_QUAD) end)
	btn.MouseButton1Up:Connect(function() win:Tween(scale, 0.3, { Scale = hover and 1.015 or 1 }, EASE_BACK) end)
	btn.MouseButton1Click:Connect(function()
		pressFx(win, btn) -- [FX 11]
		task.spawn(safe, api.Callback)
	end)

	--- Programmatic press (used by shortcuts panel / hotkeys, works while the window is hidden)
	function api:Press()
		win:Tween(scale, 0.08, { Scale = 0.95 }, EASE_QUAD)
		task.delay(0.08, function()
			if btn.Parent then win:Tween(scale, 0.3, { Scale = hover and 1.015 or 1 }, EASE_BACK) end
		end)
		pressFx(win, btn, true)
		task.spawn(safe, api.Callback)
	end
	function api:SetText(t) text = t build() end
	function api:SetIcon(i) o.Icon = i build() end
	function api:SetCallback(fn) self.Callback = fn end

	local sc
	if o.Shortcut ~= false then
		local stitle = text ~= "" and text or (o.Icon and tostring(o.Icon))
		if stitle then sc = win:_addShortcut(stitle, "button", api, o.Key) end
	end
	function api:Destroy()
		if sc then win:_removeShortcut(sc) end
		btn:Destroy()
	end
	return api
end

-- Toggle -------------------------------------------------------------
function Controls:AddToggle(o)
	o = o or {}
	local win = self._win
	local title = o.Title or o.Name or "Toggle"
	local f = newElement(self, ELEM_H, title, "TextButton")
	win:Text(f, title, 13, "Text", Enum.Font.GothamMedium, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -70, 1, 0) })
	local track = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(40, 20), BorderSizePixel = 0, Parent = f })
	corner(track, 10)
	local tst = stroke(track, win.Theme.Border, 1)
	local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, 10, 0.5, 0), BorderSizePixel = 0, Parent = track })
	corner(knob, 7)
	local state = o.Default == true
	local api = { Frame = f, Changed = Signal.new() }

	win:React(f, function(instant)
		-- [FX 13] track color morph
		win:Set(track, { BackgroundColor3 = state and win.Theme.AccentBright or win.Theme.Surface }, instant, 0.22)
		win:Set(tst, { Color = state and win.Theme.Status or win.Theme.Border }, instant, 0.22)
		-- [FX 12] knob slide
		win:Set(knob, { Position = UDim2.new(0, state and 30 or 10, 0.5, 0), BackgroundColor3 = state and win.Theme.Text or win.Theme.TextDim }, instant, 0.3, EASE_BACK)
	end)
	local function render() for _, e in ipairs(win._reactive) do if e.owner == f then e.fn(false) end end end

	function api:Set(v, silent)
		v = v and true or false
		if v == state then return end
		state = v
		render()
		if not silent then
			task.spawn(safe, o.Callback, state)
			self.Changed:Fire(state)
		end
	end
	function api:Get() return state end
	function api:Toggle() self:Set(not state) end
	f.MouseButton1Click:Connect(function() api:Set(not state) end)
	registerFlag(win, o, function() return state end, function(v) api:Set(v) end)

	local sc
	if o.Shortcut ~= false then sc = win:_addShortcut(title, "toggle", api, o.Key) end
	function api:Destroy()
		if sc then win:_removeShortcut(sc) end
		f:Destroy()
	end
	return api
end

-- Slider -------------------------------------------------------------
function Controls:AddSlider(o)
	o = o or {}
	local win = self._win
	local title = o.Title or o.Name or "Slider"
	local min, max = o.Min or 0, o.Max or 100
	local step = o.Step or o.Increment or 1
	local dec = decimalsOf(step)
	local suffix = o.Suffix or ""
	local f = newElement(self, 56, title)
	win:Text(f, title, 13, "Text", Enum.Font.GothamMedium, { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -90, 0, 16) })
	local valueLbl = win:Text(f, "", 12, "Status", Enum.Font.Code, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.fromOffset(80, 16), TextXAlignment = Enum.TextXAlignment.Right })
	local hit = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 20), Parent = f })
	local track = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0, 6), BorderSizePixel = 0, Parent = hit })
	corner(track, 3)
	win:Paint(track, { BackgroundColor3 = "Surface" })
	local fill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0, Parent = track })
	corner(fill, 3)
	win:Paint(fill, { BackgroundColor3 = "AccentBright" })
	local thumb = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(14, 14), BorderSizePixel = 0, ZIndex = 2, Parent = track })
	corner(thumb, 7)
	win:Paint(thumb, { BackgroundColor3 = "Text" })
	local glow = stroke(thumb, win.Theme.Status, 0, 0.6)
	win:Paint(glow, { Color = "Status" })

	local value
	local api = { Frame = f, Changed = Signal.new() }
	local function snap(v)
		v = math.clamp(v, min, max)
		v = math.floor((v - min) / step + 0.5) * step + min
		v = tonumber(string.format("%." .. dec .. "f", v))
		return math.clamp(v, min, max)
	end
	local function render(v, instant)
		local a = (max == min) and 0 or (v - min) / (max - min)
		valueLbl.Text = string.format("%." .. dec .. "f", v) .. suffix
		-- [FX 15] smooth fill tracking
		win:Set(fill, { Size = UDim2.new(a, 0, 1, 0) }, instant, 0.1, EASE_QUAD)
		win:Set(thumb, { Position = UDim2.new(a, 0, 0.5, 0) }, instant, 0.1, EASE_QUAD)
	end
	function api:Set(v, silent, instant)
		v = snap(tonumber(v) or min)
		if v == value then return end
		value = v
		render(v, instant)
		if not silent then
			task.spawn(safe, o.Callback, v)
			self.Changed:Fire(v)
		end
	end
	function api:Get() return value end
	api:Set(o.Default or min, true, true)

	local hovering, dragging = false, false
	-- [FX 14] thumb hover expand + glow
	local function visual()
		local on = hovering or dragging
		win:Tween(thumb, 0.18, { Size = on and UDim2.fromOffset(19, 19) or UDim2.fromOffset(14, 14) }, EASE_BACK)
		win:Tween(glow, 0.18, { Thickness = on and 5 or 0 })
	end
	hit.MouseEnter:Connect(function() hovering = true visual() end)
	hit.MouseLeave:Connect(function() hovering = false visual() end)
	local function update(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		api:Set(min + a * (max - min))
	end
	hit.InputBegan:Connect(function(input)
		if not isPointer(input) then return end
		dragging = true
		visual()
		update(input.Position.X)
		trackDrag(win, function(p) update(p.X) end, function() dragging = false visual() end, input)
	end)
	registerFlag(win, o, function() return value end, function(v) api:Set(v) end)
	return api
end

-- Dropdown (popup frame that opens ABOVE the button) -----------------
--- AddDropdown{ Title, Options, Default, Callback, Colors = { [option] = Color3 } (optional swatches), Flag }
function Controls:AddDropdown(o)
	o = o or {}
	local win = self._win
	local title = o.Title or o.Name or "Dropdown"
	local options = o.Options or o.Values or {}
	local swatches = o.Colors
	local HEAD, ROW, MAXROWS = 38, 30, 7
	local f = newElement(self, HEAD, title, "TextButton")
	win:Text(f, title, 13, "Text", Enum.Font.GothamMedium, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.5, -12, 1, 0) })
	local valueLbl = win:Text(f, "", 12, "Status", Enum.Font.Code, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -36, 0.5, 0), Size = UDim2.new(0.45, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Right })
	local chev = win:Icon(f, "chevron-up", 16, "TextDim", "^")
	chev.AnchorPoint = Vector2.new(0.5, 0.5)
	chev.Position = UDim2.new(1, -20, 0.5, 0)

	-- popup frame (lives in the window popup layer)
	local layer = win._popups
	local catcher = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = FULL, Visible = false, ZIndex = 1, Parent = layer })
	local popFrame = new("CanvasGroup", { Name = "DropdownPopup", BorderSizePixel = 0, Visible = false, ZIndex = 2, GroupTransparency = 1, Size = UDim2.fromOffset(200, 100), Parent = layer })
	corner(popFrame, 8)
	win:Paint(popFrame, { BackgroundColor3 = "Surface" })
	local pst = stroke(popFrame, win.Theme.AccentDark, 1.5)
	win:Paint(pst, { Color = "AccentDark" })
	local pscale = new("UIScale", { Parent = popFrame })
	local listFrame = new("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollingEnabled = true, Parent = popFrame,
	})
	win:Paint(listFrame, { ScrollBarImageColor3 = "Accent" })
	list(listFrame, 2)
	f.Destroying:Connect(function()
		catcher:Destroy()
		popFrame:Destroy()
	end)

	local value = nil
	local open = false
	local api = { Frame = f, Changed = Signal.new() }
	local rows = {}

	local function setOpen(v, instant)
		if v == open then return end
		open = v
		-- [FX 16] popup reveal above the button, [FX 17] chevron rotation
		win:Tween(chev, 0.3, { Rotation = open and 180 or 0 }, EASE_BACK)
		if open then
			local s = math.max(win._uiscale.Scale, 0.01)
			local w = f.AbsoluteSize.X / s
			local headH = f.AbsoluteSize.Y / s
			local h = math.min(#options, MAXROWS) * (ROW + 2) + 12
			local p = win:_rel(f, win._root)
			local rootH = win._root.AbsoluteSize.Y / s
			popFrame.Size = UDim2.fromOffset(w, h)
			if (p.Y - 6 - h) >= HEAD_H or (p.Y + headH + 6 + h) > rootH then
				popFrame.AnchorPoint = Vector2.new(0, 1)
				popFrame.Position = UDim2.fromOffset(p.X, p.Y - 6)
			else
				popFrame.AnchorPoint = Vector2.new(0, 0)
				popFrame.Position = UDim2.fromOffset(p.X, p.Y + headH + 6)
			end
			catcher.Visible = true
			popFrame.Visible = true
			popFrame.GroupTransparency = 1
			pscale.Scale = 0.9
			win:Tween(popFrame, 0.22, { GroupTransparency = 0 })
			win:Tween(pscale, 0.32, { Scale = 1 }, EASE_BACK)
		else
			catcher.Visible = false
			if instant then
				popFrame.Visible = false
			else
				win:Tween(popFrame, 0.16, { GroupTransparency = 1 })
				win:Tween(pscale, 0.16, { Scale = 0.94 }, EASE_QUAD, DIR_IN)
				task.delay(0.18, function() if not open and popFrame.Parent then popFrame.Visible = false end end)
			end
		end
	end
	catcher.MouseButton1Click:Connect(function() setOpen(false) end)
	win.VisibilityChanged:Connect(function(v) if not v then setOpen(false, true) end end)

	local function refreshRows()
		for opt, r in pairs(rows) do
			local sel = (opt == value)
			r.label.Font = sel and Enum.Font.GothamBold or Enum.Font.GothamMedium
			win:Tween(r.label, 0.15, { TextColor3 = sel and win.Theme.Status or win.Theme.Text })
		end
	end
	local function build()
		for _, r in pairs(rows) do r.btn:Destroy() end
		rows = {}
		for i, opt in ipairs(options) do
			local btn = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, -4, 0, ROW), LayoutOrder = i, Parent = listFrame })
			corner(btn, 5)
			win:Paint(btn, { BackgroundColor3 = "CardHover" })
			local baseX = 10
			local sw = swatches and swatches[opt]
			if typeof(sw) == "Color3" then
				local dotf = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = sw, BorderSizePixel = 0, Parent = btn })
				corner(dotf, 4)
				baseX = 28
			end
			local lbl = win:Text(btn, tostring(opt), 12, "Text", Enum.Font.GothamMedium, { Position = UDim2.fromOffset(baseX, 0), Size = UDim2.new(1, -(baseX + 6), 1, 0) })
			-- [FX 18] option hover slide + tint
			btn.MouseEnter:Connect(function()
				win:Tween(btn, 0.15, { BackgroundTransparency = 0.2 })
				win:Tween(lbl, 0.2, { Position = UDim2.fromOffset(baseX + 6, 0) })
			end)
			btn.MouseLeave:Connect(function()
				win:Tween(btn, 0.15, { BackgroundTransparency = 1 })
				win:Tween(lbl, 0.2, { Position = UDim2.fromOffset(baseX, 0) })
			end)
			btn.MouseButton1Click:Connect(function()
				api:Set(opt)
				setOpen(false)
			end)
			rows[opt] = { btn = btn, label = lbl }
		end
		refreshRows()
	end

	function api:Set(v, silent)
		if v ~= nil and not table.find(options, v) then return end
		if v == value then return end
		value = v
		valueLbl.Text = value ~= nil and tostring(value) or (o.Placeholder or "Select…")
		refreshRows()
		if not silent then
			task.spawn(safe, o.Callback, value)
			self.Changed:Fire(value)
		end
	end
	function api:Get() return value end
	function api:SetOptions(list2, keep)
		options = list2 or {}
		if not keep or not table.find(options, value) then value = nil valueLbl.Text = o.Placeholder or "Select…" end
		build()
	end
	f.MouseButton1Click:Connect(function() setOpen(not open) end)

	valueLbl.Text = o.Placeholder or "Select…"
	build()
	if o.Default ~= nil then api:Set(o.Default, true) end
	registerFlag(win, o, function() return value end, function(v) api:Set(v) end)
	return api
end

-- Input --------------------------------------------------------------
function Controls:AddInput(o)
	o = o or {}
	local win = self._win
	local title = o.Title or o.Name or "Input"
	local f = newElement(self, ELEM_H, title)
	win:Text(f, title, 13, "Text", Enum.Font.GothamMedium, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.4, -12, 1, 0) })
	local _, box, bst = makeField(win, f, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0.55, 0, 0, 26),
		Text = tostring(o.Default or ""), Placeholder = o.Placeholder, ClearOnFocus = o.ClearOnFocus,
	})
	local api = { Frame = f, Changed = Signal.new() }

	-- [FX 19] focus border color + thickness pulse
	box.Focused:Connect(function()
		win:Tween(bst, 0.12, { Color = win.Theme.Status, Thickness = 2.5 })
		task.delay(0.12, function() if box:IsFocused() then win:Tween(bst, 0.2, { Thickness = 1.5 }) end end)
	end)
	box.FocusLost:Connect(function(enter)
		win:Tween(bst, 0.2, { Color = win.Theme.Border, Thickness = 1 })
		if o.Numeric then
			local n = tonumber(box.Text)
			if n then box.Text = tostring(n) else box.Text = tostring(api._last or "") end
		end
		api._last = box.Text
		task.spawn(safe, o.Callback, box.Text, enter)
		api.Changed:Fire(box.Text)
	end)
	function api:Set(t, silent)
		box.Text = tostring(t)
		api._last = box.Text
		if not silent then task.spawn(safe, o.Callback, box.Text, false) end
	end
	function api:Get() return box.Text end
	registerFlag(win, o, function() return box.Text end, function(v) api:Set(v) end)
	return api
end

-- Keybind ------------------------------------------------------------
function Controls:AddKeybind(o)
	o = o or {}
	local win = self._win
	local title = o.Title or o.Name or "Keybind"
	local f = newElement(self, ELEM_H, title)
	win:Text(f, title, 13, "Text", Enum.Font.GothamMedium, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -110, 1, 0) })
	local btn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(86, 26), AutoButtonColor = false,
		BorderSizePixel = 0, Font = Enum.Font.Code, TextSize = 12, Text = "", Parent = f,
	})
	corner(btn, 5)
	win:Paint(btn, { BackgroundColor3 = "Surface", TextColor3 = "Status" })
	local bst = stroke(btn, win.Theme.Border, 1)
	win:Paint(bst, { Color = "Border" })

	local key = o.Default
	if type(key) == "string" then key = Enum.KeyCode[key] end
	local listening = false
	local api = { Frame = f, Changed = Signal.new() }
	local function show() btn.Text = listening and "[ ... ]" or (key and key.Name or "NONE") end
	show()
	function api:Set(k, silent)
		if type(k) == "string" then k = Enum.KeyCode[k] end
		key = k
		show()
		if not silent then
			task.spawn(safe, o.ChangedCallback, key)
			self.Changed:Fire(key)
		end
	end
	function api:Get() return key end
	btn.MouseButton1Click:Connect(function()
		listening = true
		win._capturing = true
		show()
		win:Tween(bst, 0.15, { Color = win.Theme.Status })
	end)
	win.Maid:Add(UserInputService.InputBegan:Connect(function(input, gp)
		if listening then
			if input.UserInputType == Enum.UserInputType.Keyboard then
				listening = false
				task.defer(function() win._capturing = false end)
				win:Tween(bst, 0.15, { Color = win.Theme.Border })
				if input.KeyCode == Enum.KeyCode.Escape then show() return end
				if input.KeyCode == Enum.KeyCode.Backspace then api:Set(nil) else api:Set(input.KeyCode) end
			end
		elseif not gp and key and input.KeyCode == key and f:IsDescendantOf(win.Gui) then
			task.spawn(safe, o.Callback, key)
		end
	end))
	registerFlag(win, o, function() return key and key.Name or "None" end, function(v) api:Set(v == "None" and nil or v) end)
	return api
end

-- Color presets ------------------------------------------------------
local DEFAULT_COLORS = { "#4B5320", "#556B2F", "#6B8E23", "#30FF6A", "#4ADE80", "#A3B18A", "#D8DDD2", "#E0B341", "#D64545", "#5B9BD5" }

function Controls:AddColorPresets(o)
	o = o or {}
	local win = self._win
	local title = o.Title or o.Name or "Color"
	local f = newElement(self, 0, title)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.Size = UDim2.new(1, 0, 0, 0)
	padding(f, 12, 10, 12, 12)
	list(f, 8)
	local top = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 1, Parent = f })
	win:Text(top, title, 13, "Text", Enum.Font.GothamMedium, { Size = UDim2.new(1, -110, 1, 0) })
	local _, hexBox = makeField(win, top, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(104, 26),
		Placeholder = "#HEX", IconSize = 12, TextToken = "Status",
	})
	local swatchRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = f })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = swatchRow })

	local colors = {}
	for i, c in ipairs(o.Colors or DEFAULT_COLORS) do
		colors[i] = typeof(c) == "Color3" and c or H(c)
	end
	local current
	local swatches = {}
	local api = { Frame = f, Changed = Signal.new() }
	local function render()
		for _, s in ipairs(swatches) do
			local on = current and s.color:ToHex() == current:ToHex()
			win:Tween(s.stroke, 0.15, { Thickness = on and 2 or 0 })
			win:Tween(s.scale, 0.2, { Scale = on and 1.12 or 1 }, EASE_BACK)
		end
		hexBox.Text = current and ("#" .. current:ToHex():upper()) or ""
	end
	function api:Set(c, silent)
		if type(c) == "string" then
			local ok, res = pcall(H, (c:gsub("^#", "")))
			if not ok then return end
			c = res
		end
		if typeof(c) ~= "Color3" then return end
		current = c
		render()
		if not silent then
			task.spawn(safe, o.Callback, c, "#" .. c:ToHex():upper())
			self.Changed:Fire(c)
		end
	end
	function api:Get() return current and ("#" .. current:ToHex():upper()) or nil end
	for i, c in ipairs(colors) do
		local b = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = c, BorderSizePixel = 0, Size = UDim2.fromOffset(24, 24), LayoutOrder = i, Parent = swatchRow })
		corner(b, 6)
		local sc = new("UIScale", { Parent = b })
		local sst = stroke(b, win.Theme.Text, 0)
		win:Paint(sst, { Color = "Text" })
		table.insert(swatches, { color = c, stroke = sst, scale = sc })
		b.MouseEnter:Connect(function() win:Tween(sc, 0.15, { Scale = 1.15 }, EASE_BACK) end)
		b.MouseLeave:Connect(function() render() end)
		b.MouseButton1Click:Connect(function() api:Set(c) end)
	end
	hexBox.FocusLost:Connect(function() api:Set(hexBox.Text) render() end)
	if o.Default then api:Set(o.Default, true) end
	registerFlag(win, o, function() return api:Get() end, function(v) api:Set(v) end)
	return api
end

-- Label / Divider / Skeleton ----------------------------------------
function Controls:AddLabel(o)
	o = type(o) == "string" and { Text = o } or o or {}
	local win = self._win
	local l = win:Text(self._container, o.Text or o.Title or "", o.Size or 12, o.Token or "TextDim", Enum.Font.GothamMedium, {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, LayoutOrder = nextOrder(self),
	})
	if self._reg then table.insert(self._reg, { frame = l, text = string.lower(l.Text) }) end
	return { Frame = l, SetText = function(_, t) l.Text = t end }
end

function Controls:AddDivider()
	local win = self._win
	local d = new("Frame", { Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, LayoutOrder = nextOrder(self), Parent = self._container })
	win:Paint(d, { BackgroundColor3 = "Border" })
	return d
end

--- [FX 30] Skeleton placeholder block(s) with shimmer. Returns { Frame, Stop }
function Controls:AddSkeleton(o)
	o = o or {}
	local win = self._win
	local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(self), Parent = self._container })
	list(holder, 8)
	local stops = {}
	for i = 1, o.Lines or 3 do
		local b = new("Frame", { Size = UDim2.new(i == (o.Lines or 3) and 0.6 or 1, 0, 0, o.LineHeight or 16), BorderSizePixel = 0, LayoutOrder = i, Parent = holder })
		corner(b, 5)
		win:Paint(b, { BackgroundColor3 = "CardHover" })
		table.insert(stops, win:Shimmer(b))
	end
	return { Frame = holder, Stop = function() for _, s in ipairs(stops) do s() end holder:Destroy() end }
end

-- Search / filter ------------------------------------------------------
--- Live-filters every element registered in this page / section by its title (magnifier on the right)
function Controls:AddSearch(o)
	o = o or {}
	local win = self._win
	local f = newElement(self, ELEM_H)
	local ic = win:Icon(f, "search", 16, "TextDim", "⌕")
	ic.AnchorPoint = Vector2.new(1, 0.5)
	ic.Position = UDim2.new(1, -12, 0.5, 0)
	local box = new("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -48, 1, 0), Font = Enum.Font.Code, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, Text = "", PlaceholderText = o.Placeholder or "Filter…", Parent = f,
	})
	win:Paint(box, { TextColor3 = "Text", PlaceholderColor3 = "TextDim" })
	local reg = self._reg
	local function apply()
		local q = string.lower(box.Text)
		for _, e in ipairs(reg) do
			if e.frame.Parent then e.frame.Visible = (q == "" or string.find(e.text, q, 1, true) ~= nil) end
		end
	end
	box:GetPropertyChangedSignal("Text"):Connect(apply)
	return { Frame = f, Clear = function() box.Text = "" end }
end

-- Collapsible section (accordion) -----------------------------------------
function Controls:AddSection(o)
	o = type(o) == "string" and { Title = o } or o or {}
	local win = self._win
	local title = o.Title or o.Name or "Section"
	local HEAD = 34
	local outer = new("Frame", { Name = "Section", Size = UDim2.new(1, 0, 0, HEAD), BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = nextOrder(self), Parent = self._container })
	corner(outer, 6)
	win:Paint(outer, { BackgroundColor3 = "Surface" })
	local ost = stroke(outer, Color3.new(1, 1, 1), 1.5)
	win:SpinStroke(ost)
	local head = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HEAD), Parent = outer })
	local bar = new("Frame", { Position = UDim2.fromOffset(0, 8), Size = UDim2.fromOffset(3, HEAD - 16), BorderSizePixel = 0, Parent = head })
	corner(bar, 2)
	win:Paint(bar, { BackgroundColor3 = "Status" })
	local arrow = win:Icon(head, "chevron-right", 14, "TextDim", ">")
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.new(0, 22, 0.5, 0)
	local leftX = 38
	if o.Icon then
		local ic = win:Icon(head, o.Icon, 15, "AccentBright", nil, o.IconColor)
		if ic then
			ic.AnchorPoint = Vector2.new(0, 0.5)
			ic.Position = UDim2.new(0, 38, 0.5, 0)
			leftX = 60
		end
	end
	win:Text(head, string.upper(title), 11, "TextDim", Enum.Font.GothamBold, { Position = UDim2.fromOffset(leftX, 0), Size = UDim2.new(1, -leftX - 10, 1, 0) })
	local body = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, HEAD), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = outer })
	local lay = list(body, 8)
	padding(body, 10, 2, 10, 12)

	local sec = setmetatable({ _win = win, _container = body, _reg = self._reg, Frame = outer }, Section)
	local open = not o.Collapsed

	-- AbsoluteContentSize is in real pixels (after UIScale) while Size offsets
	-- are UI-local units -> divide by the current scale.
	local function target()
		local s = math.max(win._uiscale.Scale, 0.01)
		return HEAD + (open and (lay.AbsoluteContentSize.Y / s + 14) or 0)
	end
	local function set(v, instant)
		open = v
		-- [FX 20] accordion expand/collapse, [FX 21] arrow rotation
		win:Set(outer, { Size = UDim2.new(1, 0, 0, math.ceil(target())) }, instant, 0.35, EASE_OUT)
		win:Set(arrow, { Rotation = open and 90 or 0 }, instant, 0.3, EASE_BACK)
	end
	set(open, true)

	local function resync()
		if open then outer.Size = UDim2.new(1, 0, 0, math.ceil(target())) end
	end
	lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resync)
	win._uiscale:GetPropertyChangedSignal("Scale"):Connect(resync)
	task.defer(resync)

	head.MouseButton1Click:Connect(function() set(not open) end)
	head.MouseEnter:Connect(function() win:Tween(bar, 0.2, { Size = UDim2.fromOffset(5, HEAD - 12), Position = UDim2.fromOffset(0, 6) }) end)
	head.MouseLeave:Connect(function() win:Tween(bar, 0.2, { Size = UDim2.fromOffset(3, HEAD - 16), Position = UDim2.fromOffset(0, 8) }) end)
	function sec:SetOpen(v) set(v) end
	function sec:IsOpen() return open end
	return sec
end

------------------------------------------------------------------------
-- Players Grid & Action Cards
------------------------------------------------------------------------
local thumbCache = {}

--- AddPlayersGrid{
---   Title, AutoSync=true, Players={...} (manual list; real Players or {UserId,Name,DisplayName}),
---   ExcludeLocal=false, Filter=function(player)->bool, Badge=function(player)->string?,
---   Action = {Icon, IconColor, Text, Style, Callback(player, card)}  OR  function(player)->that table,
---   CardHeight=176, MinCardWidth=120, Search=true, Sort=function(a,b)->bool }
function Controls:AddPlayersGrid(o)
	o = o or {}
	local win = self._win
	local title = o.Title or "PLAYERS"
	local cardH = o.CardHeight or 176
	local minW = o.MinCardWidth or 120
	local manual = o.Players
	local filterFn, searchText = o.Filter, ""
	local leaving = {}
	local cards, alive, conns = {}, true, {}
	local newCount = 0

	local holder = new("Frame", { Name = "PlayersGrid", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(self), Parent = self._container })
	list(holder, 8)
	local api = { Frame = holder }
	local head = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 1, Parent = holder })
	local titleL = win:Text(head, "", 12, "TextDim", Enum.Font.GothamBold, { Size = UDim2.new(0.45, 0, 1, 0) })
	if o.Search ~= false then
		local _, box = makeField(win, head, {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(160, 26),
			Placeholder = "search player…", Bg = "Card",
		})
		box:GetPropertyChangedSignal("Text"):Connect(function()
			searchText = string.lower(box.Text)
			api:Refresh()
		end)
	end
	local gridFrame = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = holder })
	local grid = new("UIGridLayout", {
		CellPadding = UDim2.fromOffset(8, 8), CellSize = UDim2.fromOffset(minW, cardH), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Left, Parent = gridFrame,
	})
	-- responsive columns
	local function relayout()
		local w = gridFrame.AbsoluteSize.X / win._uiscale.Scale
		if w < 10 then return end
		local gap = 8
		local cols = math.max(1, math.floor((w + gap) / (minW + gap)))
		local cw = math.floor((w - gap * (cols - 1)) / cols)
		if grid.CellSize.X.Offset ~= cw then grid.CellSize = UDim2.fromOffset(cw, cardH) end
	end
	gridFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)

	local function keyOf(p) return (type(p.UserId) == "number" and p.UserId ~= 0) and p.UserId or p.Name end
	local function source()
		if manual then return manual end
		local t = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if not leaving[p] and not (o.ExcludeLocal and p == LocalPlayer) then table.insert(t, p) end
		end
		return t
	end

	local function makeCard(p, key)
		local c = { Player = p, Key = key }
		local cell = new("Frame", { Name = "Cell", BackgroundTransparency = 1, Parent = gridFrame })
		local card = new("CanvasGroup", { Name = "Card", Size = FULL, Position = UDim2.fromOffset(0, 14), GroupTransparency = 1, BorderSizePixel = 0, Parent = cell })
		corner(card, 8)
		win:Paint(card, { BackgroundColor3 = "Card" })
		local cst = stroke(card, win.Theme.Border, 1)
		win:Paint(cst, { Color = "Border" })
		local cscale = new("UIScale", { Parent = card })
		c.Frame, c.Card = cell, card

		-- avatar (circular)
		local avatar = new("Frame", { Name = "Avatar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(64, 64), BorderSizePixel = 0, ClipsDescendants = true, Parent = card })
		corner(avatar, UDim.new(1, 0))
		win:Paint(avatar, { BackgroundColor3 = "Surface" })
		local ring = stroke(avatar, win.Theme.AccentBright, 2)
		win:Paint(ring, { Color = "AccentBright" })
		local img = new("ImageLabel", { BackgroundTransparency = 1, Size = FULL, Image = "", Parent = avatar })
		local iscale = new("UIScale", { Parent = img })
		local stopShimmer = win:Shimmer(avatar)
		task.spawn(function()
			local uid = tonumber(p.UserId) or 0
			local url = thumbCache[uid]
			if not url then
				local ok, content = pcall(function()
					return Players:GetUserThumbnailAsync(uid, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
				end)
				url = (ok and content and content ~= "") and content or ("rbxthumb://type=AvatarHeadShot&id=" .. tostring(uid) .. "&w=150&h=150")
				thumbCache[uid] = url
			end
			if alive and img.Parent then
				img.Image = url
				stopShimmer()
			end
		end)

		local nameL = win:Text(card, p.DisplayName or p.Name or "?", 13, "Text", Enum.Font.GothamBold, { Position = UDim2.fromOffset(8, 86), Size = UDim2.new(1, -16, 0, 16), TextXAlignment = Enum.TextXAlignment.Center })
		local subText = (p.DisplayName and p.Name and p.DisplayName ~= p.Name) and ("@" .. p.Name) or ("ID " .. tostring(p.UserId or "?"))
		win:Text(card, subText, 10, "TextDim", Enum.Font.Code, { Position = UDim2.fromOffset(8, 103), Size = UDim2.new(1, -16, 0, 14), TextXAlignment = Enum.TextXAlignment.Center })
		local badge = new("TextLabel", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X,
			BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 9, Text = "", Visible = false, Parent = card,
		})
		corner(badge, 4)
		padding(badge, 6, 0, 6, 0)
		win:Paint(badge, { BackgroundColor3 = "AccentDark", TextColor3 = "Status" })

		-- action button below the image
		local act = new("TextButton", {
			Name = "Action", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10),
			Size = UDim2.new(1, -20, 0, 32), BorderSizePixel = 0, ClipsDescendants = true, Parent = card,
		})
		corner(act, 6)
		local ast = stroke(act, win.Theme.AccentBright, 1)
		win:Paint(act, { BackgroundColor3 = "AccentDark" })
		win:Paint(ast, { Color = "AccentBright" })
		local ascale = new("UIScale", { Parent = act })
		local acontent = new("Frame", { BackgroundTransparency = 1, Size = FULL, Parent = act })
		list(acontent, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
		local spec, aicon, alabel, aiscale = nil, nil, nil, nil
		local function applyAction(s)
			spec = s or {}
			if aicon then aicon:Destroy() aicon = nil end
			if alabel then alabel:Destroy() alabel = nil end
			aicon = spec.Icon and win:Icon(acontent, spec.Icon, 16, "Text", nil, spec.IconColor)
			if aicon then
				aicon.LayoutOrder = 1
				aiscale = new("UIScale", { Parent = aicon })
			end
			if spec.Text and spec.Text ~= "" then
				alabel = win:Text(acontent, string.upper(spec.Text), 11, "Text", Enum.Font.GothamBold, { Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, TextTruncate = Enum.TextTruncate.None })
			end
			local baseTok = (spec.Style == "danger") and "Danger" or "AccentDark"
			win:Paint(act, { BackgroundColor3 = baseTok })
		end
		local spec0 = type(o.Action) == "function" and o.Action(p) or o.Action
		applyAction(spec0 or { Icon = "zap", Text = "ACTION" })

		-- [FX 25] action icon pop + press feedback
		act.MouseEnter:Connect(function() win:Tween(act, 0.15, { BackgroundColor3 = lighten(act.BackgroundColor3, 0.12) }) win:Tween(ascale, 0.18, { Scale = 1.03 }) end)
		act.MouseLeave:Connect(function() win:Tween(act, 0.2, { BackgroundColor3 = win.Theme[(spec and spec.Style == "danger") and "Danger" or "AccentDark"] }) win:Tween(ascale, 0.2, { Scale = 1 }) end)
		act.MouseButton1Down:Connect(function() win:Tween(ascale, 0.08, { Scale = 0.93 }, EASE_QUAD) end)
		act.MouseButton1Up:Connect(function() win:Tween(ascale, 0.3, { Scale = 1.03 }, EASE_BACK) end)
		act.MouseButton1Click:Connect(function()
			pressFx(win, act)
			if aiscale then
				aiscale.Scale = 0.6
				win:Tween(aiscale, 0.4, { Scale = 1 }, Enum.EasingStyle.Elastic)
			end
			if spec and spec.Callback then task.spawn(safe, spec.Callback, p, c) end
		end)

		-- [FX 23] card hover elevation + border highlight
		card.MouseEnter:Connect(function()
			win:Tween(cst, 0.18, { Color = win.Theme.AccentBright, Thickness = 1.5 })
			win:Tween(card, 0.2, { BackgroundColor3 = win.Theme.CardHover, Position = UDim2.fromOffset(0, -3) })
			win:Tween(cscale, 0.2, { Scale = 1.03 }, EASE_BACK)
		end)
		card.MouseLeave:Connect(function()
			win:Tween(cst, 0.2, { Color = win.Theme.Border, Thickness = 1 })
			win:Tween(card, 0.2, { BackgroundColor3 = win.Theme.Card, Position = UDim2.fromOffset(0, 0) })
			win:Tween(cscale, 0.2, { Scale = 1 })
		end)
		-- [FX 24] avatar hover zoom + ring pulse
		avatar.MouseEnter:Connect(function()
			win:Tween(iscale, 0.3, { Scale = 1.18 }, EASE_BACK)
			win:Tween(ring, 0.15, { Thickness = 4 })
			task.delay(0.15, function() if ring.Parent then win:Tween(ring, 0.3, { Thickness = 2.5 }) end end)
		end)
		avatar.MouseLeave:Connect(function()
			win:Tween(iscale, 0.25, { Scale = 1 })
			win:Tween(ring, 0.2, { Thickness = 2 })
		end)

		-- [FX 22] staggered fade & rise entrance
		newCount = newCount + 1
		task.delay(math.min(newCount, 16) * 0.05, function()
			if card.Parent then
				win:Tween(card, 0.45, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
			end
		end)

		function c:SetBadge(t)
			badge.Visible = t ~= nil and t ~= ""
			badge.Text = tostring(t or "")
		end
		function c:SetAction(s) applyAction(s) end
		function c:SetActionIcon(i, color) spec.Icon = i spec.IconColor = color applyAction(spec) end
		function c:SetActionText(t) spec.Text = t applyAction(spec) end
		function c:Destroy() cell:Destroy() end
		return c
	end

	local function matches(p)
		if filterFn and not filterFn(p) then return false end
		if searchText ~= "" then
			local n = string.lower((p.DisplayName or "") .. " " .. (p.Name or ""))
			if not string.find(n, searchText, 1, true) then return false end
		end
		return true
	end

	function api:Refresh()
		if not alive then return end
		local src = table.clone(source())
		local present = {}
		for _, p in ipairs(src) do present[keyOf(p)] = true end
		for key, c in pairs(cards) do
			if not present[key] then
				win:Tween(c.Card, 0.2, { GroupTransparency = 1 })
				task.delay(0.2, function() c:Destroy() end)
				cards[key] = nil
			end
		end
		table.sort(src, o.Sort or function(a, b)
			return string.lower(a.DisplayName or a.Name or "") < string.lower(b.DisplayName or b.Name or "")
		end)
		local visible = 0
		for i, p in ipairs(src) do
			local key = keyOf(p)
			local c = cards[key]
			if not c then
				c = makeCard(p, key)
				cards[key] = c
			end
			c.Player = p
			c.Frame.LayoutOrder = i
			local show = matches(p)
			c.Frame.Visible = show
			if show then visible = visible + 1 end
			if o.Badge then c:SetBadge(o.Badge(p)) end
		end
		titleL.Text = string.upper(title) .. "  [" .. visible .. "]"
		relayout()
	end

	function api:SetFilter(fn) filterFn = fn self:Refresh() end
	function api:SetSearch(t) searchText = string.lower(t or "") self:Refresh() end
	function api:SetPlayers(listOfPlayers) manual = listOfPlayers self:Refresh() end
	function api:GetCards() return cards end
	function api:Destroy()
		alive = false
		for _, cn in ipairs(conns) do cn:Disconnect() end
		holder:Destroy()
	end

	if not manual then
		table.insert(conns, Players.PlayerAdded:Connect(function() task.defer(function() api:Refresh() end) end))
		table.insert(conns, Players.PlayerRemoving:Connect(function(p)
			leaving[p] = true
			api:Refresh()
		end))
		for _, cn in ipairs(conns) do win.Maid:Add(cn) end
	end
	api:Refresh()
	return api
end

------------------------------------------------------------------------
-- Catalog tab: Roblox animations (walks) / emotes (dances) with thumbnails
------------------------------------------------------------------------
--- AddCatalog{ Kind="Animation"|"Emote", Title, MinCardWidth=104, PageSize=60, IncludeOffsale=true, OnSelect=function(data) }
function Controls:AddCatalog(o)
	o = o or {}
	local win = self._win
	local kind = string.lower(tostring(o.Kind or o.Type or "animation"))
	local isEmote = (kind:find("emote") ~= nil) or (kind:find("dance") ~= nil)
	local title = o.Title or (isEmote and "EMOTES" or "ANIMATIONS")
	local minW = o.MinCardWidth or 104
	local PAGE = o.PageSize or 60
	local all, filtered, cells = {}, {}, {}
	local shown, query, alive, token = 0, "", true, 0

	local holder = new("Frame", { Name = "Catalog", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(self), Parent = self._container })
	list(holder, 8)
	local api = { Frame = holder }

	local head = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 1, Parent = holder })
	local titleL = win:Text(head, string.upper(title), 12, "TextDim", Enum.Font.GothamBold, { Size = UDim2.new(0.38, 0, 1, 0) })
	local _, sbox = makeField(win, head, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.new(0.6, 0, 0, 28), Bg = "Card",
		Placeholder = isEmote and "search emote name…" or "search animation name…",
	})
	local status = win:Text(holder, "LOADING CATALOG…", 11, "TextDim", Enum.Font.Code, { Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 2 })

	local gridFrame = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = holder })
	local grid = new("UIGridLayout", {
		CellPadding = UDim2.fromOffset(8, 8), CellSize = UDim2.fromOffset(minW, minW), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Left, Parent = gridFrame,
	})
	local function relayout()
		local w = gridFrame.AbsoluteSize.X / win._uiscale.Scale
		if w < 10 then return end
		local gap = 8
		local cols = math.max(1, math.floor((w + gap) / (minW + gap)))
		local cw = math.floor((w - gap * (cols - 1)) / cols)
		if grid.CellSize.X.Offset ~= cw then grid.CellSize = UDim2.fromOffset(cw, cw) end
	end
	gridFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)

	local more = new("TextButton", {
		Text = "SHOW MORE", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 32), BorderSizePixel = 0, Font = Enum.Font.GothamBold,
		TextSize = 11, Visible = false, LayoutOrder = 4, Parent = holder,
	})
	corner(more, 6)
	win:Paint(more, { BackgroundColor3 = "Card", TextColor3 = "Text" })
	local mst = stroke(more, win.Theme.Border, 1)
	win:Paint(mst, { Color = "Border" })
	more.MouseEnter:Connect(function() win:Tween(mst, 0.15, { Color = win.Theme.AccentBright }) end)
	more.MouseLeave:Connect(function() win:Tween(mst, 0.2, { Color = win.Theme.Border }) end)

	local function makeCell(d, i)
		local cell = new("TextButton", { Name = "Item", Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i, Parent = gridFrame })
		corner(cell, 8)
		win:Paint(cell, { BackgroundColor3 = "Card" })
		local cst = stroke(cell, win.Theme.Border, 1)
		win:Paint(cst, { Color = "Border" })
		local sc = new("UIScale", { Parent = cell })
		local img = new("ImageLabel", {
			BorderSizePixel = 0, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ScaleType = Enum.ScaleType.Crop, Parent = cell,
		})
		corner(img, 6)
		win:Paint(img, { BackgroundColor3 = "Surface" })
		setItemImage(img, d, not isEmote)
		local bar = new("TextLabel", {
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -4), Size = UDim2.new(1, -8, 0, 22), BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.35, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11, Text = d.name,
			TextColor3 = Color3.new(1, 1, 1), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Parent = cell,
		})
		corner(bar, 6)
		padding(bar, 6, 0, 6, 0)
		cell.MouseEnter:Connect(function()
			win:Tween(sc, 0.18, { Scale = 1.04 }, EASE_BACK)
			win:Tween(cst, 0.15, { Color = win.Theme.AccentBright })
		end)
		cell.MouseLeave:Connect(function()
			win:Tween(sc, 0.2, { Scale = 1 })
			win:Tween(cst, 0.2, { Color = win.Theme.Border })
		end)
		cell.MouseButton1Down:Connect(function() win:Tween(sc, 0.08, { Scale = 0.96 }, EASE_QUAD) end)
		cell.MouseButton1Up:Connect(function() win:Tween(sc, 0.25, { Scale = 1.04 }, EASE_BACK) end)
		cell.MouseButton1Click:Connect(function()
			if win._destroyed then return end
			if o.OnSelect then
				task.spawn(safe, o.OnSelect, d)
			elseif isEmote then
				task.spawn(safe, function() win:PlayEmote(d) end)
			else
				task.spawn(safe, function() win:OpenAnimationPicker(d) end)
			end
		end)
		return cell
	end

	local function renderMore()
		local from, to = shown + 1, math.min(shown + PAGE, #filtered)
		for i = from, to do
			table.insert(cells, makeCell(filtered[i], i))
		end
		shown = to
		more.Visible = shown < #filtered
		more.Text = "SHOW MORE  (" .. (#filtered - shown) .. " left)"
		titleL.Text = string.upper(title) .. "  [" .. #filtered .. "]"
		relayout()
	end
	more.MouseButton1Click:Connect(renderMore)

	function api:Refresh()
		if not alive then return end
		for _, c in ipairs(cells) do c:Destroy() end
		cells, filtered, shown = {}, {}, 0
		local q = string.lower(query)
		for _, d in ipairs(all) do
			if q == "" or string.find(string.lower(d.name), q, 1, true) or string.find(tostring(d.id), q, 1, true) then
				table.insert(filtered, d)
			end
		end
		status.Visible = (#filtered == 0)
		if #filtered == 0 and #all > 0 then status.Text = "NO MATCHES" end
		renderMore()
	end
	function api:SetSearch(t) sbox.Text = t or "" end
	function api:Destroy()
		alive = false
		holder:Destroy()
	end

	sbox:GetPropertyChangedSignal("Text"):Connect(function()
		query = sbox.Text
		token = token + 1
		local my = token
		task.delay(0.25, function()
			if my == token then api:Refresh() end
		end)
	end)

	-- fetch (HttpGet yields -> run in its own thread, cached across tabs)
	task.spawn(function()
		local key = isEmote and "emotes" or "anims"
		local data = Library.Cache[key]
		if not data then
			data = isEmote and fetchAllEmotes() or fetchAllAnimations(o.IncludeOffsale)
			if #data > 0 then Library.Cache[key] = data end
		end
		if not alive then return end
		all = data
		if #all == 0 then
			status.Text = "NO DATA — HttpGet blocked or offline?"
		end
		api:Refresh()
	end)
	return api
end

--- Window:AddAnimationTab{ Title = "Walks", Kind = "Animation" | "Emote", Icon = "footprints" }
function Window:AddAnimationTab(o)
	o = type(o) == "string" and { Title = o } or o or {}
	local kind = string.lower(tostring(o.Kind or o.Type or "animation"))
	local isEmote = (kind:find("emote") ~= nil) or (kind:find("dance") ~= nil)
	local tab = self:AddTab({
		Title = o.Title or (isEmote and "Dances" or "Walks"),
		Icon = o.Icon or (isEmote and "music" or "footprints"),
		Badge = o.Badge,
	})
	if isEmote then
		local sec = tab:AddSection({ Title = "Dance Controls", Icon = "sliders-horizontal" })
		sec:AddToggle({
			Title = "Keep dancing while moving", Default = self._emoteKeep, Flag = "emotekeep",
			Callback = function(v) self._emoteKeep = v == true end,
		})
		sec:AddSlider({
			Title = "Dance Speed", Min = 0.1, Max = 3, Step = 0.05, Default = 1, Suffix = "x", Flag = "emotespeed",
			Callback = function(v) self:SetEmoteSpeed(v) end,
		})
	else
		local sec = tab:AddSection({ Title = "Walk Controls", Icon = "footprints" })
		sec:AddToggle({
			Title = "Re-apply walks after respawn", Default = self._respawnReapply, Flag = "walkrespawn",
			Callback = function(v) self._respawnReapply = v == true end,
		})
		sec:AddButton({
			Title = "Clear saved walks", Icon = "trash-2",
			Callback = function()
				self._animState = {}
				self:Notify({ Title = "CLEARED", Content = "Saved walks removed (current character unchanged).", Type = "info", Duration = 2.5 })
			end,
		})
	end
	tab.Catalog = tab:AddCatalog({
		Kind = isEmote and "Emote" or "Animation", Title = o.Header or (isEmote and "EMOTES" or "ANIMATIONS"),
		MinCardWidth = o.MinCardWidth, PageSize = o.PageSize, IncludeOffsale = o.IncludeOffsale, OnSelect = o.OnSelect,
	})
	return tab
end

------------------------------------------------------------------------
-- Notifications (Toasts)
------------------------------------------------------------------------
local TYPE_STYLE = {
	info = { token = "Info", icon = "info", fb = "i" },
	success = { token = "Status", icon = "circle-check", fb = "✓" },
	warning = { token = "Warning", icon = "triangle-alert", fb = "!" },
	error = { token = "Danger", icon = "octagon-x", fb = "×" },
}

--- Notify{ Title, Content, Type="info"|"success"|"warning"|"error", Icon, IconColor, Duration=4 }
function Window:Notify(o)
	o = type(o) == "string" and { Content = o } or o or {}
	local style = TYPE_STYLE[string.lower(o.Type or "info")] or TYPE_STYLE.info
	local dur = o.Duration or 4
	self._notifOrder = self._notifOrder + 1
	local wrap = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = self._notifOrder, Parent = self._toasts })
	local toast = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(440, 0), BorderSizePixel = 0, ClipsDescendants = true, Parent = wrap })
	corner(toast, 6)
	self:Paint(toast, { BackgroundColor3 = "Card" })
	local tst = stroke(toast, self.Theme[style.token], 1, 0.4)
	self:Paint(tst, { Color = style.token })
	local accent = new("Frame", { Size = UDim2.new(0, 4, 1, 0), BorderSizePixel = 0, Parent = toast })
	self:Paint(accent, { BackgroundColor3 = style.token })
	local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = toast })
	padding(row, 20, 14, 16, 18)
	list(row, 12, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Top)
	local ic = self:Icon(row, o.Icon or style.icon, 24, style.token, style.fb, o.IconColor)
	if ic then ic.LayoutOrder = 1 end
	local col = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -38, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = row })
	list(col, 3)
	self:Text(col, o.Title or "NOTICE", 16, "Text", Enum.Font.GothamBold, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, LayoutOrder = 1 })
	if o.Content and o.Content ~= "" then
		self:Text(col, o.Content, 14, "TextDim", Enum.Font.GothamMedium, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, LayoutOrder = 2 })
	end
	local progress = new("Frame", { Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 3), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3, Parent = toast })
	local pfill = new("Frame", { Size = FULL, BorderSizePixel = 0, Parent = progress })
	self:Paint(pfill, { BackgroundColor3 = style.token })
	local clicker = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = FULL, ZIndex = 4, Parent = toast })

	local dismissed = false
	-- [FX 27] slide-out + collapse
	local function dismiss()
		if dismissed then return end
		dismissed = true
		if not wrap.Parent then return end
		self:Tween(toast, 0.28, { Position = UDim2.fromOffset(440, 0) }, EASE_BACK, DIR_IN)
		task.delay(0.28, function()
			if not wrap.Parent then return end
			local h = wrap.AbsoluteSize.Y / math.max(self._toastScale.Scale, 0.01)
			wrap.AutomaticSize = Enum.AutomaticSize.None
			wrap.ClipsDescendants = true
			wrap.Size = UDim2.new(1, 0, 0, h)
			self:Tween(wrap, 0.22, { Size = UDim2.new(1, 0, 0, 0) })
			task.delay(0.24, function() wrap:Destroy() end)
		end)
		if o.OnDismiss then task.spawn(safe, o.OnDismiss) end
	end
	clicker.MouseButton1Click:Connect(dismiss)
	-- [FX 26] slide in from the right edge
	self:Tween(toast, 0.5, { Position = UDim2.fromOffset(0, 0) }, EASE_BACK)
	-- [FX 28] progress bar drain
	if dur > 0 then
		progress.BackgroundTransparency = 1
		self:Tween(pfill, dur, { Size = UDim2.new(0, 0, 1, 0) }, Enum.EasingStyle.Linear)
		task.delay(dur, dismiss)
	end
	return { Dismiss = dismiss }
end

------------------------------------------------------------------------
-- Modal / Dialog / Animation picker
------------------------------------------------------------------------
local function modalButton(win, parent, text, tok, order, onClick)
	local btn = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = order, Parent = parent })
	corner(btn, 6)
	win:Paint(btn, { BackgroundColor3 = tok })
	local st = stroke(btn, win.Theme.Border, 1)
	win:Paint(st, { Color = "Border" })
	padding(btn, 16, 0, 16, 0)
	win:Text(btn, string.upper(text or "OK"), 12, "Text", Enum.Font.GothamBold, { Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, TextTruncate = Enum.TextTruncate.None })
	btn.MouseEnter:Connect(function() win:Tween(btn, 0.15, { BackgroundColor3 = lighten(win.Theme[tok], 0.1) }) end)
	btn.MouseLeave:Connect(function() win:Tween(btn, 0.15, { BackgroundColor3 = win.Theme[tok] }) end)
	btn.MouseButton1Click:Connect(function()
		pressFx(win, btn)
		onClick()
	end)
	return btn
end

--- Dialog{ Title, Content, Type, Icon, Buttons = { {Text, Style="primary"|"danger"|"default", Callback} } }
function Window:Dialog(o)
	o = o or {}
	local style = TYPE_STYLE[string.lower(o.Type or "info")] or TYPE_STYLE.info
	local overlay = new("Frame", { Name = "Overlay", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = FULL, Active = true, ZIndex = 100, Parent = self.Gui })
	local box = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(360, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, Parent = overlay })
	corner(box, 8)
	self:Paint(box, { BackgroundColor3 = "Surface" })
	local bst = stroke(box, self.Theme.AccentDark, 1.5)
	self:Paint(bst, { Color = "AccentDark" })
	local sc = new("UIScale", { Scale = self._dpi * 0.8, Parent = box })
	padding(box, 18, 16, 18, 16)
	list(box, 12)

	local head = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 1, Parent = box })
	list(head, 10, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	local ic = self:Icon(head, o.Icon or style.icon, 20, style.token, style.fb, o.IconColor)
	if ic then ic.LayoutOrder = 1 end
	self:Text(head, string.upper(o.Title or "CONFIRM"), 14, "Text", Enum.Font.GothamBold, { Size = UDim2.new(1, -30, 1, 0), LayoutOrder = 2 })
	if o.Content then
		self:Text(box, o.Content, 12, "TextDim", Enum.Font.GothamMedium, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, LayoutOrder = 2 })
	end
	local btns = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 3, Parent = box })
	list(btns, 8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)

	local closed = false
	local function close()
		if closed then return end
		closed = true
		self:Tween(sc, 0.2, { Scale = self._dpi * 0.85 }, EASE_QUAD, DIR_IN)
		self:Tween(overlay, 0.2, { BackgroundTransparency = 1 })
		task.delay(0.22, function() overlay:Destroy() end)
	end
	for i, b in ipairs(o.Buttons or { { Text = "OK", Style = "primary" } }) do
		local tok = b.Style == "primary" and "AccentDark" or (b.Style == "danger" and "Danger" or "Card")
		modalButton(self, btns, b.Text, tok, i, function()
			close()
			if b.Callback then task.spawn(safe, b.Callback) end
		end)
	end
	-- [FX 29] backdrop dim + spring pop
	self:Tween(overlay, 0.25, { BackgroundTransparency = 0.45 })
	self:Tween(sc, 0.45, { Scale = self._dpi }, EASE_BACK)
	return { Close = close }
end

function Window:Confirm(title, content, onYes, onNo)
	return self:Dialog({
		Title = title, Content = content, Type = "warning", Icon = "triangle-alert",
		Buttons = {
			{ Text = "Cancel", Callback = onNo },
			{ Text = "Confirm", Style = "primary", Callback = onYes },
		},
	})
end

--- Second window shown after picking a walk: choose which movements to replace, then START
function Window:OpenAnimationPicker(data)
	-- only one picker at a time (a second click used to stack an invisible full-screen blocker)
	if self._pickerBusy then return end
	if self._pickerOverlay and self._pickerOverlay.Parent then self._pickerOverlay:Destroy() end
	self._pickerBusy = true
	local okBuild, result = pcall(function() return self:_buildAnimationPicker(data) end)
	if not okBuild then
		warn("[TacticalUI] picker error: " .. tostring(result))
		if self._pickerOverlay then pcall(function() self._pickerOverlay:Destroy() end) end
		self._pickerOverlay = nil
		self._pickerBusy = false
		self:Notify({ Title = "ERROR", Content = "Could not open the movement picker.", Type = "error", Duration = 3 })
		return
	end
	task.delay(0.4, function() self._pickerBusy = false end)
	return result
end

function Window:_buildAnimationPicker(data)
	local overlay = new("Frame", { Name = "PickerOverlay", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = FULL, Active = false, ZIndex = 100, Parent = self.Gui })
	self._pickerOverlay = overlay
	local box = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(340, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, Parent = overlay })
	corner(box, 10)
	self:Paint(box, { BackgroundColor3 = "Surface" })
	local bst = stroke(box, self.Theme.AccentDark, 1.5)
	self:Paint(bst, { Color = "AccentDark" })
	local sc = new("UIScale", { Scale = self._dpi * 0.8, Parent = box })
	padding(box, 16, 16, 16, 16)
	list(box, 12)

	-- header: thumbnail + name
	local top = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), LayoutOrder = 1, Parent = box })
	local img = new("ImageLabel", { Size = UDim2.fromOffset(64, 64), BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, Parent = top })
	corner(img, 8)
	self:Paint(img, { BackgroundColor3 = "Card" })
	setItemImage(img, data, true)
	self:Text(top, data.name, 14, "Text", Enum.Font.GothamBold, { Position = UDim2.fromOffset(76, 4), Size = UDim2.new(1, -76, 0, 38), TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Top })
	self:Text(top, "BUNDLE #" .. tostring(data.id), 10, "TextDim", Enum.Font.Code, { Position = UDim2.fromOffset(76, 46), Size = UDim2.new(1, -76, 0, 14) })
	self:Text(box, "SELECT MOVEMENTS", 11, "TextDim", Enum.Font.GothamBold, { LayoutOrder = 2 })

	-- chips
	local SLOTS = {
		{ "Walk", "walk" }, { "Run", "run" }, { "Jump", "jump" }, { "Idle", "idle" },
		{ "Fall", "fall" }, { "Climb", "climb" }, { "All", "all" },
	}
	local sel = {}
	for _, s in ipairs(SLOTS) do if s[2] ~= "all" then sel[s[2]] = true end end
	local chipsFrame = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = box })
	new("UIGridLayout", { CellPadding = UDim2.fromOffset(6, 6), CellSize = UDim2.fromOffset(72, 30), SortOrder = Enum.SortOrder.LayoutOrder, Parent = chipsFrame })
	local chips = {}
	local function allOn()
		for _, s in ipairs(SLOTS) do
			if s[2] ~= "all" and not sel[s[2]] then return false end
		end
		return true
	end
	local function renderChips()
		for key, ch in pairs(chips) do
			local on = (key == "all") and allOn() or sel[key]
			self:Tween(ch.btn, 0.15, { BackgroundColor3 = on and self.Theme.AccentDark or self.Theme.Card })
			self:Tween(ch.st, 0.15, { Color = on and self.Theme.Status or self.Theme.Border })
			self:Tween(ch.lbl, 0.15, { TextColor3 = on and self.Theme.Text or self.Theme.TextDim })
		end
	end
	for i, s in ipairs(SLOTS) do
		local key = s[2]
		local btn = new("TextButton", { Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i, Parent = chipsFrame })
		corner(btn, 6)
		self:Paint(btn, { BackgroundColor3 = "Card" })
		local st = stroke(btn, self.Theme.Border, 1)
		local lbl = self:Text(btn, string.upper(s[1]), 11, "Text", Enum.Font.GothamBold, { Size = FULL, TextXAlignment = Enum.TextXAlignment.Center })
		chips[key] = { btn = btn, st = st, lbl = lbl }
		btn.MouseButton1Click:Connect(function()
			if key == "all" then
				local v = not allOn()
				for k in pairs(sel) do sel[k] = v end
			else
				sel[key] = not sel[key]
			end
			renderChips()
		end)
	end
	renderChips()

	-- buttons
	local btns = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 4, Parent = box })
	list(btns, 8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
	local closed = false
	local function close()
		if closed then return end
		closed = true
		self:Tween(sc, 0.2, { Scale = self._dpi * 0.85 }, EASE_QUAD, DIR_IN)
		self:Tween(overlay, 0.2, { BackgroundTransparency = 1 })
		task.delay(0.22, function() overlay:Destroy() end)
	end
	modalButton(self, btns, "Cancel", "Card", 1, close)
	modalButton(self, btns, "Start", "AccentDark", 2, function()
		local slots, any = {}, false
		for k, v in pairs(sel) do
			if v then slots[k] = true any = true end
		end
		if not any then
			self:Notify({ Title = "NOTHING SELECTED", Content = "Pick at least one movement.", Type = "warning", Duration = 2.5 })
			return
		end
		if allOn() then slots.all = true end
		close()
		self:ApplyAnimation(data, slots)
	end)

	-- click outside the box closes the picker
	local backdrop = new("TextButton", { Name = "Backdrop", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = FULL, ZIndex = 0, Parent = overlay })
	backdrop.MouseButton1Click:Connect(close)
	overlay.Active = true
	-- safety net: never leave the overlay behind
	task.delay(120, function() if overlay.Parent and not closed then close() end end)

	self:Tween(overlay, 0.25, { BackgroundTransparency = 0.45 })
	self:Tween(sc, 0.45, { Scale = self._dpi }, EASE_BACK)
	return { Close = close }
end

--- Resolve the bundle's animations and push them into the character's Animate script
function Window:ApplyAnimation(data, slots)
	if self._applying then
		self:Notify({ Title = "PLEASE WAIT", Content = "Still applying the previous walk.", Type = "warning", Duration = 2 })
		return
	end
	self._applying = true
	task.spawn(function()
		local okRun, err = pcall(function()
		self:Notify({ Title = "LOADING", Content = tostring(data.name), Type = "info", Duration = 2 })
		local resolved, reason = resolveBundle(data)
		if not resolved or next(resolved) == nil then
			self:Notify({ Title = "FAILED", Content = "Could not read animations from this bundle." .. (reason and ("\n(" .. reason .. ")") or ""), Type = "error", Duration = 6 })
			return
		end
		for slot, ids in pairs(resolved) do
			if slots.all or slots[slot] then self._animState[slot] = ids end
		end
		local ok, applied = applyToCharacter(LocalPlayer and LocalPlayer.Character, resolved, slots)
		if ok then
			self:Notify({ Title = "APPLIED", Content = tostring(data.name) .. "  [" .. table.concat(applied, ", ") .. "]", Type = "success" })
		else
			self:Notify({ Title = "NOT APPLIED", Content = "No character / Animate script found (will retry on respawn).", Type = "warning" })
		end
		end)
		self._applying = false
		if not okRun then
			warn("[TacticalUI] ApplyAnimation error: " .. tostring(err))
			self:Notify({ Title = "FAILED", Content = "Unexpected error while applying.", Type = "error", Duration = 4 })
		end
	end)
end

--- Play (or stop, if already playing) an emote
function Window:_stopEmote()
	local tr = self._emoteTrack
	self._emoteTrack, self._emoteId = nil, nil
	if self._emoteConn then self._emoteConn:Disconnect() self._emoteConn = nil end
	if tr then pcall(function() tr:Stop(0.2) end) end
end

function Window:SetEmoteSpeed(v)
	self._emoteSpeed = v
	local tr = self._emoteTrack
	if tr then pcall(function() tr:AdjustSpeed(v) end) end
end

function Window:_watchEmote(track, hum)
	if self._emoteConn then self._emoteConn:Disconnect() end
	self._emoteConn = RunService.Heartbeat:Connect(function()
		if self._emoteTrack ~= track then return end
		if not hum.Parent or hum.Health <= 0 then self:_stopEmote() return end
		if self._emoteKeep then
			if not track.IsPlaying then
				pcall(function() track:Play(0.15) track:AdjustSpeed(self._emoteSpeed) end)
			end
		elseif hum.MoveDirection.Magnitude > 0.1 or hum.Jump then
			self:_stopEmote()
		end
	end)
end

function Window:PlayEmote(data)
	local char = LocalPlayer and LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		self:Notify({ Title = "NO CHARACTER", Type = "warning", Duration = 2 })
		return
	end
	if self._emoteTrack then
		local same = (self._emoteId == data.id)
		self:_stopEmote()
		if same then return end
	end
	task.spawn(function()
		local track
		-- own looped track (Action priority): keeps playing while moving
		local obj = loadAsset(data.id)
		local anim = obj and (obj:IsA("Animation") and obj or obj:FindFirstChildWhichIsA("Animation", true))
		if anim then
			local animator = hum:FindFirstChildOfClass("Animator") or hum
			local ok2, t = pcall(function() return animator:LoadAnimation(anim) end)
			if ok2 and t then
				t.Priority = Enum.AnimationPriority.Action
				t.Looped = true
				t:Play(0.15)
				local t0 = os.clock()
				while t.Length == 0 and os.clock() - t0 < 2 do task.wait(0.05) end
				if t.Length > 0 then track = t else pcall(function() t:Stop(0) end) end
			end
		end
		-- fallback: engine emote
		if not track then
			local ok, a, b = pcall(function() return hum:PlayEmoteAndGetAnimTrackById(data.id) end)
			if ok then
				if typeof(a) == "Instance" and a:IsA("AnimationTrack") then
					track = a
				elseif typeof(b) == "Instance" and b:IsA("AnimationTrack") then
					track = b
				end
			end
		end
		if track then
			self._emoteTrack, self._emoteId = track, data.id
			pcall(function() track:AdjustSpeed(self._emoteSpeed) end)
			self:_watchEmote(track, hum)
			self:Notify({ Title = "EMOTE", Content = tostring(data.name), Type = "success", Duration = 1.5 })
		else
			self:Notify({ Title = "FAILED", Content = "Could not play this emote.", Type = "error", Duration = 2.5 })
		end
	end)
end

------------------------------------------------------------------------
-- Settings page (hidden tab, opened from the header gear button)
------------------------------------------------------------------------
function Window:_buildSettings()
	local st = self:_makeTab({ Title = "Settings" }, true)
	self._settings = st

	local keys = st:AddSection({ Title = "Window Key", Icon = "keyboard" })
	keys:AddLabel("Type a letter: pressing it on the keyboard opens / closes the window.")
	local keyInput
	keyInput = keys:AddInput({
		Title = "Toggle Key", Placeholder = "e.g. K", Default = charFromKey(self.ToggleKey), Flag = "windowkey",
		Callback = function(text)
			local k = keyFromChar(text)
			if k then
				self.ToggleKey = k
				keyInput:Set(charFromKey(k), true)
				self:Notify({ Title = "KEY SET", Content = "Window key is now " .. charFromKey(k), Type = "success", Duration = 2 })
			else
				keyInput:Set(charFromKey(self.ToggleKey), true)
				self:Notify({ Title = "INVALID KEY", Content = "Use a single letter or digit.", Type = "warning", Duration = 2 })
			end
		end,
	})

	local look = st:AddSection({ Title = "Appearance", Icon = "palette" })
	local names, map, swatches = {}, {}, {}
	for _, a in ipairs(ACCENTS) do
		table.insert(names, a[1])
		map[a[1]] = a[2]
		swatches[a[1]] = H(a[2])
	end
	look:AddDropdown({
		Title = "UI Color", Options = names, Colors = swatches, Default = "OP Violet", Flag = "uicolor",
		Callback = function(name)
			if map[name] then self:SetAccent(map[name]) end
		end,
	})
	look:AddSlider({ Title = "UI Scale", Min = 0.7, Max = 1.3, Step = 0.05, Default = 1, Callback = function(v) self:SetScale(v) end })

	look:AddDropdown({
		Title = "Style", Options = { "OP / OG", "Tactical", "Desert", "Stealth" }, Default = "OP / OG", Flag = "uistyle",
		Callback = function(name)
			local key = (name == "OP / OG") and "OP" or name
			if Library.Themes[key] then self:SetTheme(key) end
		end,
	})
	look:AddSlider({
		Title = "Border Spin Speed", Min = 0, Max = 150, Step = 5, Default = 40, Flag = "spinspeed",
		Callback = function(v) self._spinSpeed = v end,
	})

	local bgSec = st:AddSection({ Title = "Background Image", Icon = "image" })
	bgSec:AddLabel("Paste an image ID to show it behind the buttons. Leave empty to remove.")
	bgSec:AddInput({
		Title = "Image ID", Placeholder = "e.g. 6895079853", Flag = "bgimage",
		Callback = function(text)
			self:SetBackgroundImage(text)
		end,
	})
	bgSec:AddSlider({
		Title = "Image Transparency", Min = 0, Max = 1, Step = 0.05, Default = 0.5, Flag = "bgtrans",
		Callback = function(v) self:SetBackgroundTransparency(v) end,
	})
end

------------------------------------------------------------------------
-- State / Config / Presets  (in-memory + guarded file save)
------------------------------------------------------------------------
function Window:GetConfig()
	local out = {}
	for flag, f in pairs(self.Flags) do
		local ok, v = pcall(f.Get)
		if ok then out[flag] = v end
	end
	return out
end

function Window:LoadConfig(cfg)
	for flag, v in pairs(cfg or {}) do
		local f = self.Flags[flag]
		if f then pcall(f.Set, v) end
	end
end

local function cleanName(n) return (tostring(n):gsub("[^%w_%-]", "_")) end

function Window:SavePreset(name)
	name = cleanName(name)
	local cfg = self:GetConfig()
	self.Presets[name] = cfg
	pcall(function()
		if writefile and self.ConfigFolder then
			if makefolder and isfolder and not isfolder(self.ConfigFolder) then makefolder(self.ConfigFolder) end
			writefile(self.ConfigFolder .. "/" .. name .. ".json", HttpService:JSONEncode(cfg))
		end
	end)
	return cfg
end

function Window:LoadPreset(name)
	name = cleanName(name)
	local cfg = self.Presets[name]
	if not cfg then
		pcall(function()
			if readfile and isfile and isfile(self.ConfigFolder .. "/" .. name .. ".json") then
				cfg = HttpService:JSONDecode(readfile(self.ConfigFolder .. "/" .. name .. ".json"))
			end
		end)
	end
	if cfg then self:LoadConfig(cfg) return true end
	return false
end

function Window:DeletePreset(name)
	name = cleanName(name)
	self.Presets[name] = nil
	pcall(function()
		if delfile and isfile and isfile(self.ConfigFolder .. "/" .. name .. ".json") then
			delfile(self.ConfigFolder .. "/" .. name .. ".json")
		end
	end)
end

function Window:ListPresets()
	local seen, out = {}, {}
	for n in pairs(self.Presets) do seen[n] = true end
	pcall(function()
		if listfiles and isfolder and isfolder(self.ConfigFolder) then
			for _, path in ipairs(listfiles(self.ConfigFolder)) do
				local n = path:match("([^/\\]+)%.json$")
				if n then seen[n] = true end
			end
		end
	end)
	for n in pairs(seen) do table.insert(out, n) end
	table.sort(out)
	return out
end

------------------------------------------------------------------------
-- ✦ AVATAR HUB  (outfit / body / clothes / accessories / shape / 65 FX)
--   Everything is CLIENT-SIDE: you see it, other players usually do not.
------------------------------------------------------------------------
do
	local Players = game:GetService("Players")
	local MarketplaceService = game:GetService("MarketplaceService")

	local function charAndHum()
		local c = LocalPlayer and LocalPlayer.Character
		return c, c and c:FindFirstChildOfClass("Humanoid")
	end

	-- AssetTypeId -> HumanoidDescription field
	local TYPE_FIELD = {
		[17] = "Head", [18] = "Face", [27] = "Torso", [28] = "RightArm", [29] = "LeftArm", [30] = "LeftLeg", [31] = "RightLeg",
		[8] = "HatAccessory", [41] = "HairAccessory", [42] = "FaceAccessory", [43] = "NeckAccessory", [44] = "ShouldersAccessory",
		[45] = "FrontAccessory", [46] = "BackAccessory", [47] = "WaistAccessory", [11] = "Shirt", [12] = "Pants", [2] = "GraphicTShirt",
	}
	local CLOTH_CLASS = { Shirt = "Shirt", Pants = "Pants", GraphicTShirt = "ShirtGraphic" }
	local BODY_FIELDS = { Head = true, Torso = true, LeftArm = true, RightArm = true, LeftLeg = true, RightLeg = true }

	local function descSet(desc, field, id, add)
		if field:find("Accessory$") then
			local cur = tostring(desc[field] or "")
			if id == 0 then desc[field] = ""
			elseif add and cur ~= "" and cur ~= "0" then desc[field] = cur .. "," .. id
			else desc[field] = tostring(id) end
		else
			desc[field] = id
		end
	end

	local function applyDescriptionObject(win, desc)
		local _, hum = charAndHum()
		if not hum then return false, "no character" end
		for _, m in ipairs({ "ApplyDescriptionClientServer", "ApplyDescription" }) do
			local ok = pcall(function() hum[m](hum, desc) end)
			if ok then
				task.wait(0.25)
				win:_afterAvatarChange()
				return true
			end
		end
		return false, "ApplyDescription is blocked here"
	end

	local function applyDescription(win, mutate)
		local _, hum = charAndHum()
		if not hum then return false, "no character" end
		local ok, desc = pcall(function() return hum:GetAppliedDescription() end)
		if not ok or not desc then return false, "could not read avatar" end
		local okm, err = pcall(mutate, desc)
		if not okm then return false, tostring(err) end
		return applyDescriptionObject(win, desc)
	end

	local function applyClothing(field, id)
		local c = charAndHum()
		if not c then return false end
		local cls = CLOTH_CLASS[field]
		local obj = loadAsset(id)
		local item = obj and (obj:IsA(cls) and obj or obj:FindFirstChildWhichIsA(cls, true))
		if not item then return false end
		for _, ch in ipairs(c:GetChildren()) do
			if ch:IsA(cls) then ch:Destroy() end
		end
		item:Clone().Parent = c
		return true
	end

	local function applyAccessory(id, replaceSame)
		local c, hum = charAndHum()
		if not hum then return false end
		local obj = loadAsset(id)
		local acc = obj and (obj:IsA("Accessory") and obj or obj:FindFirstChildWhichIsA("Accessory", true))
		if not acc then return false end
		acc = acc:Clone()
		if replaceSame then
			for _, a in ipairs(c:GetChildren()) do
				if a:IsA("Accessory") and a.AccessoryType == acc.AccessoryType then a:Destroy() end
			end
		end
		hum:AddAccessory(acc)
		return true
	end

	local function applyFace(id)
		local c = charAndHum()
		local head = c and c:FindFirstChild("Head")
		if not head then return false end
		local obj = loadAsset(id)
		local d = obj and (obj:IsA("Decal") and obj or obj:FindFirstChildWhichIsA("Decal", true))
		if not d then return false end
		local face = head:FindFirstChildOfClass("Decal")
		if face then face.Texture = d.Texture else d:Clone().Parent = head end
		return true
	end

	-- best-effort R15 limb swap when ApplyDescription is not allowed
	local function replaceMeshParts(win, id)
		local c = charAndHum()
		local obj = c and loadAsset(id)
		if not obj then return false end
		local changed = false
		for _, np in ipairs(obj:GetDescendants()) do
			if np:IsA("MeshPart") then
				local old = c:FindFirstChild(np.Name)
				if old and old:IsA("BasePart") then
					local new2 = np:Clone()
					new2.Anchored = false
					new2.CFrame = old.CFrame
					for _, ch in ipairs(old:GetChildren()) do
						if (ch:IsA("Attachment") or ch:IsA("Motor6D") or ch:IsA("Weld") or ch:IsA("WeldConstraint")) and not new2:FindFirstChild(ch.Name) then
							ch.Parent = new2
						end
					end
					new2.Parent = c
					for _, j in ipairs(c:GetDescendants()) do
						if j:IsA("JointInstance") or j:IsA("WeldConstraint") then
							if j.Part0 == old then j.Part0 = new2 end
							if j.Part1 == old then j.Part1 = new2 end
						end
					end
					old:Destroy()
					changed = true
				end
			end
		end
		if changed then win:_afterAvatarChange() end
		return changed
	end

	local function applyField(win, field, id, add)
		id = tonumber(id)
		if not id then return false, "ID must be a number" end
		if CLOTH_CLASS[field] then
			if id == 0 then
				local c = charAndHum()
				if c then for _, ch in ipairs(c:GetChildren()) do if ch:IsA(CLOTH_CLASS[field]) then ch:Destroy() end end end
				return true
			end
			if applyClothing(field, id) then return true end
		elseif field:find("Accessory$") then
			if id ~= 0 and applyAccessory(id, not add) then return true end
		elseif field == "Face" then
			if id ~= 0 and applyFace(id) then return true end
		end
		local ok, err = applyDescription(win, function(d) descSet(d, field, id, add) end)
		if ok then return true end
		if BODY_FIELDS[field] and id ~= 0 and replaceMeshParts(win, id) then return true end
		return false, err
	end

	local function applyBundle(win, bundleId)
		bundleId = tonumber(bundleId)
		if not bundleId then return false, "ID must be a number" end
		local items = fetchBundleItems(bundleId)
		if #items == 0 then return false, "bundle not found" end
		local n = 0
		for _, it in ipairs(items) do
			local ok, info = pcall(function() return MarketplaceService:GetProductInfo(it.id) end)
			local field = ok and info and TYPE_FIELD[info.AssetTypeId]
			if field and applyField(win, field, it.id, true) then n += 1 end
		end
		if n == 0 then return false, "no wearable parts in this bundle" end
		return true
	end

	local function copyUser(win, who)
		local uid = tonumber(who)
		if not uid then
			local ok, res = pcall(function() return Players:GetUserIdFromNameAsync(who) end)
			if not ok then return false, "user not found" end
			uid = res
		end
		local ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(uid) end)
		if not ok or not desc then return false, "could not load outfit" end
		return applyDescriptionObject(win, desc)
	end

	local PACKAGES = {
		{ "Korblox Deathspeaker (Right Leg)", { RightLeg = 139607718 } },
		{ "Headless Horseman (Head)", { Head = 134082579 } },
		{ "Korblox + Headless (OP Combo)", { RightLeg = 139607718, Head = 134082579 } },
	}

	local SKINS = {
		{ "Natural Light", "#F2C9A0" }, { "Tan", "#C68E5B" }, { "Brown", "#8D5524" }, { "Deep", "#4A2C17" },
		{ "Pure White", "#FFFFFF" }, { "Jet Black", "#0B0B0B" }, { "Neon Cyan", "#00F5D4" }, { "Neon Pink", "#FF2E97" },
		{ "Neon Green", "#39FF14" }, { "Violet", "#8B5CF6" }, { "Gold", "#FFD700" }, { "Blood Red", "#B3001B" },
		{ "Ice Blue", "#A5E8FF" }, { "Zombie Green", "#7BA05B" },
	}

	local function setSkin(color)
		local c = charAndHum()
		if not c then return false, "no character" end
		local bc = c:FindFirstChildOfClass("BodyColors")
		if bc then
			bc.HeadColor3 = color
			bc.TorsoColor3 = color
			bc.LeftArmColor3 = color
			bc.RightArmColor3 = color
			bc.LeftLegColor3 = color
			bc.RightLegColor3 = color
		end
		for _, p in ipairs(c:GetChildren()) do
			if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.Color = color end
		end
		return true
	end

	--------------------------------------------------------------------
	-- 65 visual effects (data-driven)
	--------------------------------------------------------------------
	local TEX = {
		spark = "rbxasset://textures/particles/sparkles_main.dds",
		fire = "rbxasset://textures/particles/fire_main.dds",
		smoke = "rbxasset://textures/particles/smoke_main.dds",
	}
	local FX, FX_ORDER = {}, {}
	local function add(name, spec) spec.name = name FX[name] = spec table.insert(FX_ORDER, name) end
	local function aura(name, c1, c2, o)
		o = o or {}
		add(name, {
			kind = "aura", c1 = H(c1), c2 = H(c2), tex = TEX[o.tex or "spark"], rate = o.rate or 45, speed = o.speed or 4,
			size = o.size or 1.5, life = o.life or 1.4, accel = o.accel or Vector3.new(0, 3, 0), spread = o.spread or 180,
			rot = o.rot or 80, emission = o.emission or 1,
		})
	end
	local function light(name, c, o)
		o = o or {}
		add(name, { kind = "light", color = H(c), mode = o.mode or "static", brightness = o.b or 3, range = o.range or 16 })
	end
	local function outline(name, fill, line, o)
		o = o or {}
		add(name, { kind = "highlight", fill = H(fill), line = H(line), fillT = o.fillT or 1, mode = o.mode or "static" })
	end
	local function mat(name, material, color, o)
		o = o or {}
		add(name, { kind = "material", material = material, color = H(color), reflect = o.reflect or 0, transparency = o.transparency, mode = o.mode or "static" })
	end
	local function trail(name, c1, c2, rainbow)
		add(name, { kind = "trail", c1 = H(c1), c2 = H(c2), rainbow = rainbow })
	end
	local function orbit(name, variant, c)
		add(name, { kind = "orbit", variant = variant, color = H(c) })
	end
	local function combo(name, list) add(name, { kind = "combo", list = list }) end

	-- 28 auras
	aura("Fire Aura", "#FF5A00", "#FFD000", { tex = "fire", rate = 60, size = 2.4, speed = 3, spread = 30, accel = Vector3.new(0, 6, 0) })
	aura("Ice Aura", "#BFEFFF", "#4FC3F7", { speed = 2, accel = Vector3.new(0, -1, 0) })
	aura("Lightning Aura", "#FFFFFF", "#7DD3FC", { rate = 80, speed = 14, life = 0.35, size = 1.2, rot = 400 })
	aura("Void Aura", "#2B0A4D", "#000000", { tex = "smoke", emission = 0, size = 3.2, rate = 35, accel = Vector3.new(0, 2, 0) })
	aura("Holy Aura", "#FFF8DC", "#FFD700", { speed = 3, accel = Vector3.new(0, 5, 0), size = 1.4 })
	aura("Toxic Aura", "#39FF14", "#0B6623", { tex = "smoke", emission = 0.6, size = 2.6 })
	aura("Blood Aura", "#8B0000", "#FF1A1A", { tex = "smoke", emission = 0.3 })
	aura("Galaxy Aura", "#7C3AED", "#38BDF8", { rate = 70, accel = Vector3.new(0, 0, 0), speed = 6, size = 1.1, life = 2 })
	aura("Sakura Petals", "#FFC0CB", "#FF69B4", { accel = Vector3.new(0, -3, 0), speed = 2, life = 3, size = 1.3 })
	aura("Gold Dust", "#FFD700", "#FFF1A8", { rate = 80, speed = 2, size = 0.6, accel = Vector3.new(0, 1, 0) })
	aura("Emerald Dust", "#00FF88", "#0FA968", { rate = 70, speed = 2, size = 0.7 })
	aura("Cyber Cyan", "#00F5FF", "#0066FF", { accel = Vector3.new(0, 4, 0) })
	aura("Magenta Pulse", "#FF00E5", "#7A00FF", { rate = 55 })
	aura("Shadow Smoke", "#111111", "#000000", { tex = "smoke", emission = 0, size = 3.5, rate = 30 })
	aura("Soul Flames", "#00FFFF", "#0077FF", { tex = "fire", size = 2.2, accel = Vector3.new(0, 5, 0), spread = 30 })
	aura("Hellfire", "#FF0000", "#FF6A00", { tex = "fire", size = 3, rate = 70, spread = 35, accel = Vector3.new(0, 7, 0) })
	aura("Matrix Rain", "#00FF41", "#008F11", { accel = Vector3.new(0, -8, 0), speed = 1, size = 0.8, rate = 90 })
	aura("Snowfall", "#FFFFFF", "#DDEEFF", { accel = Vector3.new(0, -2, 0), size = 0.5, life = 3, rate = 60 })
	aura("Embers", "#FF4500", "#FFB700", { accel = Vector3.new(0, 5, 0), size = 0.4, rate = 90, life = 2 })
	aura("Stardust", "#FFFFFF", "#FFE066", { speed = 8, accel = Vector3.new(0, 0, 0), life = 1.6, size = 0.8 })
	aura("Plasma", "#FF00AA", "#00AAFF", { speed = 5, size = 2, rot = 200 })
	aura("Storm Cloud", "#3A4A5C", "#9FB4C8", { tex = "smoke", emission = 0.2, rate = 30, accel = Vector3.new(0, 1, 0) })
	aura("Angelic Light", "#FFFFFF", "#FFFBEA", { accel = Vector3.new(0, 7, 0), speed = 2, size = 2.2, rate = 35 })
	aura("Demonic Rage", "#FF0033", "#1A0000", { emission = 0.6, accel = Vector3.new(0, 6, 0), speed = 5 })
	aura("Radioactive", "#B6FF00", "#39FF14", { speed = 3, size = 1.6 })
	aura("Aurora", "#00FF9C", "#B14DFF", { accel = Vector3.new(0, 4, 0), life = 2.2, size = 2 })
	aura("Lava", "#FF3C00", "#FFA200", { tex = "smoke", size = 2.8, rate = 25, accel = Vector3.new(0, 2, 0) })
	aura("Water Bubbles", "#7DD3FC", "#E0F7FF", { accel = Vector3.new(0, 3, 0), size = 0.9, speed = 2 })
	-- 8 lights
	light("Neon Blue Glow", "#00BFFF")
	light("Neon Pink Glow", "#FF2E97")
	light("Neon Green Glow", "#39FF14")
	light("Blood Light", "#FF0022", { mode = "pulse" })
	light("Gold Light", "#FFD700")
	light("Violet Pulse", "#A855F7", { mode = "pulse" })
	light("RGB Strobe Light", "#FFFFFF", { mode = "rgb" })
	light("Police Strobe", "#FF0000", { mode = "police" })
	-- 8 outlines / highlights
	outline("Cyan Outline", "#00F5FF", "#00F5FF")
	outline("Magenta Outline", "#FF00E5", "#FF00E5")
	outline("Gold Outline", "#FFD700", "#FFD700")
	outline("Red Glow Fill", "#FF0022", "#FF4D6D", { fillT = 0.5 })
	outline("Hologram Green", "#00FF7F", "#00FF7F", { fillT = 0.6 })
	outline("RGB Outline", "#FFFFFF", "#FFFFFF", { mode = "rgb" })
	outline("Ghost White Fill", "#FFFFFF", "#FFFFFF", { fillT = 0.7 })
	outline("Violet Aura Fill", "#8B5CF6", "#C084FC", { fillT = 0.55 })
	-- 9 body materials
	mat("Neon White Body", Enum.Material.Neon, "#FFFFFF")
	mat("Gold Statue", Enum.Material.Metal, "#FFD700", { reflect = 0.3 })
	mat("Ice Statue", Enum.Material.Ice, "#A5E8FF")
	mat("Glass Man", Enum.Material.Glass, "#CFEFFF", { transparency = 0.4 })
	mat("Ghost", Enum.Material.SmoothPlastic, "#FFFFFF", { transparency = 0.6 })
	mat("Obsidian", Enum.Material.Slate, "#0A0A12")
	mat("Chrome", Enum.Material.Metal, "#D9E2EC", { reflect = 0.6 })
	mat("Rainbow Neon", Enum.Material.Neon, "#FFFFFF", { mode = "rgb" })
	mat("Hologram Body", Enum.Material.ForceField, "#00E5FF")
	-- 4 trails
	trail("Rainbow Trail", "#FF0000", "#0000FF", true)
	trail("Fire Trail", "#FF5A00", "#FFD000")
	trail("Violet Trail", "#8B5CF6", "#00F5D4")
	trail("Gold Trail", "#FFD700", "#FFF1A8")
	-- 4 orbitals
	orbit("Halo", "halo", "#FFD60A")
	orbit("Orbiting Orbs", "orbs", "#A855F7")
	orbit("Rune Circle", "rune", "#00F5D4")
	orbit("Dual Rings", "dual", "#FF00E5")
	-- 4 combos
	combo("OP MODE (Galaxy+Violet)", { "Galaxy Aura", "Violet Pulse", "Violet Aura Fill" })
	combo("OG GOLD (Dust+Halo)", { "Gold Dust", "Gold Light", "Gold Outline", "Halo" })
	combo("GOD MODE", { "Holy Aura", "Halo", "Gold Light" })
	combo("DEMON KING", { "Demonic Rage", "Blood Light", "Red Glow Fill" })

	local function buildFx(self, spec, objs, conns, undo)
		local char = charAndHum()
		if not char then return end
		local root = char:FindFirstChild("HumanoidRootPart")
		local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root
		local head = char:FindFirstChild("Head") or root
		if not (root and torso) then return end
		local sc = self._fxScale or 1
		local function keep(i) table.insert(objs, i) return i end
		local k = spec.kind

		if k == "aura" then
			keep(new("ParticleEmitter", {
				Texture = spec.tex, Color = ColorSequence.new(spec.c1, spec.c2), LightEmission = spec.emission,
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, spec.size * sc), NumberSequenceKeypoint.new(1, 0) }),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) }),
				Lifetime = NumberRange.new(spec.life * 0.7, spec.life), Rate = spec.rate * sc,
				Speed = NumberRange.new(spec.speed * 0.5, spec.speed), SpreadAngle = Vector2.new(spec.spread, spec.spread),
				Acceleration = spec.accel, RotSpeed = NumberRange.new(-spec.rot, spec.rot), Rotation = NumberRange.new(0, 360),
				Parent = torso,
			}))
		elseif k == "light" then
			local l = keep(new("PointLight", { Color = spec.color, Brightness = spec.brightness, Range = spec.range * sc, Shadows = false, Parent = root }))
			if spec.mode == "pulse" then
				local tw = TweenService:Create(l, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Brightness = spec.brightness * 0.2 })
				tw:Play()
				table.insert(undo, function() tw:Cancel() end)
			elseif spec.mode == "rgb" then
				table.insert(conns, RunService.Heartbeat:Connect(function() l.Color = Color3.fromHSV((os.clock() * 0.4) % 1, 1, 1) end))
			elseif spec.mode == "police" then
				table.insert(conns, RunService.Heartbeat:Connect(function()
					l.Color = (math.floor(os.clock() * 6) % 2 == 0) and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(0, 80, 255)
				end))
			end
		elseif k == "highlight" then
			local h = keep(new("Highlight", {
				Adornee = char, FillColor = spec.fill, OutlineColor = spec.line, FillTransparency = spec.fillT,
				OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.Occluded, Parent = char,
			}))
			if spec.mode == "rgb" then
				table.insert(conns, RunService.Heartbeat:Connect(function()
					local c = Color3.fromHSV((os.clock() * 0.4) % 1, 1, 1)
					h.OutlineColor, h.FillColor = c, c
				end))
			end
		elseif k == "material" then
			local saved = {}
			for _, p in ipairs(char:GetDescendants()) do
				if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
					table.insert(saved, { p, p.Material, p.Color, p.Transparency, p.Reflectance })
					p.Material = spec.material
					p.Color = spec.color
					p.Reflectance = spec.reflect
					if spec.transparency then p.Transparency = spec.transparency end
				end
			end
			table.insert(undo, function()
				for _, sv in ipairs(saved) do
					if sv[1].Parent then sv[1].Material, sv[1].Color, sv[1].Transparency, sv[1].Reflectance = sv[2], sv[3], sv[4], sv[5] end
				end
			end)
			if spec.mode == "rgb" then
				table.insert(conns, RunService.Heartbeat:Connect(function()
					local c = Color3.fromHSV((os.clock() * 0.4) % 1, 1, 1)
					for _, sv in ipairs(saved) do if sv[1].Parent then sv[1].Color = c end end
				end))
			end
		elseif k == "trail" then
			local a0 = keep(new("Attachment", { Position = Vector3.new(0, 1, 0), Parent = root }))
			local a1 = keep(new("Attachment", { Position = Vector3.new(0, -1, 0), Parent = root }))
			local seq = spec.rainbow and ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)), ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 200, 0)),
				ColorSequenceKeypoint.new(0.4, Color3.fromRGB(0, 255, 100)), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(0, 200, 255)),
				ColorSequenceKeypoint.new(0.8, Color3.fromRGB(120, 0, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 200)),
			}) or ColorSequence.new(spec.c1, spec.c2)
			keep(new("Trail", {
				Attachment0 = a0, Attachment1 = a1, Color = seq, Lifetime = 0.8, LightEmission = 1,
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
				WidthScale = NumberSequence.new(sc), Parent = root,
			}))
		elseif k == "orbit" then
			local folder = keep(new("Folder", { Name = "OPFX_Orbit", Parent = char }))
			local function part(size, shape)
				return new("Part", {
					Size = size, Shape = shape, Material = Enum.Material.Neon, Color = spec.color, Anchored = true, CanCollide = false,
					CanQuery = false, CanTouch = false, CastShadow = false, Massless = true, Parent = folder,
				})
			end
			local v, items = spec.variant, {}
			local CYL = Enum.PartType.Cylinder
			if v == "halo" then
				items[1] = part(Vector3.new(0.18, 2.4 * sc, 2.4 * sc), CYL)
			elseif v == "orbs" then
				for i = 1, 4 do items[i] = part(Vector3.new(0.7 * sc, 0.7 * sc, 0.7 * sc), Enum.PartType.Ball) end
			elseif v == "rune" then
				items[1] = part(Vector3.new(0.1, 7 * sc, 7 * sc), CYL)
				items[2] = part(Vector3.new(0.1, 5 * sc, 5 * sc), CYL)
			else
				items[1] = part(Vector3.new(0.15, 5 * sc, 5 * sc), CYL)
				items[2] = part(Vector3.new(0.15, 5 * sc, 5 * sc), CYL)
			end
			table.insert(conns, RunService.Heartbeat:Connect(function()
				if not root.Parent then return end
				local t = os.clock()
				if v == "halo" then
					items[1].CFrame = (head.CFrame * CFrame.new(0, 1.4, 0)) * CFrame.Angles(0, t * 2, 0) * CFrame.Angles(0, 0, math.rad(90))
				elseif v == "orbs" then
					for i, o in ipairs(items) do
						local a = t * 2 + i * (math.pi / 2)
						o.CFrame = root.CFrame * CFrame.new(math.cos(a) * 3 * sc, math.sin(t * 1.5 + i) * 1.2, math.sin(a) * 3 * sc)
					end
				elseif v == "rune" then
					local base = root.CFrame * CFrame.new(0, -2.9, 0)
					items[1].CFrame = base * CFrame.Angles(0, t, 0) * CFrame.Angles(0, 0, math.rad(90))
					items[2].CFrame = base * CFrame.Angles(0, -t * 1.4, 0) * CFrame.Angles(0, 0, math.rad(90))
				else
					items[1].CFrame = root.CFrame * CFrame.Angles(0, t * 2, math.rad(60))
					items[2].CFrame = root.CFrame * CFrame.Angles(0, -t * 2, math.rad(-60))
				end
			end))
		end
	end

	function Window:_applyFx(name)
		local spec = FX[name]
		if not spec then return end
		if spec.kind == "combo" then
			for _, n in ipairs(spec.list) do self:_applyFx(n) end
			return
		end
		if self._fxActive[name] then return end
		local rec = { objs = {}, conns = {}, undo = {} }
		self._fxActive[name] = rec
		table.insert(self._fxOrder, name)
		local ok, err = pcall(buildFx, self, spec, rec.objs, rec.conns, rec.undo)
		if not ok then warn("[TacticalUI] FX '" .. name .. "' failed: " .. tostring(err)) end
	end

	function Window:_clearFx()
		for i = #self._fxOrder, 1, -1 do
			local rec = self._fxActive[self._fxOrder[i]]
			if rec then
				for _, c in ipairs(rec.conns) do c:Disconnect() end
				for j = #rec.undo, 1, -1 do pcall(rec.undo[j]) end
				for _, o in ipairs(rec.objs) do pcall(function() o:Destroy() end) end
			end
		end
		self._fxActive, self._fxOrder = {}, {}
	end

	function Window:SetFx(name)
		if not FX[name] then return end
		if not self._fxStack then
			self:_clearFx()
			self._fxWanted = {}
		end
		table.insert(self._fxWanted, name)
		self:_applyFx(name)
	end

	function Window:RefreshFx()
		self:_clearFx()
		for _, n in ipairs(self._fxWanted) do self:_applyFx(n) end
	end

	function Window:ClearFx()
		self:_clearFx()
		self._fxWanted = {}
	end

	function Window:_afterAvatarChange()
		local c = LocalPlayer and LocalPlayer.Character
		if c and next(self._animState) ~= nil then pcall(applyToCharacter, c, self._animState, { all = true }) end
		if #self._fxWanted > 0 then self:RefreshFx() end
	end

	--------------------------------------------------------------------
	-- UI
	--------------------------------------------------------------------
	function Window:AddAvatarHub(o)
		o = o or {}
		local win = self
		win._fxActive, win._fxOrder, win._fxWanted = {}, {}, {}
		win._fxScale, win._fxRespawn, win._fxStack = 1, true, false
		win._avatarOps, win._avatarRespawn = {}, true
		win._scaleVals, win._skinColor = {}, nil

		task.spawn(function()
			local _, hum = charAndHum()
			if hum then pcall(function() win._origDesc = hum:GetAppliedDescription() end) end
		end)

		local function replayShape()
			local c, hum = charAndHum()
			if not hum then return end
			for name, v in pairs(win._scaleVals) do
				local nv = hum:FindFirstChild(name)
				if nv then nv.Value = v end
			end
			if win._skinColor then setSkin(win._skinColor) end
		end

		-- apply now + remember (replayed after respawn)
		local function run(label, fn)
			task.spawn(function()
				local ok, res, err = pcall(fn)
				if ok and res then
					table.insert(win._avatarOps, fn)
					win:Notify({ Title = "AVATAR", Content = label, Type = "success", Duration = 2 })
				else
					local msg = ok and (err or "Could not apply") or tostring(res)
					win:Notify({ Title = "FAILED", Content = tostring(msg):sub(1, 90), Type = "error", Duration = 3.5 })
				end
			end)
		end

		win.Maid:Add(LocalPlayer.CharacterAdded:Connect(function()
			task.wait(1.6)
			if win._avatarRespawn then
				for _, fn in ipairs(win._avatarOps) do pcall(fn) end
				replayShape()
			end
			if win._fxRespawn then win:RefreshFx() end
		end))

		local tab = win:AddTab({ Title = o.Title or "Avatar Hub", Icon = o.Icon or "user", Badge = o.Badge or "OP" })

		-- ============ OUTFIT ============
		local outfit = tab:AddSubTab({ Title = "Outfit", Icon = "shirt" })
		local s1 = outfit:AddSection({ Title = "Copy / Restore", Icon = "copy" })
		s1:AddLabel("Press Enter after typing. Changes are client-side (you see them).")
		s1:AddInput({ Title = "Copy outfit from user", Placeholder = "username or UserId", Callback = function(t)
			if t and t ~= "" then run("Outfit copied", function() return copyUser(win, t) end) end
		end })
		s1:AddInput({ Title = "Apply bundle by ID", Placeholder = "bundle ID", Callback = function(t)
			if t and t ~= "" then run("Bundle applied", function() return applyBundle(win, t) end) end
		end })
		s1:AddButton({ Title = "Restore my original look", Icon = "rotate-ccw", Callback = function()
			task.spawn(function()
				if not win._origDesc then
					win:Notify({ Title = "NO BACKUP", Content = "Original look was not saved.", Type = "warning", Duration = 2.5 })
					return
				end
				win._avatarOps = {}
				win._scaleVals, win._skinColor = {}, nil
				local ok, err = applyDescriptionObject(win, win._origDesc)
				win:Notify({ Title = ok and "RESTORED" or "FAILED", Content = ok and "Original look back." or tostring(err), Type = ok and "success" or "error", Duration = 2.5 })
			end)
		end })
		s1:AddToggle({ Title = "Keep avatar changes after respawn", Default = true, Flag = "avatarrespawn", Callback = function(v) win._avatarRespawn = v == true end })

		local s2 = outfit:AddSection({ Title = "Korblox & Packages", Icon = "package" })
		local pkgNames = {}
		for _, p in ipairs(PACKAGES) do table.insert(pkgNames, p[1]) end
		s2:AddDropdown({ Title = "Package", Options = pkgNames, Callback = function(name)
			for _, p in ipairs(PACKAGES) do
				if p[1] == name then
					run(name, function()
						for field, id in pairs(p[2]) do
							local ok, err = applyField(win, field, id, false)
							if not ok then return false, err end
						end
						return true
					end)
				end
			end
		end })
		s2:AddLabel("More packages: paste any bundle ID in 'Apply bundle by ID' above.")

		-- ============ BODY ============
		local body = tab:AddSubTab({ Title = "Body", Icon = "user" })
		local b1 = body:AddSection({ Title = "Body Parts (asset ID, 0 = remove)", Icon = "person-standing" })
		for _, row in ipairs({
			{ "Head", "Head" }, { "Torso", "Torso" }, { "Left Arm", "LeftArm" }, { "Right Arm", "RightArm" },
			{ "Left Leg", "LeftLeg" }, { "Right Leg", "RightLeg" }, { "Face", "Face" },
		}) do
			b1:AddInput({ Title = row[1], Placeholder = "asset ID", Callback = function(t)
				if t and t ~= "" then run(row[1] .. " applied", function() return applyField(win, row[2], t, false) end) end
			end })
		end

		-- ============ CLOTHES ============
		local clothes = tab:AddSubTab({ Title = "Clothes", Icon = "shirt" })
		local c1 = clothes:AddSection({ Title = "Clothing (asset ID, 0 = remove)", Icon = "shirt" })
		for _, row in ipairs({ { "Shirt", "Shirt" }, { "Pants", "Pants" }, { "T-Shirt", "GraphicTShirt" } }) do
			c1:AddInput({ Title = row[1], Placeholder = "asset ID", Callback = function(t)
				if t and t ~= "" then run(row[1] .. " applied", function() return applyField(win, row[2], t, false) end) end
			end })
		end

		-- ============ ACCESSORIES ============
		local acc = tab:AddSubTab({ Title = "Accessories", Icon = "crown" })
		local a1 = acc:AddSection({ Title = "Accessories (asset ID, 0 = clear slot)", Icon = "crown" })
		local addOnTop = false
		a1:AddToggle({ Title = "Add on top (keep same-slot items)", Default = false, Callback = function(v) addOnTop = v == true end })
		for _, row in ipairs({
			{ "Hair", "HairAccessory" }, { "Hat / Head item", "HatAccessory" }, { "Face accessory", "FaceAccessory" },
			{ "Neck", "NeckAccessory" }, { "Shoulders", "ShouldersAccessory" }, { "Front", "FrontAccessory" },
			{ "Back", "BackAccessory" }, { "Waist", "WaistAccessory" }, { "Left Shoe", "LeftShoeAccessory" }, { "Right Shoe", "RightShoeAccessory" },
		}) do
			a1:AddInput({ Title = row[1], Placeholder = "asset ID", Callback = function(t)
				if t and t ~= "" then
					local keepOld = addOnTop
					run(row[1] .. " applied", function() return applyField(win, row[2], t, keepOld) end)
				end
			end })
		end

		-- ============ SHAPE ============
		local shape = tab:AddSubTab({ Title = "Shape", Icon = "ruler" })
		local sh1 = shape:AddSection({ Title = "Body Scale (R15)", Icon = "ruler" })
		for _, row in ipairs({
			{ "Height", "BodyHeightScale", 0.5, 2, 1 }, { "Width", "BodyWidthScale", 0.5, 2, 1 }, { "Depth", "BodyDepthScale", 0.5, 2, 1 },
			{ "Head Size", "HeadScale", 0.5, 3, 1 }, { "Body Type", "BodyTypeScale", 0, 1, 0 }, { "Proportions", "BodyProportionScale", 0, 1, 0 },
		}) do
			sh1:AddSlider({ Title = row[1], Min = row[3], Max = row[4], Step = 0.05, Default = row[5], Callback = function(v)
				local _, hum = charAndHum()
				local nv = hum and hum:FindFirstChild(row[2])
				if nv then
					nv.Value = v
					win._scaleVals[row[2]] = v
				end
			end })
		end
		local sh2 = shape:AddSection({ Title = "Skin Color", Icon = "palette" })
		local skinNames, skinMap, skinSw = {}, {}, {}
		for _, sk in ipairs(SKINS) do
			table.insert(skinNames, sk[1])
			skinMap[sk[1]] = H(sk[2])
			skinSw[sk[1]] = H(sk[2])
		end
		sh2:AddDropdown({ Title = "Preset", Options = skinNames, Colors = skinSw, Callback = function(name)
			local col = skinMap[name]
			if col then
				win._skinColor = col
				setSkin(col)
			end
		end })
		sh2:AddInput({ Title = "Custom HEX", Placeholder = "#FF00AA", Callback = function(t)
			local ok, col = pcall(H, (tostring(t):gsub("^#", "")))
			if ok and typeof(col) == "Color3" then
				win._skinColor = col
				setSkin(col)
			else
				win:Notify({ Title = "INVALID HEX", Content = "Use 6 hex digits, e.g. #FF00AA", Type = "warning", Duration = 2.5 })
			end
		end })

		-- ============ EFFECTS ============
		local fx = tab:AddSubTab({ Title = "Effects", Icon = "sparkles" })
		local f1 = fx:AddSection({ Title = "OP Effects & Auras (" .. #FX_ORDER .. ")", Icon = "sparkles" })
		f1:AddDropdown({ Title = "Effect", Options = FX_ORDER, Callback = function(name)
			if FX[name] then
				win:SetFx(name)
				win:Notify({ Title = "EFFECT", Content = name, Type = "success", Duration = 1.5 })
			end
		end })
		f1:AddToggle({ Title = "Stack effects", Default = false, Callback = function(v) win._fxStack = v == true end })
		f1:AddToggle({ Title = "Keep effects after respawn", Default = true, Callback = function(v) win._fxRespawn = v == true end })
		f1:AddSlider({ Title = "Effect Size", Min = 0.5, Max = 3, Step = 0.1, Default = 1, Suffix = "x", Callback = function(v)
			win._fxScale = v
			win._fxToken = (win._fxToken or 0) + 1
			local tk = win._fxToken
			task.delay(0.35, function() if tk == win._fxToken then win:RefreshFx() end end)
		end })
		f1:AddButton({ Title = "Clear all effects", Icon = "trash-2", Style = "danger", Callback = function() win:ClearFx() end })
		return tab
	end
end

------------------------------------------------------------------------
-- ✦ COMPLETE USAGE EXAMPLE  (Matte Black & Military Olive)
------------------------------------------------------------------------
local RUN_EXAMPLE = true

if RUN_EXAMPLE then
	local win = Library:CreateWindow({
		Title = "OP OG HUB",
		Subtitle = "OP // OG",
		Icon = "zap",
		Theme = "OP",
		Keybind = Enum.KeyCode.RightShift,
		Size = Vector2.new(586, 339),
	})

	----------------------------------------------------------------
	-- TAB 1: OPERATIONS  (tab with IconsV2 icon + sub-tabs flush at the top edge)
	----------------------------------------------------------------
	local ops = win:AddTab({ Title = "Operations", Icon = "crosshair", Badge = "3" })

	local combat = ops:AddSubTab({ Title = "Combat", Icon = "sword" })
	local sec = combat:AddSection({ Title = "Loadout", Icon = "package" })
	sec:AddButton({ Title = "Deploy Loadout", Icon = "rocket", Style = "primary", Key = "F", Callback = function()
		win:Notify({ Title = "DEPLOYED", Content = "Loadout deployed successfully.", Type = "success" })
	end })
	sec:AddButton({ Icon = "eye", Callback = function() win:Notify({ Title = "RECON", Content = "Icon-only button pressed.", Type = "info" }) end })
	sec:AddButton({ Title = "Text Only Button", Callback = function() win:Notify({ Title = "OK", Content = "Text-only button.", Type = "info", Duration = 2.5 }) end })
	sec:AddButton({ Title = "Abort Mission", Icon = "octagon-x", IconPosition = "Right", Style = "danger", Callback = function()
		win:Confirm("Abort mission?", "This will terminate the current operation.", function()
			win:Notify({ Title = "ABORTED", Content = "Mission terminated.", Type = "error" })
		end)
	end })
	local tune = combat:AddSection({ Title = "Calibration", Icon = "sliders-horizontal" })
	tune:AddSlider({ Title = "Field of View", Min = 30, Max = 120, Default = 70, Suffix = "°", Flag = "fov", Callback = function(v) end })
	tune:AddSlider({ Title = "Sensitivity", Min = 0, Max = 5, Step = 0.05, Default = 1.25, Flag = "sens" })
	tune:AddDropdown({ Title = "Fire Mode", Options = { "Semi-Auto", "Burst", "Full-Auto", "Bolt Action" }, Default = "Semi-Auto", Flag = "firemode", Callback = function(v) end })
	tune:AddToggle({ Title = "Stabilizer", Default = true, Flag = "stab", Key = "G" })

	local move = ops:AddSubTab({ Title = "Movement", Icon = "footprints" })
	move:AddToggle({ Title = "Sprint Assist", Flag = "sprint", Callback = function(v) end })
	move:AddSlider({ Title = "Walk Speed", Min = 16, Max = 100, Default = 16, Flag = "speed" })
	move:AddKeybind({ Title = "Sprint Key", Default = Enum.KeyCode.LeftShift, Flag = "sprintkey" })
	move:AddInput({ Title = "Callsign", Placeholder = "ALPHA-1", Flag = "callsign" })

	local vis = ops:AddSubTab({ Title = "Visuals", Icon = "palette" })
	vis:AddColorPresets({ Title = "HUD Color", Default = "#30FF6A", Flag = "hudcolor", Callback = function(c, hex)
		win:Notify({ Title = "HUD", Content = "Color set to " .. hex, Type = "info", Duration = 2 })
	end })
	vis:AddLabel("Sub-tabs sit flush on the top edge of the tab frame with no outer wrapper box.")

	----------------------------------------------------------------
	-- TAB 2: PLAYERS  (grid cards: circular avatar + name + action button)
	----------------------------------------------------------------
	local plr = win:AddTab({ Title = "Players", Icon = "users" })
	plr:AddPlayersGrid({
		Title = "Active Operators",
		AutoSync = true,
		Badge = function(p) return p == LocalPlayer and "YOU" or nil end,
		Action = function(p)
			if p == LocalPlayer then
				return { Icon = "shield", IconColor = Color3.fromHex("#30ff6a"), Text = "Self", Callback = function(pl)
					win:Notify({ Title = "SELF", Content = "That's you, " .. pl.DisplayName, Type = "info" })
				end }
			end
			return { Icon = "crosshair", IconColor = Color3.fromHex("#30ff6a"), Text = "Target", Callback = function(pl, card)
				card:SetBadge("TARGET")
				win:Notify({ Title = "TARGET LOCKED", Content = pl.DisplayName .. " (@" .. pl.Name .. ")", Type = "warning", Icon = "crosshair" })
			end }
		end,
	})

	----------------------------------------------------------------
	-- TAB 3 + 4: ROBLOX ANIMATIONS (walks) & EMOTES (dances) with thumbnails
	-- Kind = "Animation" -> walks/bundles (picker: walk / run / jump / all + START)
	-- Kind = "Emote"     -> dances (tap to play, tap again to stop)
	----------------------------------------------------------------
	win:AddAnimationTab({ Title = "Walks", Kind = "Animation", Icon = "footprints" })
	win:AddAnimationTab({ Title = "Dances", Kind = "Emote", Icon = "music" })
	win:AddAvatarHub({ Title = "Avatar Hub", Icon = "user" })

	----------------------------------------------------------------
	-- TAB 5: SYSTEM  (theme, presets, search, collapsible sections, toasts, modal, skeleton)
	----------------------------------------------------------------
	local sys = win:AddTab({ Title = "System", Icon = "settings" })
	local look = sys:AddSection({ Title = "Interface", Icon = "monitor" })
	look:AddDropdown({ Title = "Theme", Options = { "Tactical", "Desert", "Stealth" }, Default = "Tactical", Callback = function(v) win:SetTheme(v) end })

	local cfg = sys:AddSection({ Title = "Config Presets", Icon = "save" })
	cfg:AddButton({ Title = "Save Preset 'default'", Icon = "save", Callback = function()
		win:SavePreset("default")
		win:Notify({ Title = "SAVED", Content = "Preset 'default' saved.", Type = "success" })
	end })
	cfg:AddButton({ Title = "Load Preset 'default'", Icon = "folder-open", Callback = function()
		local ok = win:LoadPreset("default")
		win:Notify({ Title = ok and "LOADED" or "NOT FOUND", Content = ok and "Preset applied." or "Save a preset first.", Type = ok and "success" or "warning" })
	end })

	local fx = sys:AddSection({ Title = "Notifications & Dialogs", Icon = "bell" })
	fx:AddButton({ Title = "Info Toast", Icon = "info", Callback = function() win:Notify({ Title = "INFO", Content = "Systems nominal.", Type = "info" }) end })
	fx:AddButton({ Title = "Warning Toast", Icon = "triangle-alert", Callback = function() win:Notify({ Title = "WARNING", Content = "Hostile contact detected nearby.", Type = "warning", Duration = 5 }) end })
	fx:AddButton({ Title = "Error Toast", Icon = "octagon-x", Callback = function() win:Notify({ Title = "ERROR", Content = "Link to command lost.", Type = "error" }) end })
	fx:AddButton({ Title = "Open Dialog", Icon = "message-square", Callback = function()
		win:Dialog({ Title = "Transmission", Content = "Incoming encrypted message. Accept?", Type = "info", Buttons = {
			{ Text = "Decline" },
			{ Text = "Accept", Style = "primary", Callback = function() win:Notify({ Title = "ACCEPTED", Type = "success", Duration = 2 }) end },
		} })
	end })

	local flt = sys:AddSection({ Title = "Search & Filter", Icon = "search", Collapsed = true })
	flt:AddSearch({ Placeholder = "filter toggles below…" })
	for _, n in ipairs({ "Night Vision", "Thermal Overlay", "Radar Ping", "Auto Reload", "Silent Steps", "Compass HUD" }) do
		flt:AddToggle({ Title = n })
	end

	local ld = sys:AddSection({ Title = "Skeleton Loading", Icon = "loader" })
	local skel
	ld:AddButton({ Title = "Show / Hide Skeleton", Icon = "loader", Callback = function()
		if skel then skel.Stop() skel = nil else skel = ld:AddSkeleton({ Lines = 3 }) end
	end })

	win:Notify({ Title = "TACTICAL UI", Content = "Online. Press RightShift to toggle the window.", Type = "success", Duration = 5 })
end

return Library
