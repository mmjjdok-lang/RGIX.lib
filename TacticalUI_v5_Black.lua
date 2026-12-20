--!nocheck
--[[
	╔══════════════════════════════════════════════════════════════════╗
	║  TACTICAL UI v5 BLACK — 32 Systems Edition (Luau)                ║
	║  Spinning Gradient Borders | Avatar Hub | 66 Aura FX | IconsV2   ║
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
	11. Avatar / Skin TAB        : Window:AddAvatarHub{} -> a real sidebar tab (preview box + multi-select effects)
	                               hub.Page:AddButton{...} adds your own normal buttons under the effects list
	11b. Multi-select dropdown   : Controls:AddMultiDropdown{ Options, OnToggle(name,on), Callback(list) }
	11c. Draggable color frame   : Controls:AddColorPresets{...} -> chip opens a floating, movable picker
	12. OG Borders & Typography  : Window:GlowStroke(stroke) / Library.Fonts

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

	الجديد في v5 (واجهة سوداء + 20 نظام إضافي، تظهر في تبويب Systems):
	13 Black Theme Gallery   14 Command Palette (Ctrl+K)   15 Notification History
	16 Console Log Viewer    17 Session Stats               18 HUD Overlay
	19 Auto-Save / Load      20 Profile Slots               21 Sound Manager
	22 Motion & Contrast     23 Panic Key (End)             24 Camera Toolkit
	25 Lighting / Time       26 Post-FX Studio              27 Crosshair Overlay
	28 Cinematic Mode        29 Tooltips                    30 Timers
	31 Notes                 32 Server Info & Player Watch
	تعطيلها: Library:CreateWindow{ Systems = false }

الاستخدام: هذا الملف مكتبة فقط (يرجع Library)، وكود الأنظمة يكون في سكربت منفصل.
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
local GuiService = game:GetService("GuiService")
local LocalPlayer = Players.LocalPlayer

local Library = { Version = "5.0.0-BLACK", Windows = {}, Cache = {} }

-- Typography roles (change once, whole UI follows)
Library.Fonts = {
	Display = Enum.Font.Creepster,       -- window title / logo
	Title = Enum.Font.GothamBold,        -- headings, buttons, tabs
	Body = Enum.Font.GothamMedium,       -- normal text
	Mono = Enum.Font.Code,               -- values, hints
	Typewriter = Enum.Font.SpecialElite, -- badges, small captions
}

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


-- Pure-black themes (default). Backgrounds are true #000000, accents stay colored.
local function makeBlackTheme(accentHex)
	local c = H(accentHex)
	return {
		Background = H("#000000"), Surface = H("#050505"), Card = H("#0C0C0C"), CardHover = H("#171717"),
		Border = H("#222222"), AccentDark = darken(c, 0.5), Accent = c, AccentBright = lighten(c, 0.18),
		Text = H("#F2F2F2"), TextDim = H("#9A9A9A"), Status = lighten(c, 0.08), StatusAlt = c,
		Danger = H("#E04B5A"), Warning = H("#E0B341"), Info = H("#4FA3D9"),
	}
end
Library.Themes.Black = makeBlackTheme("#30FF6A")
Library.Themes.BlackRed = makeBlackTheme("#FF3B4E")
Library.Themes.BlackBlue = makeBlackTheme("#3B9BFF")
Library.Themes.BlackPurple = makeBlackTheme("#A55BFF")
Library.Themes.BlackGold = makeBlackTheme("#FFC93B")
Library.Themes.BlackWhite = makeBlackTheme("#D9D9D9")

-- 30 accent colors (name, hex)
local ACCENTS = {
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
	local t = TweenService:Create(obj, TweenInfo.new((dur or 0.2) * (self._motion or 1), style or EASE_OUT, dir or DIR_OUT), props)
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

--- OG border: UIStroke + slowly spinning UIGradient (colors follow the theme)
function Window:_paintGlow(g)
	local T = self.Theme
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, T.AccentDark),
		ColorSequenceKeypoint.new(0.25, T.AccentBright),
		ColorSequenceKeypoint.new(0.5, T.Status),
		ColorSequenceKeypoint.new(0.75, T.AccentBright),
		ColorSequenceKeypoint.new(1, T.AccentDark),
	})
end

function Window:GlowStroke(st, speed)
	st.Color = Color3.new(1, 1, 1)
	local g = new("UIGradient", { Rotation = math.random(0, 359), Parent = st })
	self:_paintGlow(g)
	table.insert(self._glows, { g = g, speed = speed or 50 })
	return g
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
	if self._glows then
		for _, e in ipairs(self._glows) do
			if e.g.Parent then self:_paintGlow(e.g) end
		end
	end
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
		Background = Color3.new(0, 0, 0), Surface = hsv(sat * 0.5, 0.025), Card = hsv(sat * 0.6, 0.05), CardHover = hsv(sat * 0.7, 0.09),
		Border = hsv(sat * 0.8, 0.14),
		AccentDark = darken(c, 0.35), Accent = c, AccentBright = lighten(c, 0.18),
		Status = hsv(math.clamp(s * 0.9, 0.15, 0.85), 1), StatusAlt = hsv(math.clamp(s * 0.8, 0.12, 0.75), 0.95),
		Text = hsv(sat * 0.1, 0.95), TextDim = hsv(math.clamp(s * 0.2, 0, 0.3), 0.64),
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

--- input.Position (inset-relative) -> screen coordinates that match AbsolutePosition
local function screenPos(p)
	local ok, inset = pcall(function() return GuiService:GetGuiInset() end)
	if ok and inset then return Vector2.new(p.X + inset.X, p.Y + inset.Y) end
	return Vector2.new(p.X, p.Y)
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
local HEAD_H, SIDE_W, TAB_H, TAB_GAP, SUB_H = 46, 176, 36, 4, 36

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
	self.Theme = table.clone(Library.Themes.Black)
	self.Tabs, self.Flags, self.Presets = {}, {}, {}
	self._tweens, self._themed, self._reactive, self._dragStops = {}, {}, {}, {}
	self._shortcuts, self._scConns, self._scOpen = {}, {}, false
	self._glows = {}
	self._user = opts.Scale or 1
	self._dpi = 1
	self._notifOrder = 0
	self._emoteKeep, self._emoteSpeed, self._respawnReapply = true, 1, true
	self._animState = {}
	self._visible = false
	self._minimized = false
	local baseSize = opts.Size or Vector2.new(780, 520)
	local minSize = opts.MinSize or Vector2.new(560, 380)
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
	self:Paint(shadow, { ImageColor3 = "Accent" })
	local main = new("CanvasGroup", { Name = "Main", Size = FULL, BorderSizePixel = 0, GroupTransparency = 1, Parent = root })
	corner(main, 12)
	self:Paint(main, { BackgroundColor3 = "Background" })
	self._main = main

	local borderFrame = new("Frame", { Name = "Border", BackgroundTransparency = 1, Size = FULL, ZIndex = 60, Active = false, Parent = root })
	corner(borderFrame, 12)
	local borderStroke = stroke(borderFrame, Color3.new(1, 1, 1), 2.5, 1)
	self:GlowStroke(borderStroke, 55)

	-- popup layer (dropdown frames float here, above the window content)
	self._popups = new("Frame", { Name = "Popups", BackgroundTransparency = 1, Size = FULL, ZIndex = 70, Active = false, Parent = root })

	-- visual state values (pop / visibility / lift)
	local pop = new("NumberValue", { Value = 0.88 })
	local vis = new("NumberValue", { Value = 0 })
	local lift = new("NumberValue", { Value = 1 })
	self._pop, self._vis, self._lift = pop, vis, lift
	local function applyScale()
		local base = self._dpi * self._user
		local vp = gui.AbsoluteSize
		if vp.X > 0 and not self._minimized then -- never bigger than the screen
			base = math.min(base, vp.X / root.Size.X.Offset, vp.Y / root.Size.Y.Offset)
		end
		uiscale.Scale = base * pop.Value * lift.Value
	end
	local function applyVis()
		local v = vis.Value
		main.GroupTransparency = 1 - v
		shadow.ImageTransparency = 1 - 0.5 * v
		borderStroke.Transparency = 1 - v
	end
	self.Maid:Add(pop.Changed:Connect(applyScale))
	self.Maid:Add(lift.Changed:Connect(applyScale))
	self.Maid:Add(vis.Changed:Connect(applyVis))
	self.Maid:Add(pop)
	self.Maid:Add(vis)
	-- spin every glow gradient while the window is visible
	self.Maid:Add(RunService.Heartbeat:Connect(function(dt)
		if not self._visible then return end
		for i = #self._glows, 1, -1 do
			local e = self._glows[i]
			if not e.g.Parent then
				table.remove(self._glows, i)
			else
				e.g.Rotation = (e.g.Rotation + dt * e.speed) % 360
			end
		end
	end))
	self.Maid:Add(lift)

	-- DPI scaling (responsive)
	local function computeDpi()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		self._dpi = math.clamp(math.min(vp.X / (baseSize.X + 40), vp.Y / (baseSize.Y + 40)), 0.3, 1)
		applyScale()
		self:_clampRoot()
		if self._toastScale then self._toastScale.Scale = self._dpi end
		if self._dockScale then self._dockScale.Scale = self._dpi end
	end
	self._computeDpi = computeDpi
	computeDpi()
	self.Maid:Add(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(computeDpi))
	if workspace.CurrentCamera then
		self.Maid:Add(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(computeDpi))
	end

	-- Header --------------------------------------------------------
	local header = new("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, HEAD_H), BorderSizePixel = 0, Parent = main })
	self:Paint(header, { BackgroundColor3 = "Surface" })
	new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150)), Rotation = 90, Parent = header })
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
	local titleL = self:Text(titleRow, string.upper(self.Title), 18, "Text", Library.Fonts.Display, { Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, TextTruncate = Enum.TextTruncate.None })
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
	self:Text(badge, string.upper(self.Subtitle), 10, "TextDim", Library.Fonts.Typewriter, { Size = UDim2.fromOffset(0, 12), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, TextTruncate = Enum.TextTruncate.None })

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
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(235, 235, 235), Color3.fromRGB(140, 140, 140)), Rotation = 90, Parent = side })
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
	self:Text(footer, "OPERATOR", 10, "TextDim", Library.Fonts.Typewriter, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 12) })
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
			self:_clampRoot()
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
			local vp = gui.AbsoluteSize
			ns = Vector2.new(math.min(ns.X, vp.X / s), math.min(ns.Y, vp.Y / s))
			local real = ns - base
			root.Size = UDim2.fromOffset(ns.X, ns.Y)
			root.Position = startPos + UDim2.fromOffset(real.X * s / 2, real.Y * s / 2)
			self:_clampRoot()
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
		local st = stroke(b, Color3.new(1, 1, 1), 1.5)
		self:GlowStroke(st, 70)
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
	local pst = stroke(panel, Color3.new(1, 1, 1), 2)
	self:GlowStroke(pst, 50)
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
	if opts.StatsBar ~= false then self:_buildStatsBar() end
	if opts.Systems ~= false and self._buildSystems then self:_buildSystems(opts) end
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
		task.delay(0.4, function() if not self._destroyed then self._grip.Visible = true self._computeDpi() end end)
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
	new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(165, 165, 165)), Rotation = 90, Parent = btn })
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
	local f, fst = newElement(self, ELEM_H, title, "TextButton")
	local titleLbl = win:Text(f, title, 13, "Text", Enum.Font.GothamMedium, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -70, 1, 0) })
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
		(self.Outer or f):Destroy()
	end

	--- gear button beside the switch; returns a panel that accepts any AddXxx
	local reg, container = self._reg, self._container
	function api:AddSettings()
		if self.Panel then return self.Panel end
		local outer = new("Frame", { Name = "ToggleSettings", Size = UDim2.new(1, 0, 0, ELEM_H), BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = f.LayoutOrder, Parent = container })
		corner(outer, 6)
		win:Paint(outer, { BackgroundColor3 = "Card" })
		win:Paint(stroke(outer, win.Theme.Border, 1), { Color = "Border" })
		f.Parent = outer
		f.BackgroundTransparency = 1
		fst.Enabled = false
		for _, e in ipairs(reg or {}) do if e.frame == f then e.frame = outer end end
		titleLbl.Size = UDim2.new(1, -104, 1, 0)

		local gear = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -60, 0.5, 0), Size = UDim2.fromOffset(28, 28), Parent = f })
		local icon = win:Icon(gear, "settings", 16, "TextDim", "⚙")
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)

		local body = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, ELEM_H), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, Parent = outer })
		local lay = list(body, 8)
		padding(body, 8, 2, 8, 8)

		local open, version = false, 0
		local function target()
			local scale = math.max(win._uiscale.Scale, 0.01)
			return ELEM_H + (open and (lay.AbsoluteContentSize.Y / scale + 10) or 0)
		end
		local function set(v)
			open, version = v, version + 1
			local mine = version
			if open then body.Visible = true end
			win:Tween(outer, 0.3, { Size = UDim2.new(1, 0, 0, math.ceil(target())) })
			win:Tween(icon, 0.3, { Rotation = open and 90 or 0 })
			if not open then
				task.delay(0.3, function() if mine == version then body.Visible = false end end)
			end
		end
		local function resync()
			if open then outer.Size = UDim2.new(1, 0, 0, math.ceil(target())) end
		end
		lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resync)
		win._uiscale:GetPropertyChangedSignal("Scale"):Connect(resync)
		gear.MouseButton1Click:Connect(function() set(not open) end)

		self.Outer = outer
		self.Panel = setmetatable({ _win = win, _container = body, _reg = reg, Frame = outer }, Section)
		function self:SetSettingsOpen(v) set(v == true) end
		return self.Panel
	end
	if o.Settings then api:AddSettings() end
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
	local pst = stroke(popFrame, Color3.new(1, 1, 1), 1.5)
	win:GlowStroke(pst, 60)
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
			win:_clampPopup(popFrame, w, h)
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

--- AddColorPresets{ Title, Default = "#hex"|Color3, Colors = {...}, Callback(color, hex), Flag }
--- Row with a color chip. Clicking it opens a FLOATING, DRAGGABLE color frame:
--- saturation/brightness square + hue bar + hex box + preset swatches.
function Controls:AddColorPresets(o)
	o = o or {}
	local win = self._win
	local title = o.Title or o.Name or "Color"
	local PW, HEADH, SVS = 212, 32, 180

	local f = newElement(self, 44, title, "TextButton")
	win:Text(f, title, 13, "Text", Enum.Font.GothamMedium, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.5, -12, 1, 0) })
	local hexLbl = win:Text(f, "", 12, "Status", Enum.Font.Code, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -54, 0.5, 0), Size = UDim2.fromOffset(84, 16),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local chip = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(30, 24), BorderSizePixel = 0, Parent = f })
	corner(chip, 6)
	local chipSt = stroke(chip, win.Theme.Text, 1.5, 0.35)
	win:Paint(chipSt, { Color = "Text" })

	local colors = {}
	for i, c in ipairs(o.Colors or DEFAULT_COLORS) do
		colors[i] = typeof(c) == "Color3" and c or H(c)
	end

	local api = { Frame = f, Changed = Signal.new() }
	local h, s, v, current = 0, 0, 1, nil
	local picker, open = nil, false
	local lastEmit = 0

	local function emit(force)
		if not current then return end
		local now = os.clock()
		if not force and now - lastEmit < 0.08 then return end
		lastEmit = now
		task.spawn(safe, o.Callback, current, "#" .. current:ToHex():upper())
		api.Changed:Fire(current)
	end

	local function visual()
		if not current then return end
		local hx = "#" .. current:ToHex():upper()
		hexLbl.Text = hx
		chip.BackgroundColor3 = current
		if picker then
			picker.sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
			picker.cur.Position = UDim2.new(s, 0, 1 - v, 0)
			picker.hueThumb.Position = UDim2.new(h, 0, 0.5, 0)
			picker.prev.BackgroundColor3 = current
			if not picker.hex:IsFocused() then picker.hex.Text = hx end
			for _, sw in ipairs(picker.swatches) do
				sw.stroke.Thickness = (sw.color:ToHex() == current:ToHex()) and 2 or 0
			end
		end
	end

	local function fromHSV()
		current = Color3.fromHSV(h, s, v)
	end

	function api:Set(c, silent)
		if type(c) == "string" then
			local ok, res = pcall(H, (c:gsub("^#", "")))
			if not ok then return end
			c = res
		end
		if typeof(c) ~= "Color3" then return end
		local hh, ss, vv = c:ToHSV()
		if ss > 0.001 and vv > 0.001 then h = hh end
		s, v = ss, vv
		current = c
		visual()
		if not silent then emit(true) end
	end
	function api:Get() return current and ("#" .. current:ToHex():upper()) or nil end

	local function svUpdate(p)
		local ap, as = picker.sv.AbsolutePosition, picker.sv.AbsoluteSize
		s = math.clamp((p.X - ap.X) / math.max(as.X, 1), 0, 1)
		v = 1 - math.clamp((p.Y - ap.Y) / math.max(as.Y, 1), 0, 1)
		fromHSV()
		visual()
		emit(false)
	end
	local function hueUpdate(px)
		local ap, as = picker.bar.AbsolutePosition, picker.bar.AbsoluteSize
		h = math.clamp((px - ap.X) / math.max(as.X, 1), 0, 1)
		fromHSV()
		visual()
		emit(false)
	end

	local setOpen

	local function build()
		local w = new("Frame", {
			Name = "ColorPicker", BorderSizePixel = 0, Size = UDim2.fromOffset(PW, 0), AutomaticSize = Enum.AutomaticSize.Y,
			Visible = false, ZIndex = 10, Active = true, Parent = win._popups,
		})
		corner(w, 10)
		win:Paint(w, { BackgroundColor3 = "Surface" })
		win:GlowStroke(stroke(w, Color3.new(1, 1, 1), 1.5), 60)
		local scale = new("UIScale", { Parent = w })
		list(w, 0)

		-- header = drag handle --------------------------------------
		local head = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HEADH), LayoutOrder = 1, Parent = w })
		local grip = win:Icon(head, "grip", 14, "TextDim", "::")
		grip.AnchorPoint = Vector2.new(0, 0.5)
		grip.Position = UDim2.new(0, 10, 0.5, 0)
		win:Text(head, string.upper(title), 11, "TextDim", Enum.Font.GothamBold, { Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -64, 1, 0) })
		local hl = new("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, Parent = head })
		win:Paint(hl, { BackgroundColor3 = "Border" })
		local xb = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(22, 22), ZIndex = 2, Parent = head })
		corner(xb, 6)
		win:Paint(xb, { BackgroundColor3 = "Danger" })
		local xi = win:Icon(xb, "x", 13, "TextDim", "×")
		xi.AnchorPoint = Vector2.new(0.5, 0.5)
		xi.Position = UDim2.fromScale(0.5, 0.5)
		xb.MouseEnter:Connect(function() win:Tween(xb, 0.15, { BackgroundTransparency = 0.2 }) end)
		xb.MouseLeave:Connect(function() win:Tween(xb, 0.15, { BackgroundTransparency = 1 }) end)
		xb.BackgroundTransparency = 1
		xb.MouseButton1Click:Connect(function() setOpen(false) end)

		head.InputBegan:Connect(function(input)
			if not isPointer(input) then return end
			win._zTop = (win._zTop or 10) + 1
			w.ZIndex = win._zTop
			local startM = Vector2.new(input.Position.X, input.Position.Y)
			local startP = Vector2.new(w.Position.X.Offset, w.Position.Y.Offset)
			local rw, rh = win._root.Size.X.Offset, win._root.Size.Y.Offset
			trackDrag(win, function(p)
				local sc = math.max(win._uiscale.Scale, 0.01)
				local d = (p - startM) / sc
				w.Position = UDim2.fromOffset(
					math.clamp(startP.X + d.X, 0, math.max(0, rw - PW)),
					math.clamp(startP.Y + d.Y, 0, math.max(0, rh - w.AbsoluteSize.Y / sc))
				)
			end, nil, input)
		end)
		w.InputBegan:Connect(function(input)
			if isPointer(input) then
				win._zTop = (win._zTop or 10) + 1
				w.ZIndex = win._zTop
			end
		end)

		-- body --------------------------------------------------------
		local body = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = w })
		padding(body, 16, 12, 16, 14)
		list(body, 10)

		-- saturation / brightness square
		local sv = new("Frame", { Size = UDim2.new(1, 0, 0, SVS), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 0, 0), LayoutOrder = 1, Parent = body })
		corner(sv, 6)
		local wh = new("Frame", { Size = FULL, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = sv })
		corner(wh, 6)
		new("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = wh })
		local bl = new("Frame", { Size = FULL, BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = sv })
		corner(bl, 6)
		new("UIGradient", { Transparency = NumberSequence.new(1, 0), Rotation = 90, Parent = bl })
		local svst = stroke(sv, win.Theme.Border, 1)
		win:Paint(svst, { Color = "Border" })
		local cur = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, ZIndex = 3, Parent = sv })
		corner(cur, UDim.new(1, 0))
		stroke(cur, Color3.new(1, 1, 1), 2)
		local curOut = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, ZIndex = 3, Parent = cur })
		corner(curOut, UDim.new(1, 0))
		stroke(curOut, Color3.new(0, 0, 0), 1, 0.45)
		local svHit = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = FULL, ZIndex = 4, Parent = sv })

		-- hue bar
		local keys = {}
		for i = 0, 6 do
			keys[#keys + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i % 6) / 6, 1, 1))
		end
		local bar = new("Frame", { Size = UDim2.new(1, 0, 0, 14), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = 2, Parent = body })
		corner(bar, 7)
		new("UIGradient", { Color = ColorSequence.new(keys), Parent = bar })
		local hueThumb = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(8, 20), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3, Parent = bar })
		corner(hueThumb, 3)
		stroke(hueThumb, Color3.new(0, 0, 0), 1, 0.4)
		local barHit = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 8), Position = UDim2.fromOffset(0, -4), ZIndex = 4, Parent = bar })

		-- preview + hex
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 3, Parent = body })
		local prev = new("Frame", { Size = UDim2.fromOffset(28, 28), BorderSizePixel = 0, Parent = row })
		corner(prev, 6)
		local pst = stroke(prev, win.Theme.Border, 1)
		win:Paint(pst, { Color = "Border" })
		local _, hex = makeField(win, row, {
			Position = UDim2.fromOffset(36, 1), Size = UDim2.new(1, -36, 0, 26), Placeholder = "#HEX", IconSize = 12, TextToken = "Status",
		})

		-- presets
		local swRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4, Parent = body })
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = swRow })
		local swatches = {}
		for i, c in ipairs(colors) do
			local b = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = c, BorderSizePixel = 0, Size = UDim2.fromOffset(24, 24), LayoutOrder = i, Parent = swRow })
			corner(b, 6)
			local sc = new("UIScale", { Parent = b })
			local sst = stroke(b, win.Theme.Text, 0)
			win:Paint(sst, { Color = "Text" })
			table.insert(swatches, { color = c, stroke = sst })
			b.MouseEnter:Connect(function() win:Tween(sc, 0.15, { Scale = 1.15 }, EASE_BACK) end)
			b.MouseLeave:Connect(function() win:Tween(sc, 0.15, { Scale = 1 }, EASE_BACK) end)
			b.MouseButton1Click:Connect(function() api:Set(c) end)
		end

		svHit.InputBegan:Connect(function(input)
			if not isPointer(input) then return end
			svUpdate(screenPos(input.Position))
			trackDrag(win, function(p) svUpdate(screenPos(p)) end, function() emit(true) end, input)
		end)
		barHit.InputBegan:Connect(function(input)
			if not isPointer(input) then return end
			hueUpdate(input.Position.X)
			trackDrag(win, function(p) hueUpdate(p.X) end, function() emit(true) end, input)
		end)
		hex.FocusLost:Connect(function()
			api:Set(hex.Text)
			visual()
		end)

		-- start position: right side of the window, staggered per picker
		win._pickerN = (win._pickerN or 0) + 1
		local st = ((win._pickerN - 1) % 4) * 22
		local rw = win._root.Size.X.Offset
		w.Position = UDim2.fromOffset(math.max(10, rw - PW - 24 - st), 64 + st)

		picker = { w = w, scale = scale, sv = sv, cur = cur, hueThumb = hueThumb, bar = bar, prev = prev, hex = hex, swatches = swatches }
	end

	setOpen = function(v)
		if v == open then return end
		open = v
		if open then
			if not picker then build() end
			if not current then api:Set(colors[1] or Color3.fromRGB(48, 255, 106), true) end
			picker.w.Visible = true
			win._zTop = (win._zTop or 10) + 1
			picker.w.ZIndex = win._zTop
			picker.scale.Scale = 0.88
			win:Tween(picker.scale, 0.3, { Scale = 1 }, EASE_BACK)
			visual()
		elseif picker then
			win:Tween(picker.scale, 0.15, { Scale = 0.92 }, EASE_QUAD, DIR_IN)
			task.delay(0.16, function()
				if not open and picker and picker.w.Parent then picker.w.Visible = false end
			end)
		end
	end
	function api:Open() setOpen(true) end
	function api:Close() setOpen(false) end

	f.MouseButton1Click:Connect(function() setOpen(not open) end)
	f.Destroying:Connect(function()
		if picker and picker.w then picker.w:Destroy() end
	end)

	if o.Default then api:Set(o.Default, true) end
	registerFlag(win, o, function() return api:Get() end, function(vv) api:Set(vv) end)
	return api
end

--- AddMultiDropdown{ Title, Options, Default = {names}, Placeholder, Search = true,
---                   OnToggle(name, on), Callback(list, name, on), Flag }
--- Popup list with checkboxes: pick as many as you like, the popup stays open.
function Controls:AddMultiDropdown(o)
	o = o or {}
	local win = self._win
	local title = o.Title or o.Name or "Select"
	local options = o.Options or o.Values or {}
	local HEAD, ROW = 38, 30
	local MAXROWS = o.MaxRows or 7
	local useSearch = o.Search ~= false
	local TOP = useSearch and 40 or 6

	local f = newElement(self, HEAD, title, "TextButton")
	win:Text(f, title, 13, "Text", Enum.Font.GothamMedium, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.5, -12, 1, 0) })
	local valueLbl = win:Text(f, "", 12, "Status", Enum.Font.Code, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -36, 0.5, 0), Size = UDim2.new(0.45, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Right,
	})
	local chev = win:Icon(f, "chevron-up", 16, "TextDim", "^")
	chev.AnchorPoint = Vector2.new(0.5, 0.5)
	chev.Position = UDim2.new(1, -20, 0.5, 0)

	local layer = win._popups
	local catcher = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = FULL, Visible = false, ZIndex = 1, Parent = layer })
	local popFrame = new("CanvasGroup", { Name = "MultiDropdownPopup", BorderSizePixel = 0, Visible = false, ZIndex = 2, GroupTransparency = 1, Size = UDim2.fromOffset(200, 100), Parent = layer })
	corner(popFrame, 8)
	win:Paint(popFrame, { BackgroundColor3 = "Surface" })
	win:GlowStroke(stroke(popFrame, Color3.new(1, 1, 1), 1.5), 60)
	local pscale = new("UIScale", { Parent = popFrame })

	local api = { Frame = f, Changed = Signal.new() }
	local selected, rows = {}, {}
	local open = false

	local searchBox
	if useSearch then
		local _, sb = makeField(win, popFrame, { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -78, 0, 28), Placeholder = "search…", IconSize = 12 })
		searchBox = sb
		local clr = new("TextButton", {
			Text = "CLEAR", AutoButtonColor = false, Font = Enum.Font.GothamBold, TextSize = 11, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(62, 28), Parent = popFrame,
		})
		corner(clr, 5)
		win:Paint(clr, { BackgroundColor3 = "Card", TextColor3 = "TextDim" })
		local cst = stroke(clr, win.Theme.Border, 1)
		win:Paint(cst, { Color = "Border" })
		clr.MouseButton1Click:Connect(function() api:Clear() end)
	end

	local listFrame = new("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(6, TOP), Size = UDim2.new(1, -12, 1, -(TOP + 6)),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollingEnabled = true, Parent = popFrame,
	})
	win:Paint(listFrame, { ScrollBarImageColor3 = "Accent" })
	list(listFrame, 2)
	f.Destroying:Connect(function()
		catcher:Destroy()
		popFrame:Destroy()
	end)

	local function count()
		local n, first = 0, nil
		for _, opt in ipairs(options) do
			if selected[opt] then
				n = n + 1
				first = first or opt
			end
		end
		return n, first
	end
	local function updateLabel()
		local n, first = count()
		if n == 0 then
			valueLbl.Text = o.Placeholder or "None selected"
		elseif n == 1 then
			valueLbl.Text = tostring(first)
		else
			valueLbl.Text = n .. " selected"
		end
	end
	local function paintRow(opt, instant)
		local r = rows[opt]
		if not r then return end
		local on = selected[opt] == true
		win:Set(r.box, { BackgroundColor3 = on and win.Theme.Status or win.Theme.Surface }, instant, 0.15)
		win:Set(r.tick, { TextTransparency = on and 0 or 1 }, instant, 0.15)
		win:Set(r.label, { TextColor3 = on and win.Theme.Status or win.Theme.Text }, instant, 0.15)
		r.label.Font = on and Enum.Font.GothamBold or Enum.Font.GothamMedium
	end
	local function paintAll(instant)
		for opt in pairs(rows) do paintRow(opt, instant) end
		updateLabel()
	end

	local function setOpen(v, instant)
		if v == open then return end
		open = v
		win:Tween(chev, 0.3, { Rotation = open and 180 or 0 }, EASE_BACK)
		if open then
			local sc = math.max(win._uiscale.Scale, 0.01)
			local w = f.AbsoluteSize.X / sc
			local headH = f.AbsoluteSize.Y / sc
			local h = TOP + math.min(#options, MAXROWS) * (ROW + 2) + 6
			local p = win:_rel(f, win._root)
			local rootH = win._root.AbsoluteSize.Y / sc
			popFrame.Size = UDim2.fromOffset(w, h)
			if (p.Y - 6 - h) >= HEAD_H or (p.Y + headH + 6 + h) > rootH then
				popFrame.AnchorPoint = Vector2.new(0, 1)
				popFrame.Position = UDim2.fromOffset(p.X, p.Y - 6)
			else
				popFrame.AnchorPoint = Vector2.new(0, 0)
				popFrame.Position = UDim2.fromOffset(p.X, p.Y + headH + 6)
			end
			if searchBox then searchBox.Text = "" end
			win:_clampPopup(popFrame, w, h)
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
	win.VisibilityChanged:Connect(function(vis) if not vis then setOpen(false, true) end end)

	local function build()
		for _, r in pairs(rows) do r.btn:Destroy() end
		rows = {}
		for i, opt in ipairs(options) do
			local btn = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, -4, 0, ROW), LayoutOrder = i, Parent = listFrame })
			corner(btn, 5)
			win:Paint(btn, { BackgroundColor3 = "CardHover" })
			local box = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(16, 16), BorderSizePixel = 0, Parent = btn })
			corner(box, 4)
			local bst = stroke(box, win.Theme.Border, 1)
			win:Paint(bst, { Color = "Border" })
			local tick = new("TextLabel", {
				BackgroundTransparency = 1, Size = FULL, Text = "✓", Font = Enum.Font.GothamBold, TextSize = 12,
				TextColor3 = Color3.fromRGB(12, 12, 12), TextTransparency = 1, Parent = box,
			})
			local lbl = win:Text(btn, tostring(opt), 12, "Text", Enum.Font.GothamMedium, { Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -38, 1, 0) })
			btn.MouseEnter:Connect(function()
				win:Tween(btn, 0.15, { BackgroundTransparency = 0.2 })
				win:Tween(lbl, 0.2, { Position = UDim2.fromOffset(38, 0) })
			end)
			btn.MouseLeave:Connect(function()
				win:Tween(btn, 0.15, { BackgroundTransparency = 1 })
				win:Tween(lbl, 0.2, { Position = UDim2.fromOffset(32, 0) })
			end)
			btn.MouseButton1Click:Connect(function() api:Toggle(opt) end)
			rows[opt] = { btn = btn, box = box, tick = tick, label = lbl }
		end
		paintAll(true)
	end

	if searchBox then
		searchBox:GetPropertyChangedSignal("Text"):Connect(function()
			local q = string.lower(searchBox.Text)
			for opt, r in pairs(rows) do
				r.btn.Visible = q == "" or string.find(string.lower(tostring(opt)), q, 1, true) ~= nil
			end
		end)
	end

	function api:Get()
		local out = {}
		for _, opt in ipairs(options) do
			if selected[opt] then table.insert(out, opt) end
		end
		return out
	end
	function api:IsSelected(opt) return selected[opt] == true end
	function api:Toggle(opt, state, silent)
		if not table.find(options, opt) then return end
		if state == nil then state = not selected[opt] end
		state = state and true or false
		if (selected[opt] == true) == state then return end
		selected[opt] = state or nil
		paintRow(opt)
		updateLabel()
		if not silent then
			task.spawn(safe, o.OnToggle, opt, state)
			task.spawn(safe, o.Callback, api:Get(), opt, state)
			api.Changed:Fire(api:Get())
		end
	end
	--- replace the whole selection (silent = no callbacks, instant = no tween)
	function api:Set(names, silent, instant)
		local want = {}
		for _, n in ipairs(names or {}) do want[n] = true end
		for _, opt in ipairs(options) do
			local on = want[opt] == true
			if (selected[opt] == true) ~= on then
				selected[opt] = on or nil
				paintRow(opt, instant)
				if not silent then
					task.spawn(safe, o.OnToggle, opt, on)
				end
			end
		end
		updateLabel()
		if not silent then
			task.spawn(safe, o.Callback, api:Get())
			api.Changed:Fire(api:Get())
		end
	end
	function api:Clear(silent) api:Set({}, silent) end
	function api:SetOptions(list2, keep)
		options = list2 or {}
		if not keep then selected = {} end
		for opt in pairs(selected) do
			if not table.find(options, opt) then selected[opt] = nil end
		end
		build()
	end

	f.MouseButton1Click:Connect(function() setOpen(not open) end)
	win:React(f, function(instant) paintAll(instant) end)
	updateLabel()
	build()
	if o.Default then api:Set(o.Default, true, true) end
	registerFlag(win, o, function() return api:Get() end, function(v) api:Set(v) end)
	return api
end

--- AddFrameSlot{ Height } -> a transparent holder Frame (put any custom Instances in it)
function Controls:AddFrameSlot(o)
	o = type(o) == "number" and { Height = o } or o or {}
	return new("Frame", {
		Name = "Slot", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, o.Height or 100),
		LayoutOrder = nextOrder(self), Parent = self._container,
	})
end

------------------------------------------------------------------------
-- Keep-inside helpers
------------------------------------------------------------------------
--- keeps a GuiObject (AnchorPoint ax, ay) fully inside the screen
local function clampToScreen(gui, obj, scale)
	local vp = gui.AbsoluteSize
	if vp.X <= 0 then return end
	local w, h = obj.Size.X.Offset * scale, obj.Size.Y.Offset * scale
	local a, pos = obj.AnchorPoint, obj.Position
	local x = pos.X.Scale * vp.X + pos.X.Offset - w * a.X
	local y = pos.Y.Scale * vp.Y + pos.Y.Offset - h * a.Y
	x = math.clamp(x, 0, math.max(0, vp.X - w))
	y = math.clamp(y, 0, math.max(0, vp.Y - h))
	obj.Position = UDim2.new(pos.X.Scale, x + w * a.X - pos.X.Scale * vp.X, pos.Y.Scale, y + h * a.Y - pos.Y.Scale * vp.Y)
end

function Window:_clampRoot()
	local base = self._dpi * self._user
	clampToScreen(self.Gui, self._root, math.min(base, self._uiscale.Scale))
end

function Window:_clampPopup(frame, w, h)
	local rw, rh = self._root.Size.X.Offset, self._root.Size.Y.Offset
	w, h = math.min(w, rw - 12), math.min(h, rh - 12)
	local x, y = frame.Position.X.Offset, frame.Position.Y.Offset
	if frame.AnchorPoint.Y == 1 then y = y - h end
	frame.AnchorPoint = Vector2.zero
	frame.Size = UDim2.fromOffset(w, h)
	frame.Position = UDim2.fromOffset(math.clamp(x, 6, math.max(6, rw - w - 6)), math.clamp(y, 6, math.max(6, rh - h - 6)))
end

------------------------------------------------------------------------
-- FPS / PING bar (stays visible when the window is hidden, draggable)
------------------------------------------------------------------------
function Window:_buildStatsBar()
	local bar = new("Frame", {
		Name = "StatsBar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(360, 34), BorderSizePixel = 0, Active = true, ZIndex = 130, Parent = self.Gui,
	})
	corner(bar, 8)
	self:Paint(bar, { BackgroundColor3 = "Surface" })
	self:GlowStroke(stroke(bar, Color3.new(1, 1, 1), 1.5), 60)
	local scale = new("UIScale", { Scale = math.max(self._dpi, 0.7), Parent = bar })
	local function cell(x)
		return self:Text(bar, "", 14, "Text", Enum.Font.Code, {
			Position = UDim2.fromScale(x, 0), Size = UDim2.fromScale(0.5, 1), TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
	local fpsL, pingL = cell(0), cell(0.5)
	fpsL.Text, pingL.Text = "FPS: --", "PING: --"

	local frames, last = 0, os.clock()
	self.Maid:Add(RunService.RenderStepped:Connect(function()
		frames = frames + 1
		local now = os.clock()
		if now - last < 0.5 then return end
		fpsL.Text = "FPS: " .. math.floor(frames / (now - last) + 0.5)
		frames, last = 0, now
		local ok, ping = pcall(function()
			return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
		if not ok then
			ok, ping = pcall(function() return LocalPlayer:GetNetworkPing() * 1000 end)
		end
		pingL.Text = "PING: " .. (ok and (math.floor(ping + 0.5) .. " ms") or "--")
	end))

	bar.InputBegan:Connect(function(input)
		if not isPointer(input) then return end
		local start, startPos = Vector2.new(input.Position.X, input.Position.Y), bar.Position
		trackDrag(self, function(p)
			local d = p - start
			bar.Position = startPos + UDim2.fromOffset(d.X, d.Y)
			clampToScreen(self.Gui, bar, scale.Scale)
		end, nil, input)
	end)
	self._statsBar = bar
end

function Window:SetStatsBar(on)
	if self._statsBar then self._statsBar.Visible = on == true end
end

------------------------------------------------------------------------
-- Split layout (left / right columns)
------------------------------------------------------------------------
--- local Left, Right = tabOrSubTabOrSection:AddSplit()
function Controls:AddSplit()
	local win = self._win
	local row = new("Frame", {
		Name = "Split", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(self), Parent = self._container,
	})
	local function column(x, offset)
		local col = new("Frame", {
			BackgroundTransparency = 1, Position = UDim2.new(x, offset, 0, 0), Size = UDim2.new(0.5, -4, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y, Parent = row,
		})
		list(col, 8)
		return setmetatable({ _win = win, _container = col, _reg = self._reg, Frame = col }, Section)
	end
	return column(0, 0), column(0.5, 4)
end

--- local Left, Right, tab = Window:AddSplitTab({ Title = "Name", Icon = "star" })
function Window:AddSplitTab(o)
	local tab = self:AddTab(o)
	local left, right = tab:AddSplit()
	return left, right, tab
end

------------------------------------------------------------------------
-- Image box: small square, image covers it, click = glowing white border
------------------------------------------------------------------------
--- AddImageBox{ Image = 123456, Size = 86, Default = false, Callback = function(on) end, Flag }
--- boxes added one after another sit side by side
function Controls:AddImageBox(o)
	o = o or {}
	local win = self._win
	local px = o.Size or 86

	local row = self._imgRow
	if not (row and row.Parent and row.LayoutOrder == self._order) then
		row = new("Frame", {
			Name = "ImageRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(self), Parent = self._container,
		})
		padding(row, 6, 6, 6, 6)
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 14),
			SortOrder = Enum.SortOrder.LayoutOrder, Parent = row,
		})
		self._imgRow = row
	end

	local box = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(px, px), BorderSizePixel = 0, Parent = row })
	corner(box, 10)
	win:Paint(box, { BackgroundColor3 = "Card" })
	local hint = win:Text(box, "ID", 12, "TextDim", Enum.Font.Code, { Size = FULL, TextXAlignment = Enum.TextXAlignment.Center })
	local img = new("ImageLabel", { BackgroundTransparency = 1, Size = FULL, ScaleType = Enum.ScaleType.Crop, ZIndex = 2, Parent = box })
	corner(img, 10)

	-- white glow: sharp inner line + two soft outer halos
	local function ring(grow, thick)
		local f = new("Frame", {
			BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, grow, 1, grow), ZIndex = 3, Parent = box,
		})
		corner(f, 10 + grow / 2)
		return stroke(f, Color3.new(1, 1, 1), thick, 1)
	end
	local rings = { { ring(0, 2.5), 0 }, { ring(5, 3), 0.6 }, { ring(11, 3), 0.85 } }

	local on = false
	local api = { Frame = box, Changed = Signal.new() }
	local function render()
		for _, r in ipairs(rings) do win:Tween(r[1], 0.2, { Transparency = on and r[2] or 1 }) end
	end
	function api:Set(v, silent)
		v = v == true
		if v == on then return end
		on = v
		render()
		if not silent then
			task.spawn(safe, o.Callback, on)
			self.Changed:Fire(on)
		end
	end
	function api:Get() return on end
	function api:SetImage(id)
		id = tostring(id or "")
		local num = id:match("^%d+$")
		if id == "0" then id, num = "", nil end
		local url = num and ("rbxassetid://" .. id) or id
		img.Image = url
		hint.Visible = url == ""
		if num then -- Decal IDs do not load directly: fall back to the thumbnail
			task.delay(3, function()
				if img.Parent and img.Image == url and not img.IsLoaded then
					img.Image = "rbxthumb://type=Asset&id=" .. num .. "&w=420&h=420"
				end
			end)
		end
	end
	function api:Destroy() box:Destroy() end

	box.MouseButton1Click:Connect(function() api:Set(not on) end)
	api:SetImage(o.Image)
	if o.Default then api:Set(true, true) end
	registerFlag(win, o, function() return on end, function(v) api:Set(v) end)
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
	local ost = stroke(outer, win.Theme.Border, 1)
	win:Paint(ost, { Color = "Border" })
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
	local bst = stroke(box, Color3.new(1, 1, 1), 2)
	self:GlowStroke(bst, 50)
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
	local bst = stroke(box, Color3.new(1, 1, 1), 2)
	self:GlowStroke(bst, 50)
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
		Title = "UI Color", Options = names, Colors = swatches, Default = "Neon Green", Flag = "uicolor",
		Callback = function(name)
			if map[name] then self:SetAccent(map[name]) end
		end,
	})
	look:AddToggle({ Title = "FPS / Ping Bar", Default = true, Flag = "statsbar", Shortcut = false, Callback = function(v) self:SetStatsBar(v) end })
	look:AddSlider({ Title = "UI Scale", Min = 0.7, Max = 1.3, Step = 0.05, Default = 1, Callback = function(v) self:SetScale(v) end })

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
-- ✦ SYSTEM 5: AVATAR / SKIN HUB
--   Client-side visuals only: you (or any player) as seen on YOUR screen.
--   Window:AddAvatarHub{} -> hub (real tab)  |  hub.Page:AddButton{...}  |  hub:Open()
------------------------------------------------------------------------
local FX_TEX = {
	fire = "rbxasset://textures/particles/fire_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	spark = "rbxasset://textures/particles/sparkles_main.dds",
}

local function hexc(s) return Color3.fromHex(s) end

local function rainbowSeq()
	local k = {}
	for i = 0, 6 do
		k[#k + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i % 6) / 6, 1, 1))
	end
	return ColorSequence.new(k)
end

local function sizeSeq(a, b)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

local function fadeSeq()
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 1),
	})
end

-- body groups ----------------------------------------------------------
local GROUPS = {
	Head = { "Head" },
	Torso = { "UpperTorso", "LowerTorso", "Torso" },
	["Left Arm"] = { "LeftUpperArm", "LeftLowerArm", "LeftHand", "Left Arm" },
	["Right Arm"] = { "RightUpperArm", "RightLowerArm", "RightHand", "Right Arm" },
	["Left Leg"] = { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Left Leg" },
	["Right Leg"] = { "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg" },
}
local COMPOSITE = {
	Arms = { "Left Arm", "Right Arm" },
	Legs = { "Left Leg", "Right Leg" },
}

local function bodyParts(char)
	local out = {}
	for _, p in ipairs(char:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Name ~= "TUI_FX" then
			table.insert(out, p)
		end
	end
	return out
end

local function groupParts(char, group)
	if group == "All" then return bodyParts(char) end
	local names = {}
	if COMPOSITE[group] then
		for _, g in ipairs(COMPOSITE[group]) do
			for _, n in ipairs(GROUPS[g]) do table.insert(names, n) end
		end
	elseif GROUPS[group] then
		names = GROUPS[group]
	end
	local out = {}
	for _, n in ipairs(names) do
		local p = char:FindFirstChild(n)
		if p and p:IsA("BasePart") then table.insert(out, p) end
	end
	return out
end

-- Korblox Deathspeaker: ONE single mesh piece replaces the whole right leg + shoe.
-- Tune these three if the leg looks too long / short / shifted on your avatar.
local KORBLOX_MESH, KORBLOX_TEX = "rbxassetid://902942093", "rbxassetid://902843398"
local KORBLOX_OFFSET = CFrame.new(0, -0.55, 0) -- R15: from the upper-leg center down to the leg center
local KORBLOX_SCALE = Vector3.new(1, 1.15, 1)

------------------------------------------------------------------------
-- Effect catalog (66 effects)
------------------------------------------------------------------------
local EFFECTS, EFFECT_NAMES = {}, {}
local function addFx(name, build)
	EFFECTS[name] = build
	table.insert(EFFECT_NAMES, name)
end

local function makeCtx(hub, char)
	local ctx = {
		hub = hub, char = char, k = hub.intensity, color = hub.override and hub.color or nil,
		_insts = {}, _conns = {}, _undo = {},
	}
	ctx.root = char:FindFirstChild("HumanoidRootPart")
	ctx.head = char:FindFirstChild("Head") or ctx.root
	ctx.hum = char:FindFirstChildOfClass("Humanoid")
	function ctx:track(inst)
		inst.Name = "TUI_FX"
		table.insert(self._insts, inst)
		return inst
	end
	function ctx:conn(c)
		table.insert(self._conns, c)
		return c
	end
	function ctx:undo(fn)
		table.insert(self._undo, fn)
	end
	function ctx:Clean()
		for _, c in ipairs(self._conns) do pcall(function() c:Disconnect() end) end
		for _, fn in ipairs(self._undo) do pcall(fn) end
		for _, i in ipairs(self._insts) do pcall(function() i:Destroy() end) end
		table.clear(self._conns)
		table.clear(self._undo)
		table.clear(self._insts)
	end
	return ctx
end

-- 1) Particle auras (28) ------------------------------------------------
-- name, texture, colorA, colorB, rate, life, speed, size, accelY, spread, glow
local AURAS = {
	{ "Inferno", "fire", "#FF7A00", "#FF2200", 60, 1.1, 3, 3.2, 6, 30, 0.8 },
	{ "Blue Flame", "fire", "#38BDF8", "#1D4ED8", 60, 1.1, 3, 3.2, 6, 30, 0.9 },
	{ "Purple Flame", "fire", "#C084FC", "#6D28D9", 60, 1.1, 3, 3.2, 6, 30, 0.9 },
	{ "Toxic Flame", "fire", "#A3FF12", "#16A34A", 60, 1.1, 3, 3.2, 6, 30, 0.9 },
	{ "White Fire", "fire", "#FFFFFF", "#BAE6FD", 60, 1.1, 3, 3.2, 6, 30, 1 },
	{ "Soul Fire", "fire", "#5EEAD4", "#0EA5E9", 55, 1.3, 2.5, 3.4, 7, 25, 1 },
	{ "Crimson Fire", "fire", "#FF4D6D", "#7F1D1D", 60, 1.1, 3, 3.2, 6, 30, 0.8 },
	{ "Lava Drip", "fire", "#FB923C", "#B91C1C", 25, 1.2, 0.5, 1.6, -6, 20, 0.7 },
	{ "Shadow Smoke", "smoke", "#111111", "#000000", 35, 2, 2, 4, 3, 60, 0 },
	{ "Dark Void", "smoke", "#6D28D9", "#000000", 35, 2, 2, 4.5, 3, 60, 0.3 },
	{ "Ghost Mist", "smoke", "#FFFFFF", "#CBD5E1", 25, 2.5, 1.5, 5, 2, 70, 0.5 },
	{ "Toxic Cloud", "smoke", "#84CC16", "#14532D", 35, 2, 2, 4.5, 3, 60, 0.3 },
	{ "Blood Mist", "smoke", "#B91C1C", "#450A0A", 35, 2, 2, 4.5, 3, 60, 0.2 },
	{ "Holy Light", "smoke", "#FDE047", "#FFFFFF", 25, 2, 2, 4.5, 4, 60, 1 },
	{ "Sand Storm", "smoke", "#D6B36A", "#8B6B2E", 45, 1.8, 6, 4, 0, 80, 0 },
	{ "Ice Frost", "spark", "#BAE6FD", "#38BDF8", 40, 2, 2, 1.4, -1, 180, 1 },
	{ "Snowfall", "spark", "#FFFFFF", "#E0F2FE", 30, 3, 1, 1, -3, 180, 0.4 },
	{ "Golden Dust", "spark", "#FACC15", "#F59E0B", 45, 2, 2, 1.2, 2, 180, 1 },
	{ "Stardust", "spark", "#FFFFFF", "#FDE68A", 50, 2, 3, 1, 3, 180, 1 },
	{ "Galaxy", "spark", "#7C3AED", "#2563EB", 60, 2.2, 3, 1.4, 2, 180, 1 },
	{ "Rainbow Sparks", "spark", "rainbow", "rainbow", 70, 1.6, 4, 1.3, 2, 180, 1 },
	{ "Electric Arc", "spark", "#22D3EE", "#FFFFFF", 90, 0.5, 10, 1.2, 0, 180, 1 },
	{ "Plasma", "spark", "#E879F9", "#7E22CE", 80, 1, 6, 1.6, 0, 180, 1 },
	{ "Embers", "spark", "#FB923C", "#DC2626", 50, 2, 2, 0.9, 6, 180, 1 },
	{ "Sakura Petals", "spark", "#FBCFE8", "#F472B6", 30, 3, 1.5, 1.3, -2, 180, 0.5 },
	{ "Love Burst", "spark", "#FB7185", "#E11D48", 40, 2, 3, 1.6, 3, 180, 1 },
	{ "Matrix Rain", "spark", "#22C55E", "#14532D", 60, 1.8, 0.5, 1, -8, 30, 1 },
	{ "Aqua Bubbles", "spark", "#BFDBFE", "#60A5FA", 35, 2.5, 1.5, 1.4, 3, 180, 0.5 },
}
for _, a in ipairs(AURAS) do
	local name, tex, c1, c2, rate, life, speed, size, accY, spread, glow = table.unpack(a)
	addFx("[Aura] " .. name, function(ctx)
		local em = ctx:track(Instance.new("ParticleEmitter"))
		em.Texture = FX_TEX[tex]
		if c1 == "rainbow" and not ctx.color then
			em.Color = rainbowSeq()
		else
			local ca = ctx.color or hexc(c1)
			local cb = ctx.color and ctx.color:Lerp(Color3.new(1, 1, 1), 0.35) or hexc(c2)
			em.Color = ColorSequence.new(ca, cb)
		end
		em.Rate = rate * ctx.k
		em.Lifetime = NumberRange.new(life * 0.7, life)
		em.Speed = NumberRange.new(speed * 0.6, speed)
		em.Size = sizeSeq(size, size * 0.3)
		em.Transparency = fadeSeq()
		em.Acceleration = Vector3.new(0, accY, 0)
		em.SpreadAngle = Vector2.new(spread, spread)
		em.LightEmission = glow
		em.Rotation = NumberRange.new(0, 360)
		em.RotSpeed = NumberRange.new(-60, 60)
		em.Parent = ctx.root
	end)
end

-- 2) Light effects (6) --------------------------------------------------
local function lightFx(name, mode)
	addFx("[Light] " .. name, function(ctx)
		local base = ctx.color or hexc("#30FF6A")
		local L
		if mode == "beam" then
			L = ctx:track(Instance.new("SpotLight"))
			L.Face = Enum.NormalId.Bottom
			L.Angle = 120
			L.Range = 26
			L.Brightness = 4 * ctx.k
			L.Color = base
		else
			L = ctx:track(Instance.new("PointLight"))
			L.Range = 16 * math.clamp(ctx.k, 0.5, 2)
			L.Brightness = 3
			L.Color = base
		end
		L.Shadows = false
		L.Parent = ctx.root
		if mode == "beam" then return end
		local t = 0
		ctx:conn(RunService.Heartbeat:Connect(function(dt)
			t = t + dt
			if mode == "pulse" then
				L.Brightness = (2 + 2 * math.sin(t * 4)) * ctx.k
			elseif mode == "strobe" then
				L.Brightness = (math.floor(t * 12) % 2 == 0) and 5 * ctx.k or 0
			elseif mode == "rgb" then
				L.Color = Color3.fromHSV((t * 0.5) % 1, 1, 1)
			elseif mode == "aurora" then
				L.Color = Color3.fromHSV(0.45 + 0.15 * math.sin(t * 0.8), 0.9, 1)
			elseif mode == "breathe" then
				L.Brightness = (1.5 + 1.5 * math.sin(t * 1.5)) * ctx.k
			end
		end))
	end)
end
lightFx("Neon Pulse", "pulse")
lightFx("Strobe", "strobe")
lightFx("RGB Cycle", "rgb")
lightFx("Aurora Glow", "aurora")
lightFx("Breathing Glow", "breathe")
lightFx("Underglow Beam", "beam")

-- 3) Outline / highlight effects (6) -----------------------------------
local function glowFx(name, fill, outline, fillT, mode)
	addFx("[Glow] " .. name, function(ctx)
		local h = ctx:track(Instance.new("Highlight"))
		h.Adornee = ctx.char
		h.FillColor = ctx.color or hexc(fill)
		h.OutlineColor = ctx.color or hexc(outline)
		h.FillTransparency = fillT
		h.OutlineTransparency = 0
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = ctx.char
		if mode then
			local t = 0
			ctx:conn(RunService.Heartbeat:Connect(function(dt)
				t = t + dt
				if mode == "rainbow" then
					local c = Color3.fromHSV((t * 0.4) % 1, 1, 1)
					h.OutlineColor, h.FillColor = c, c
				elseif mode == "pulse" then
					h.OutlineTransparency = 0.5 + 0.5 * math.sin(t * 4)
				end
			end))
		end
	end)
end
glowFx("White Outline", "#FFFFFF", "#FFFFFF", 1)
glowFx("Neon Red Outline", "#FF0033", "#FF0033", 0.85)
glowFx("Cyber Cyan", "#00E5FF", "#00E5FF", 0.8)
glowFx("Rainbow Outline", "#FFFFFF", "#FFFFFF", 0.8, "rainbow")
glowFx("Ghost Silhouette", "#FFFFFF", "#9CA3AF", 0.55)
glowFx("Pulse Outline", "#A855F7", "#A855F7", 0.9, "pulse")

-- 4) Trails (6) ---------------------------------------------------------
local function trailFx(name, seq, life)
	addFx("[Trail] " .. name, function(ctx)
		local a0 = ctx:track(Instance.new("Attachment"))
		a0.Position = Vector3.new(0, 0.9, 0)
		a0.Parent = ctx.root
		local a1 = ctx:track(Instance.new("Attachment"))
		a1.Position = Vector3.new(0, -0.9, 0)
		a1.Parent = ctx.root
		local tr = ctx:track(Instance.new("Trail"))
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = life
		tr.Color = ctx.color and ColorSequence.new(ctx.color, ctx.color:Lerp(Color3.new(1, 1, 1), 0.4)) or seq
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		tr.WidthScale = NumberSequence.new(1, 0)
		tr.LightEmission = 1
		tr.FaceCamera = true
		tr.Parent = ctx.root
	end)
end
trailFx("Rainbow", rainbowSeq(), 0.8)
trailFx("Fire", ColorSequence.new(hexc("#FFB300"), hexc("#FF2200")), 0.6)
trailFx("Shadow", ColorSequence.new(hexc("#1F1F1F"), hexc("#000000")), 0.9)
trailFx("Light", ColorSequence.new(hexc("#FFFFFF"), hexc("#FDE68A")), 0.6)
trailFx("Ice", ColorSequence.new(hexc("#E0F2FE"), hexc("#38BDF8")), 0.7)
trailFx("Gold", ColorSequence.new(hexc("#FDE047"), hexc("#B45309")), 0.7)

-- 5) Orbit / geometry effects (7) --------------------------------------
local function mkPart(ctx, shape, size, color, mat, transp)
	local p = ctx:track(Instance.new("Part"))
	p.Shape = shape
	p.Size = size
	p.Color = ctx.color or color
	p.Material = mat or Enum.Material.Neon
	p.Transparency = transp or 0
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = workspace.CurrentCamera or workspace
	return p
end

local function orbitFx(name, setup)
	addFx("[Orbit] " .. name, function(ctx)
		local upd = setup(ctx)
		local t = 0
		ctx:conn(RunService.Heartbeat:Connect(function(dt)
			if not (ctx.root and ctx.root.Parent) then return end
			t = t + dt
			upd(t)
		end))
	end)
end

local PI = math.pi
orbitFx("Halo", function(ctx)
	local ring = mkPart(ctx, Enum.PartType.Cylinder, Vector3.new(0.12, 2.6, 2.6), hexc("#FDE047"))
	return function(t)
		ring.CFrame = ctx.head.CFrame * CFrame.new(0, 1.3 + 0.08 * math.sin(t * 2), 0) * CFrame.Angles(0, 0, PI / 2)
	end
end)
orbitFx("Orbiting Orbs", function(ctx)
	local orbs = {}
	for i = 1, 3 do orbs[i] = mkPart(ctx, Enum.PartType.Ball, Vector3.new(0.9, 0.9, 0.9), hexc("#38BDF8")) end
	return function(t)
		for i, o in ipairs(orbs) do
			o.CFrame = ctx.root.CFrame * CFrame.Angles(0, t * 2 + i * 2 * PI / 3, 0) * CFrame.new(4.2, math.sin(t * 3 + i), 0)
		end
	end
end)
orbitFx("Energy Ring", function(ctx)
	local ring = mkPart(ctx, Enum.PartType.Cylinder, Vector3.new(0.12, 5.5, 5.5), hexc("#A855F7"), nil, 0.2)
	return function(t)
		ring.CFrame = ctx.root.CFrame * CFrame.Angles(t * 1.2, 0, 0) * CFrame.Angles(0, 0, PI / 2)
	end
end)
orbitFx("Twin Rings", function(ctx)
	local r1 = mkPart(ctx, Enum.PartType.Cylinder, Vector3.new(0.1, 6, 6), hexc("#22D3EE"), nil, 0.25)
	local r2 = mkPart(ctx, Enum.PartType.Cylinder, Vector3.new(0.1, 7, 7), hexc("#F472B6"), nil, 0.25)
	return function(t)
		r1.CFrame = ctx.root.CFrame * CFrame.Angles(t * 1.4, 0, 0) * CFrame.Angles(0, 0, PI / 2)
		r2.CFrame = ctx.root.CFrame * CFrame.Angles(0, t, t * 0.8) * CFrame.Angles(0, 0, PI / 2)
	end
end)
orbitFx("Shield Bubble", function(ctx)
	local ball = mkPart(ctx, Enum.PartType.Ball, Vector3.new(8.5, 8.5, 8.5), hexc("#60A5FA"), Enum.Material.ForceField, 0.5)
	return function()
		ball.CFrame = ctx.root.CFrame
	end
end)
orbitFx("Satellite Cubes", function(ctx)
	local cubes = {}
	for i = 1, 4 do cubes[i] = mkPart(ctx, Enum.PartType.Block, Vector3.new(0.9, 0.9, 0.9), hexc("#F59E0B")) end
	return function(t)
		for i, c in ipairs(cubes) do
			c.CFrame = ctx.root.CFrame * CFrame.Angles(0, -t * 1.6 + i * PI / 2, 0) * CFrame.new(5, 0.5 * math.sin(t * 2 + i), 0)
				* CFrame.Angles(t * 2, t * 3, 0)
		end
	end
end)
orbitFx("Light Pillar", function(ctx)
	local pillar = mkPart(ctx, Enum.PartType.Cylinder, Vector3.new(40, 2.2, 2.2), hexc("#FFFFFF"), nil, 0.75)
	return function()
		pillar.CFrame = ctx.root.CFrame * CFrame.Angles(0, 0, PI / 2)
	end
end)

-- 6) Body skins / materials (14, exclusive) ----------------------------
-- name, material, color, transparency, reflectance
local SKINS = {
	{ "Neon Body", Enum.Material.Neon, "#00FFD0", 0, 0 },
	{ "Gold", Enum.Material.Metal, "#FFD700", 0, 0.3 },
	{ "Chrome", Enum.Material.Metal, "#E5E7EB", 0, 0.6 },
	{ "Ice", Enum.Material.Ice, "#BFEFFF", 0, 0 },
	{ "Glass", Enum.Material.Glass, "#CFE8FF", 0.4, 0 },
	{ "Crystal", Enum.Material.Glass, "#A78BFA", 0.3, 0.2 },
	{ "Diamond", Enum.Material.Glass, "#FFFFFF", 0.2, 0.4 },
	{ "Emerald", Enum.Material.Glass, "#10B981", 0.25, 0.2 },
	{ "Ghost", Enum.Material.SmoothPlastic, "#FFFFFF", 0.6, 0 },
	{ "Shadow", Enum.Material.SmoothPlastic, "#050505", 0, 0 },
	{ "Lava", Enum.Material.Neon, "#FF4500", 0, 0 },
	{ "Marble", Enum.Material.Marble, "#F5F5F5", 0, 0 },
	{ "Obsidian", Enum.Material.Slate, "#0A0A0F", 0, 0.2 },
	{ "Cyber Grid", Enum.Material.ForceField, "#00FFD0", 0, 0 },
}
for _, s in ipairs(SKINS) do
	local name, mat, color, transp, refl = table.unpack(s)
	addFx("[Skin] " .. name, function(ctx)
		local hub = ctx.hub
		for _, p in ipairs(bodyParts(ctx.char)) do
			hub:Capture(p)
			p.Material = mat
			p.Color = ctx.color or hexc(color)
			p.Transparency = transp
			p.Reflectance = refl
		end
		ctx:undo(function()
			hub:RestoreOrig()
			hub:ApplyBodyState()
		end)
	end)
end

Library.EffectNames = EFFECT_NAMES

------------------------------------------------------------------------
-- Hub object
------------------------------------------------------------------------
local AvatarHub = {}
AvatarHub.__index = AvatarHub

local ACC_SLOTS = { "Hair", "Hat", "Face", "Neck", "Shoulder", "Front", "Back", "Waist", "Shoes" }

local function parseId(text)
	local n = tostring(text or ""):match("%d+")
	return n and tonumber(n) or nil
end

function AvatarHub:Char()
	local p = self.target
	return p and p.Character
end

function AvatarHub:Hum()
	local c = self:Char()
	return c and c:FindFirstChildOfClass("Humanoid")
end

function AvatarHub:Notify(title, content, kind)
	self.win:Notify({ Title = title, Content = content, Type = kind or "info", Duration = 2.5 })
end

-- original property capture / restore ----------------------------------
function AvatarHub:Capture(i)
	if self.orig[i] then return end
	local o = {}
	if i:IsA("BasePart") then
		o.Material, o.Color, o.Transparency, o.Reflectance = i.Material, i.Color, i.Transparency, i.Reflectance
		if i:IsA("MeshPart") then o.MeshId, o.TextureID = i.MeshId, i.TextureID end
	elseif i:IsA("Decal") then
		o.Texture, o.Transparency = i.Texture, i.Transparency
	end
	self.orig[i] = o
end

function AvatarHub:RestoreOrig()
	for i, o in pairs(self.orig) do
		if i.Parent then
			for k, v in pairs(o) do pcall(function() i[k] = v end) end
		end
	end
	table.clear(self.orig)
end

function AvatarHub:Backup(inst)
	local char = self:Char()
	if self._bkChar ~= char then
		self._bk = {}
		self._bkChar = char
	end
	table.insert(self._bk, inst:Clone())
end

-- body state (package / material / colors / hidden limbs) --------------
function AvatarHub:ApplyBodyState()
	local char = self:Char()
	if not char then return end
	local st = self.state
	self:Dirty()
	if st.korblox then self:ApplyKorblox(char) else self:ClearKorblox() end
	if st.material then
		for _, p in ipairs(bodyParts(char)) do
			self:Capture(p)
			p.Material = st.material
		end
	end
	for _, g in ipairs({ "All", "Head", "Torso", "Arms", "Legs" }) do
		local c = st.colors[g]
		if c then
			for _, p in ipairs(groupParts(char, g)) do
				self:Capture(p)
				p.Color = c
			end
		end
	end
	for g, on in pairs(st.hide) do
		if on then
			for _, p in ipairs(groupParts(char, g)) do
				self:Capture(p)
				p.Transparency = 1
			end
			if g == "Head" then
				local head = char:FindFirstChild("Head")
				if head then
					for _, d in ipairs(head:GetChildren()) do
						if d:IsA("Decal") then
							self:Capture(d)
							d.Transparency = 1
						end
					end
				end
			end
		end
	end
end

function AvatarHub:SetHidden(group, on)
	self.state.hide[group] = on or nil
	if not on then
		self:RestoreOrig()
	end
	self:ApplyBodyState()
	if not on then self:RebuildEffects(true) end
end

function AvatarHub:ApplyShapeState()
	local hum = self:Hum()
	if not hum then return end
	self:Dirty()
	for name, val in pairs(self.state.scale) do
		local v = hum:FindFirstChild(name)
		if v and v:IsA("NumberValue") then
			if self._origScale[name] == nil then self._origScale[name] = v.Value end
			pcall(function() v.Value = val end)
		end
	end
end

-- clothing / accessories / face ---------------------------------------
function AvatarHub:SetClothing(kind, text)
	local className = ({ Shirt = "Shirt", Pants = "Pants", Graphic = "ShirtGraphic" })[kind]
	local char = self:Char()
	if not (char and className) then return end
	local id = parseId(text)
	self.state.clothing[kind] = id
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA(className) then
			if not c:GetAttribute("TUI") then self:Backup(c) end
			c:Destroy()
		end
	end
	if not id then return true end
	local asset = loadAsset(id)
	if not asset then
		self:Notify("LOAD FAILED", "Could not load asset " .. tostring(id), "error")
		return false
	end
	local item = asset:IsA(className) and asset or asset:FindFirstChildWhichIsA(className, true)
	if not item then
		asset:Destroy()
		self:Notify("WRONG TYPE", "That asset is not a " .. kind .. ".", "warning")
		return false
	end
	local clone = item:Clone()
	clone:SetAttribute("TUI", true)
	clone.Parent = char
	asset:Destroy()
	return true
end

function AvatarHub:SetAccessory(slot, text)
	local char, hum = self:Char(), self:Hum()
	if not (char and hum) then return end
	local id = parseId(text)
	self.state.acc[slot] = id
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Accessory") and c:GetAttribute("TUI_Slot") == slot then c:Destroy() end
	end
	if not id then return true end
	local asset = loadAsset(id)
	if not asset then
		self:Notify("LOAD FAILED", "Could not load asset " .. tostring(id), "error")
		return false
	end
	local acc = asset:IsA("Accessory") and asset or asset:FindFirstChildWhichIsA("Accessory", true)
	if not acc then
		asset:Destroy()
		self:Notify("WRONG TYPE", "That asset is not an accessory.", "warning")
		return false
	end
	local clone = acc:Clone()
	clone:SetAttribute("TUI_Slot", slot)
	hum:AddAccessory(clone)
	asset:Destroy()
	return true
end

function AvatarHub:RemoveAllAccessories()
	local char = self:Char()
	if not char then return end
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Accessory") then
			if not c:GetAttribute("TUI_Slot") then self:Backup(c) end
			c:Destroy()
		end
	end
	table.clear(self.state.acc)
end

function AvatarHub:SetFace(text)
	local char = self:Char()
	local head = char and char:FindFirstChild("Head")
	local face = head and head:FindFirstChildWhichIsA("Decal")
	if not face then return end
	local id = parseId(text)
	self:Capture(face)
	self.state.face = id
	if id then
		face.Texture = "rbxassetid://" .. id
	else
		pcall(function() face.Texture = self.orig[face] and self.orig[face].Texture or face.Texture end)
	end
end

-- effects ---------------------------------------------------------------
function AvatarHub:_addEffectRaw(name)
	local build = EFFECTS[name]
	local char = self:Char()
	if not build then return false end
	if not (char and char:FindFirstChild("HumanoidRootPart")) then
		self:Notify("NO CHARACTER", "Target has no character yet.", "warning")
		return false
	end
	if self.active[name] then self:RemoveEffect(name) end
	if name:sub(1, 6) == "[Skin]" then
		for _, n in ipairs(table.clone(self.order)) do
			if n:sub(1, 6) == "[Skin]" then self:RemoveEffect(n) end
		end
	end
	local ctx = makeCtx(self, char)
	local ok, err = pcall(build, ctx)
	if not ok then
		ctx:Clean()
		warn("[TacticalUI] effect error: " .. tostring(err))
		return false
	end
	self.active[name] = ctx
	table.insert(self.order, name)
	return true
end

function AvatarHub:AddEffect(name)
	local ok = self:_addEffectRaw(name)
	self:SyncEffectList()
	self:Dirty()
	return ok
end

function AvatarHub:RemoveEffect(name)
	local ctx = self.active[name]
	if not ctx then return end
	self.active[name] = nil
	local i = table.find(self.order, name)
	if i then table.remove(self.order, i) end
	ctx:Clean()
	self:SyncEffectList()
	self:Dirty()
end

function AvatarHub:ClearEffects()
	self._noSync = true
	for _, n in ipairs(table.clone(self.order)) do self:RemoveEffect(n) end
	self._noSync = false
	self:SyncEffectList()
	self:Dirty()
end

function AvatarHub:RebuildEffects()
	self._noSync = true
	local names = table.clone(self.order)
	for _, n in ipairs(names) do
		local ctx = self.active[n]
		if ctx then ctx:Clean() end
		self.active[n] = nil
	end
	table.clear(self.order)
	for _, n in ipairs(names) do self:AddEffect(n) end
	self._noSync = false
	self:SyncEffectList()
	self:Dirty()
end

function AvatarHub:ReapplyAll()
	self:ApplyBodyState()
	self:ApplyShapeState()
	task.spawn(function()
		for kind, id in pairs(self.state.clothing) do self:SetClothing(kind, id) end
		for slot, id in pairs(self.state.acc) do self:SetAccessory(slot, id) end
		if self.state.face then self:SetFace(self.state.face) end
	end)
	self:RebuildEffects()
end

function AvatarHub:ResetBody()
	self:RestoreOrig()
	self:ClearKorblox()
	self:Dirty()
	self.state.korblox, self.state.material = nil, nil
	table.clear(self.state.colors)
	table.clear(self.state.hide)
	table.clear(self.state.scale)
	local hum = self:Hum()
	if hum then
		for name, v in pairs(self._origScale) do
			local nv = hum:FindFirstChild(name)
			if nv then pcall(function() nv.Value = v end) end
		end
	end
	self:RebuildEffects()
end

function AvatarHub:ResetAll()
	self:ClearEffects()
	self:ResetBody()
	local char, hum = self:Char(), self:Hum()
	if char then
		for _, c in ipairs(char:GetChildren()) do
			if c:GetAttribute("TUI") or c:GetAttribute("TUI_Slot") then c:Destroy() end
		end
		if self._bkChar == char and hum then
			for _, b in ipairs(self._bk) do
				local c = b:Clone()
				if c:IsA("Accessory") then hum:AddAccessory(c) else c.Parent = char end
			end
			self._bk = {}
		end
	end
	table.clear(self.state.clothing)
	table.clear(self.state.acc)
	if self.state.face then self:SetFace("") end
	self.state.face = nil
end

-- target / respawn -----------------------------------------------------
function AvatarHub:BindTarget()
	if self._cc then self._cc:Disconnect() self._cc = nil end
	local p = self.target
	if not p then return end
	self._cc = p.CharacterAdded:Connect(function(char)
		if not self.autoReapply or self._dead then return end
		char:WaitForChild("HumanoidRootPart", 10)
		task.wait(1.5)
		if self._dead then return end
		self:ReapplyAll()
	end)
end

function AvatarHub:SetTarget(p)
	if not p or p == self.target then return end
	self:ClearEffects()
	self:RestoreOrig()
	self:ClearKorblox()
	self.target = p
	self:Dirty()
	self:BindTarget()
	if p ~= LocalPlayer then
		self:Notify("TARGET", p.DisplayName .. " — visual only on your screen.", "info")
	end
	self:ReapplyAll()
end

function AvatarHub:Open()
	local win = self.win
	if win._activeTab ~= self.tab then win._prevTab = win._activeTab end
	win:SelectTab(self.tab)
end

function AvatarHub:Back()
	local win = self.win
	win:SelectTab(win._prevTab or win.Tabs[1])
end

function AvatarHub:AddEntryButton(container, text)
	return container:AddButton({
		Title = text or "Avatar Hub", Icon = "shirt", Style = "primary",
		Callback = function() self:Open() end,
	})
end

function AvatarHub:Destroy()
	self._dead = true
	self:ClearEffects()
	self:ClearKorblox()
	if self._pvConn then self._pvConn:Disconnect() end
	if self._cc then self._cc:Disconnect() end
	if self._pc1 then self._pc1:Disconnect() end
	if self._pc2 then self._pc2:Disconnect() end
end

------------------------------------------------------------------------
-- Korblox (ONE piece: whole right leg + shoe replaced by a single mesh)
------------------------------------------------------------------------
function AvatarHub:ClearKorblox()
	if self._korbPart then
		pcall(function() self._korbPart:Destroy() end)
		self._korbPart = nil
	end
end

function AvatarHub:ApplyKorblox(char)
	local upper = char:FindFirstChild("RightUpperLeg") or char:FindFirstChild("Right Leg")
	if not (upper and upper:IsA("BasePart")) then
		if not self._korbloxWarned then
			self._korbloxWarned = true
			self:Notify("KORBLOX", "No right leg found on this character.", "warning")
		end
		return
	end
	-- 1) the old leg + FOOT disappear (this is what deletes your shoe)
	for _, n in ipairs({ "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg" }) do
		local p = char:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			self:Capture(p)
			p.Transparency = 1
			for _, d in ipairs(p:GetChildren()) do
				if d:IsA("Decal") or d:IsA("Texture") then
					self:Capture(d)
					d.Transparency = 1
				end
			end
		end
	end
	-- 2) shoes / accessories hanging on the right foot disappear too
	for _, acc in ipairs(char:GetChildren()) do
		if acc:IsA("Accessory") then
			local handle = acc:FindFirstChild("Handle")
			if handle then
				for _, att in ipairs(handle:GetChildren()) do
					if att:IsA("Attachment") and (att.Name == "RightFootAttachment" or att.Name == "RightLowerLegAttachment") then
						for _, d in ipairs(acc:GetDescendants()) do
							if d:IsA("BasePart") then
								self:Capture(d)
								d.Transparency = 1
							end
						end
						break
					end
				end
			end
		end
	end
	-- 3) ONE single Korblox piece welded to the leg
	local part = self._korbPart
	if not (part and part.Parent == char) then
		self:ClearKorblox()
		part = Instance.new("Part")
		part.Name = "TUI_FX"
		part.Size = Vector3.new(1, 2, 1)
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.FileMesh
		mesh.MeshId = KORBLOX_MESH
		mesh.TextureId = KORBLOX_TEX
		local r6 = upper.Name == "Right Leg"
		mesh.Scale = r6 and Vector3.new(1, 1, 1) or KORBLOX_SCALE
		mesh.Parent = part
		part.CFrame = upper.CFrame * (r6 and CFrame.new() or KORBLOX_OFFSET)
		part.Parent = char
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = upper
		weld.Part1 = part
		weld.Parent = part
		self._korbPart = part
	end
end

function AvatarHub:SetKorblox(on)
	self.state.korblox = on or nil
	if not on then
		self:RestoreOrig()
		self:ClearKorblox()
	end
	self:ApplyBodyState()
	if not on then self:RebuildEffects() end
	self:Dirty()
end

------------------------------------------------------------------------
-- Effects <-> multi-dropdown sync
------------------------------------------------------------------------
function AvatarHub:SyncEffectList()
	if self._noSync or not self._effDD then return end
	pcall(function() self._effDD:Set(table.clone(self.order), true, true) end)
end

function AvatarHub:Dirty()
	if self._pv then self._pv.dirty = true end
end

------------------------------------------------------------------------
-- Live avatar preview box (ViewportFrame with a clone of the target)
------------------------------------------------------------------------
function AvatarHub:RefreshPreview()
	local pv = self._pv
	if not (pv and pv.vp.Parent) then return end
	if pv.model then
		pv.model:Destroy()
		pv.model = nil
	end
	local p = self.target
	pv.cap.Text = string.upper(p and p.DisplayName or "—") .. "  •  " .. #self.order .. " FX"
	local char = self:Char()
	if not char then return end
	local prev = char.Archivable
	char.Archivable = true
	local ok, clone = pcall(function() return char:Clone() end)
	pcall(function() char.Archivable = prev end)
	if not ok or not clone then return end
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Trail") or d:IsA("Beam") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local hum = clone:FindFirstChildOfClass("Humanoid")
	if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
	clone.Parent = pv.world
	pv.model = clone
	local piv = clone:GetPivot()
	pv.pivot = piv.Position
	clone:PivotTo(CFrame.new(piv.Position))
	local cf, size = clone:GetBoundingBox()
	local fov = 28
	pv.cam.FieldOfView = fov
	local dist = (math.max(size.Y, size.X) * 0.5) / math.tan(math.rad(fov * 0.5)) * 1.18 + size.Z * 0.5
	local center = cf.Position
	pv.cam.CFrame = CFrame.lookAt(center + Vector3.new(0, size.Y * 0.04, -dist), center)
	self:_pvApply()
end

function AvatarHub:_pvApply()
	local pv = self._pv
	if pv and pv.model and pv.model.Parent then
		pv.model:PivotTo(CFrame.new(pv.pivot) * CFrame.Angles(0, pv.angle, 0))
	end
end

function AvatarHub:_buildPreview(page, PV)
	local win = self.win
	local slot = page:AddFrameSlot({ Height = PV + 18 })
	local box = new("Frame", {
		Name = "AvatarBox", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(PV, PV), BorderSizePixel = 0, Parent = slot,
	})
	corner(box, 14)
	win:Paint(box, { BackgroundColor3 = "Card" })
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(135, 135, 135)), Rotation = 90, Parent = box })
	win:GlowStroke(stroke(box, Color3.new(1, 1, 1), 2.5), 55)

	local ground = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), Size = UDim2.fromOffset(PV * 0.62, 16),
		BorderSizePixel = 0, BackgroundTransparency = 0.72, Parent = box,
	})
	corner(ground, UDim.new(1, 0))
	win:Paint(ground, { BackgroundColor3 = "Status" })

	local vp = new("ViewportFrame", {
		Name = "Preview", BackgroundTransparency = 1, Size = FULL, Ambient = Color3.fromRGB(170, 170, 170),
		LightColor = Color3.fromRGB(255, 255, 255), LightDirection = Vector3.new(-0.5, -0.7, -0.6), Parent = box,
	})
	local world = new("WorldModel", { Parent = vp })
	local cam = new("Camera", { FieldOfView = 28, Parent = vp })
	vp.CurrentCamera = cam

	-- tactical corner brackets
	local function bracket(ax, ay)
		local b = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(ax, ay), Position = UDim2.fromScale(ax, ay), Size = UDim2.fromOffset(18, 18), ZIndex = 3, Parent = box })
		local h = new("Frame", { BorderSizePixel = 0, AnchorPoint = Vector2.new(ax, ay), Position = UDim2.fromScale(ax, ay), Size = UDim2.new(1, 0, 0, 2), Parent = b })
		local v = new("Frame", { BorderSizePixel = 0, AnchorPoint = Vector2.new(ax, ay), Position = UDim2.fromScale(ax, ay), Size = UDim2.new(0, 2, 1, 0), Parent = b })
		win:Paint(h, { BackgroundColor3 = "Status" })
		win:Paint(v, { BackgroundColor3 = "Status" })
		b.Position = UDim2.new(ax, ax == 0 and 8 or -8, ay, ay == 0 and 8 or -8)
	end
	bracket(0, 0) bracket(1, 0) bracket(0, 1) bracket(1, 1)

	win:Text(box, "AVATAR PREVIEW", 10, "TextDim", Library.Fonts.Typewriter, { Position = UDim2.fromOffset(32, 9), Size = UDim2.new(1, -90, 0, 12), ZIndex = 4 })
	local cap = win:Text(box, "", 11, "Status", Enum.Font.Code, {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -40, 0, 14),
		TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4,
	})

	local hit = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = FULL, ZIndex = 2, Parent = box })
	local spinBtn = new("TextButton", {
		Text = "", AutoButtonColor = false, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -30, 0, 6),
		Size = UDim2.fromOffset(24, 24), ZIndex = 5, Parent = box,
	})
	corner(spinBtn, 6)
	win:Paint(spinBtn, { BackgroundColor3 = "Surface" })
	local spinIc = win:Icon(spinBtn, "rotate-cw", 14, "Status", "↻")
	spinIc.AnchorPoint = Vector2.new(0.5, 0.5)
	spinIc.Position = UDim2.fromScale(0.5, 0.5)
	spinIc.ZIndex = 6

	local pv = { box = box, vp = vp, world = world, cam = cam, cap = cap, angle = math.rad(20), spin = true, dirty = true, dragging = false, pivot = Vector3.zero }
	self._pv = pv

	spinBtn.MouseButton1Click:Connect(function()
		pv.spin = not pv.spin
		win:Tween(spinIc, 0.2, { Rotation = spinIc.Rotation + 180 })
		win:Set(spinIc, { [iconProp(spinIc)] = pv.spin and win.Theme.Status or win.Theme.TextDim }, false, 0.2)
	end)
	hit.InputBegan:Connect(function(input)
		if not isPointer(input) then return end
		pv.dragging = true
		local last = Vector2.new(input.Position.X, input.Position.Y)
		trackDrag(win, function(p)
			pv.angle = pv.angle - (p.X - last.X) * 0.014
			last = p
		end, function() pv.dragging = false end, input)
	end)

	local acc = 0
	self._pvConn = RunService.Heartbeat:Connect(function(dt)
		if self._dead then return end
		if not (win._visible and win._activeTab == self.tab and page._active) then return end
		acc = acc + dt
		if pv.dirty or acc > 1.2 then
			acc = 0
			pv.dirty = false
			self:RefreshPreview()
		end
		if pv.spin and not pv.dragging then pv.angle = pv.angle + dt * 0.9 end
		self:_pvApply()
	end)
end

------------------------------------------------------------------------
-- Window:AddAvatarHub  -> a real sidebar TAB:
--   [Skin]  big preview box  +  multi-select effects list  +  your buttons
--   [Body] [Style] [Gear]  extra pages
--   hub.Page   = the Skin page (call hub.Page:AddButton{...} for your own normal buttons)
------------------------------------------------------------------------
function Window:AddAvatarHub(o)
	o = o or {}
	local win = self
	local hub = setmetatable({
		win = win, target = LocalPlayer, intensity = 1, override = false, color = hexc("#30FF6A"),
		active = {}, order = {}, orig = setmetatable({}, { __mode = "k" }), autoReapply = true,
		state = { colors = {}, hide = {}, scale = {}, clothing = {}, acc = {} },
		_origScale = {}, _bk = {},
	}, AvatarHub)
	win.Avatar = hub
	hub.tab = win:_makeTab({ Title = o.Title or "Avatar", Icon = o.Icon or "shirt", Badge = o.Badge }, o.Hidden == true)
	hub.Tab = hub.tab
	hub:BindTarget()
	win.Maid:Add(function() hub:Destroy() end)

	local korbToggle, headToggle
	local function syncToggles()
		if korbToggle then korbToggle:Set(hub.state.korblox == true, true) end
		if headToggle then headToggle:Set(hub.state.hide.Head == true, true) end
	end

	-- SKIN PAGE -------------------------------------------------------
	local skin = hub.tab:AddSubTab({ Title = "Skin", Icon = "user" })
	hub.Page, hub.Skin = skin, skin

	-- 1) the big square box with YOUR skin (drag it to rotate)
	hub:_buildPreview(skin, o.PreviewSize or 240)

	-- 2) multi-select list with every effect, right under the box
	hub._effDD = skin:AddMultiDropdown({
		Title = #EFFECT_NAMES .. " Effects", Options = EFFECT_NAMES, Placeholder = "None selected", MaxRows = 8,
		OnToggle = function(name, on)
			if on then hub:AddEffect(name) else hub:RemoveEffect(name) end
		end,
	})

	-- 3) normal buttons / toggles
	local quick = skin:AddSection({ Title = "Quick Actions", Icon = "zap" })
	korbToggle = quick:AddToggle({ Title = "Korblox (one piece, removes shoe)", Shortcut = false, Callback = function(v) hub:SetKorblox(v) end })
	headToggle = quick:AddToggle({ Title = "Headless", Shortcut = false, Callback = function(v)
		hub:SetHidden("Head", v)
		hub:Dirty()
	end })
	quick:AddButton({ Title = "Random Effect", Icon = "dices", Callback = function()
		local n = EFFECT_NAMES[math.random(#EFFECT_NAMES)]
		if hub:AddEffect(n) then hub:Notify("RANDOM", n, "info") end
	end })
	quick:AddButton({ Title = "Clear Effects", Icon = "wind", Callback = function()
		hub:ClearEffects()
		hub:Notify("EFFECTS", "All effects removed.", "success")
	end })
	quick:AddButton({ Title = "Reset Everything", Icon = "trash-2", Style = "danger", Callback = function()
		hub:ResetAll()
		syncToggles()
		hub:Notify("RESET", "Avatar restored.", "success")
	end })

	local tune = skin:AddSection({ Title = "Effect Tuning", Icon = "sliders-horizontal" })
	tune:AddSlider({ Title = "Intensity", Min = 0.2, Max = 3, Step = 0.1, Default = 1, Callback = function(v)
		hub.intensity = v
		hub:RebuildEffects()
	end })
	tune:AddToggle({ Title = "Custom Color", Shortcut = false, Callback = function(v)
		hub.override = v
		hub:RebuildEffects()
	end })
	tune:AddColorPresets({ Title = "Effect Color", Default = "#30FF6A", Callback = function(c)
		hub.color = c
		if hub.override then hub:RebuildEffects() end
	end })

	local tsec = skin:AddSection({ Title = "Target", Icon = "crosshair", Collapsed = true })
	local function playerOptions()
		local t = {}
		for _, p in ipairs(Players:GetPlayers()) do table.insert(t, p.Name) end
		return t
	end
	local targetDD = tsec:AddDropdown({
		Title = "Player", Options = playerOptions(), Default = LocalPlayer.Name,
		Callback = function(name)
			local p = Players:FindFirstChild(name)
			if p then hub:SetTarget(p) end
		end,
	})
	local function refreshPlayers() pcall(function() targetDD:SetOptions(playerOptions(), true) end) end
	hub._pc1 = Players.PlayerAdded:Connect(refreshPlayers)
	hub._pc2 = Players.PlayerRemoving:Connect(function(p)
		task.defer(refreshPlayers)
		if p == hub.target then
			hub.target = LocalPlayer
			hub:BindTarget()
			hub:Dirty()
		end
	end)
	tsec:AddLabel("Everything here is visual and local: other players are styled on YOUR screen only.")
	tsec:AddToggle({ Title = "Re-apply on respawn", Shortcut = false, Default = true, Callback = function(v) hub.autoReapply = v end })

	-- BODY -----------------------------------------------------------
	local body = hub.tab:AddSubTab({ Title = "Body", Icon = "person-standing" })
	local pk = body:AddSection({ Title = "Body Packages", Icon = "package" })
	local PACKAGES = {
		["Korblox Deathspeaker"] = function() hub.state.korblox = true end,
		["Headless Horseman"] = function() hub.state.hide.Head = true end,
		["Korblox + Headless"] = function() hub.state.korblox = true hub.state.hide.Head = true end,
		["Robot"] = function() hub.state.material = Enum.Material.Metal hub.state.colors.All = hexc("#9CA3AF") end,
		["Skeleton"] = function() hub.state.material = Enum.Material.Slate hub.state.colors.All = hexc("#F5F5DC") end,
		["Shadow Man"] = function() hub.state.material = Enum.Material.SmoothPlastic hub.state.colors.All = hexc("#050505") end,
		["Golden Statue"] = function() hub.state.material = Enum.Material.Metal hub.state.colors.All = hexc("#FFD700") end,
	}
	local pkNames = { "Korblox Deathspeaker", "Headless Horseman", "Korblox + Headless", "Robot", "Skeleton", "Shadow Man", "Golden Statue" }
	local pkChoice = pkNames[1]
	pk:AddDropdown({ Title = "Package", Options = pkNames, Default = pkChoice, Callback = function(v) pkChoice = v end })
	pk:AddButton({ Title = "Apply Package", Icon = "check", Style = "primary", Callback = function()
		local fn = PACKAGES[pkChoice]
		if fn then
			fn()
			hub:ApplyBodyState()
			hub:RebuildEffects()
			syncToggles()
			hub:Notify("PACKAGE", pkChoice .. " applied.", "success")
		end
	end })
	pk:AddButton({ Title = "Remove Packages", Icon = "x", Callback = function() hub:ResetBody() syncToggles() end })

	local limbs = body:AddSection({ Title = "Limbs (hide / show)", Icon = "hand" })
	for _, g in ipairs({ "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }) do
		limbs:AddToggle({ Title = "Hide " .. g, Callback = function(v) hub:SetHidden(g, v) end })
	end

	local skin = body:AddSection({ Title = "Skin Color & Material", Icon = "palette" })
	local colorGroup = "All"
	skin:AddDropdown({ Title = "Body Part", Options = { "All", "Head", "Torso", "Arms", "Legs" }, Default = "All", Callback = function(v) colorGroup = v end })
	skin:AddColorPresets({ Title = "Color", Callback = function(c)
		hub.state.colors[colorGroup] = c
		hub:ApplyBodyState()
	end })
	skin:AddDropdown({
		Title = "Material", Options = { "Plastic", "SmoothPlastic", "Neon", "Glass", "Metal", "Marble", "Slate", "Ice", "Wood", "Foil" }, Default = "Plastic",
		Callback = function(v)
			local ok, mat = pcall(function() return Enum.Material[v] end)
			if ok and mat then
				hub.state.material = mat
				hub:ApplyBodyState()
			end
		end,
	})

	local shape = body:AddSection({ Title = "Body Shape (R15)", Icon = "ruler" })
	local function scaleSlider(title, valueName)
		shape:AddSlider({ Title = title, Min = 0.5, Max = 2, Step = 0.05, Default = 1, Callback = function(v)
			hub.state.scale[valueName] = v
			hub:ApplyShapeState()
		end })
	end
	scaleSlider("Height", "BodyHeightScale")
	scaleSlider("Width", "BodyWidthScale")
	scaleSlider("Depth", "BodyDepthScale")
	scaleSlider("Head Size", "HeadScale")

	-- STYLE (clothing + face) ---------------------------------------
	local style = hub.tab:AddSubTab({ Title = "Style", Icon = "shirt" })
	local cl = style:AddSection({ Title = "Clothing", Icon = "shirt" })
	cl:AddLabel("Paste a catalog asset ID (or link). Leave empty to remove.")
	for _, k in ipairs({ { "Shirt", "Shirt ID" }, { "Pants", "Pants ID" }, { "Graphic", "T-Shirt ID" } }) do
		cl:AddInput({ Title = k[2], Placeholder = "e.g. 144076358", Callback = function(text)
			task.spawn(function()
				if hub:SetClothing(k[1], text) then hub:Notify("CLOTHING", k[2] .. " updated.", "success") end
			end)
		end })
	end
	local fc = style:AddSection({ Title = "Face & Expressions", Icon = "smile" })
	fc:AddInput({ Title = "Face Decal ID", Placeholder = "e.g. 144075659", Callback = function(text) hub:SetFace(text) end })
	fc:AddDropdown({ Title = "Preset", Options = { "Smile (classic)" }, Default = "Smile (classic)", Callback = function() hub:SetFace("144075659") end })
	fc:AddToggle({ Title = "Hide Face", Callback = function(v)
		local char = hub:Char()
		local head = char and char:FindFirstChild("Head")
		if not head then return end
		for _, d in ipairs(head:GetChildren()) do
			if d:IsA("Decal") then
				hub:Capture(d)
				d.Transparency = v and 1 or (hub.orig[d] and hub.orig[d].Transparency or 0)
			end
		end
	end })

	-- GEAR (accessories) --------------------------------------------
	local gear = hub.tab:AddSubTab({ Title = "Gear", Icon = "glasses" })
	local ac = gear:AddSection({ Title = "Accessories", Icon = "glasses" })
	ac:AddLabel("One slot each: hair, hats, face, neck, shoulders, front, back, waist and shoes.")
	for _, slot in ipairs(ACC_SLOTS) do
		ac:AddInput({ Title = slot, Placeholder = "asset ID", Callback = function(text)
			task.spawn(function()
				if hub:SetAccessory(slot, text) then hub:Notify("GEAR", slot .. " updated.", "success") end
			end)
		end })
	end
	ac:AddButton({ Title = "Remove All Accessories", Icon = "scissors", Style = "danger", Callback = function()
		hub:RemoveAllAccessories()
		hub:Notify("GEAR", "All accessories removed.", "success")
	end })

	return hub
end

------------------------------------------------------------------------
-- ✦ SYSTEMS 13 → 32  (20 additional systems)
--   13 Black Theme Gallery      23 Panic Key
--   14 Command Palette          24 Camera Toolkit
--   15 Notification History     25 Lighting & Time of Day
--   16 Console Log Viewer       26 Post-FX Studio
--   17 Session Stats            27 Crosshair Overlay
--   18 HUD Overlay              28 Cinematic Mode
--   19 Auto-Save / Auto-Load    29 Tooltips
--   20 Profile Slots            30 Timers (stopwatch + countdown)
--   21 Sound Manager            31 Notes (saved with config)
--   22 Motion & Contrast        32 Server Info & Player Watch
--   Everything is client-side and local. Disable with CreateWindow{ Systems = false }.
------------------------------------------------------------------------
local function installExtraSystems()
	local Lighting = game:GetService("Lighting")
	local StarterGui = game:GetService("StarterGui")
	local LogService = game:GetService("LogService")
	local Stats = game:GetService("Stats")
	local TeleportService = game:GetService("TeleportService")
	local Workspace = game:GetService("Workspace")

	------------------------------------------------------------------
	-- shared helpers
	------------------------------------------------------------------
	local function clip(text)
		pcall(function()
			local fn = setclipboard or toclipboard or (syn and syn.write_clipboard)
			if fn then fn(text) end
		end)
	end
	local function myChar() return LocalPlayer and LocalPlayer.Character end
	local function myHum()
		local c = myChar()
		return c and c:FindFirstChildOfClass("Humanoid")
	end
	local function myRoot()
		local c = myChar()
		return c and c:FindFirstChild("HumanoidRootPart")
	end
	local function fmtTime(s)
		s = math.max(0, math.floor(s))
		return string.format("%02d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
	end
	local function getPing()
		local ok, p = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
		if not ok then ok, p = pcall(function() return LocalPlayer:GetNetworkPing() * 1000 end) end
		return ok and p or nil
	end
	local function metaPath(win) return win.ConfigFolder .. "/_meta_autoload.txt" end
	local function metaRead(win)
		local v = false
		pcall(function()
			if readfile and isfile and isfile(metaPath(win)) then v = readfile(metaPath(win)) == "1" end
		end)
		return v
	end
	local function metaWrite(win, on)
		pcall(function()
			if writefile then
				if makefolder and isfolder and not isfolder(win.ConfigFolder) then makefolder(win.ConfigFolder) end
				writefile(metaPath(win), on and "1" or "0")
			end
		end)
	end
	local function presetExists(win, name)
		for _, n in ipairs(win:ListPresets()) do
			if n == name then return true end
		end
		return false
	end

	------------------------------------------------------------------
	-- [13] BLACK THEME GALLERY
	------------------------------------------------------------------
	local THEME_NAMES = { "Black", "Black Red", "Black Blue", "Black Purple", "Black Gold", "Black White", "Tactical", "Desert", "Stealth" }

	function Window:SetThemeByName(name)
		local key = (tostring(name):gsub("%s", ""))
		if Library.Themes[key] then
			self:SetTheme(Library.Themes[key])
			return true
		end
		return false
	end

	function Window:SetGlow(on)
		self._glowOn = on ~= false
		for _, e in ipairs(self._glows) do
			local st = e.g.Parent
			if st and st:IsA("UIStroke") then st.Enabled = self._glowOn end
		end
	end

	function Window:SetGlowSpeed(mul)
		mul = math.clamp(tonumber(mul) or 1, 0, 5)
		self._glowMul = mul
		for _, e in ipairs(self._glows) do
			e.base = e.base or e.speed
			e.speed = e.base * mul
		end
	end

	------------------------------------------------------------------
	-- [21] SOUND MANAGER   [22] MOTION & CONTRAST   (hooks)
	------------------------------------------------------------------
	local origPlay = Window._play
	function Window:_play(...)
		if self._muted or self._uiMuted then return end
		return origPlay(self, ...)
	end

	function Window:SetUiVolume(v)
		self._uiVolume = math.clamp(tonumber(v) or 1, 0, 1)
		if self._sndClick then self._sndClick.Volume = 0.7 * self._uiVolume end
	end
	function Window:SetUiMuted(m) self._uiMuted = m == true end
	function Window:SetUiPitch(p)
		if self._sndClick then pcall(function() self._sndClick.PlaybackSpeed = math.clamp(tonumber(p) or 1, 0.4, 2.5) end) end
	end
	function Window:SetClickSound(id)
		id = tostring(id or ""):gsub("%D", "")
		if self._sndClick then
			self._sndClick.SoundId = id ~= "" and ("rbxassetid://" .. id) or SND_OPEN
		end
	end

	function Window:SetMotion(mult)
		self._motion = math.clamp(tonumber(mult) or 1, 0, 3)
	end

	function Window:SetHighContrast(on)
		if on then
			if not self._contrastSaved then
				self._contrastSaved = { Text = self.Theme.Text, TextDim = self.Theme.TextDim }
			end
			self:SetTheme({ Text = Color3.new(1, 1, 1), TextDim = Color3.fromRGB(205, 205, 205) })
		elseif self._contrastSaved then
			self:SetTheme(self._contrastSaved)
			self._contrastSaved = nil
		end
	end

	------------------------------------------------------------------
	-- [15] NOTIFICATION HISTORY  (wraps Window:Notify)
	------------------------------------------------------------------
	local origNotify = Window.Notify
	function Window:Notify(o)
		local t = type(o) == "string" and { Content = o } or o or {}
		self._notifLog = self._notifLog or {}
		table.insert(self._notifLog, 1, {
			time = os.date("%H:%M:%S"), title = tostring(t.Title or "NOTICE"),
			content = tostring(t.Content or ""), kind = tostring(t.Type or "info"),
		})
		if #self._notifLog > 60 then table.remove(self._notifLog) end
		if self._dnd then return end
		return origNotify(self, o)
	end

	local function historyText(win)
		local log = win._notifLog or {}
		if #log == 0 then return "No notifications yet." end
		local out = {}
		for i = 1, math.min(10, #log) do
			local n = log[i]
			out[#out + 1] = string.format("[%s] %s%s", n.time, n.title, n.content ~= "" and (" - " .. n.content) or "")
		end
		return table.concat(out, "\n")
	end

	------------------------------------------------------------------
	-- [16] CONSOLE LOG VIEWER
	------------------------------------------------------------------
	function Window:_startConsole()
		self._console = {}
		self.Maid:Add(LogService.MessageOut:Connect(function(msg, mtype)
			local kind = "OUT"
			if mtype == Enum.MessageType.MessageError then kind = "ERR"
			elseif mtype == Enum.MessageType.MessageWarning then kind = "WARN"
			elseif mtype == Enum.MessageType.MessageInfo then kind = "INFO" end
			table.insert(self._console, { t = os.date("%H:%M:%S"), k = kind, m = tostring(msg) })
			if #self._console > 200 then table.remove(self._console, 1) end
		end))
	end

	local function consoleText(win, filter)
		local out, n = {}, 0
		local log = win._console or {}
		for i = #log, 1, -1 do
			local e = log[i]
			if filter == "All" or e.k == filter then
				local m = e.m
				if #m > 140 then m = m:sub(1, 137) .. "..." end
				table.insert(out, 1, string.format("[%s] %s %s", e.t, e.k, m))
				n = n + 1
				if n >= 14 then break end
			end
		end
		if #out == 0 then return "(empty)" end
		return table.concat(out, "\n")
	end

	------------------------------------------------------------------
	-- [17] SESSION STATS
	------------------------------------------------------------------
	function Window:_startSession()
		self._t0 = os.clock()
		self._dts = {}
		self._fpsNow = 0
		local acc, n = 0, 0
		self.Maid:Add(RunService.RenderStepped:Connect(function(dt)
			local d = self._dts
			d[#d + 1] = dt
			if #d > 600 then table.remove(d, 1) end
			acc, n = acc + dt, n + 1
			if acc >= 0.25 then
				self._fpsNow = n / acc
				acc, n = 0, 0
			end
		end))
	end

	function Window:GetSessionStats()
		local d = self._dts or {}
		local sum, worst = 0, 0
		for _, v in ipairs(d) do
			sum = sum + v
			if v > worst then worst = v end
		end
		local avg = #d > 0 and (#d / sum) or 0
		local low = 0
		if #d > 10 then
			local c = table.clone(d)
			table.sort(c)
			local idx = math.max(1, math.floor(#c * 0.99))
			low = 1 / c[idx]
		end
		local mem
		pcall(function() mem = Stats:GetTotalMemoryUsageMb() end)
		return {
			Playtime = os.clock() - (self._t0 or os.clock()),
			FpsNow = self._fpsNow or 0, FpsAvg = avg, FpsMin = worst > 0 and (1 / worst) or 0, Fps1Low = low,
			Ping = getPing(), Memory = mem, Players = #Players:GetPlayers(),
		}
	end

	local function sessionText(win)
		local s = win:GetSessionStats()
		return string.format(
			"Playtime  %s\nFPS now %d  |  avg %d  |  min %d  |  1%% low %d\nPing  %s  |  Memory  %s\nPlayers  %d / %d",
			fmtTime(s.Playtime), s.FpsNow, s.FpsAvg, s.FpsMin, s.Fps1Low,
			s.Ping and (math.floor(s.Ping + 0.5) .. " ms") or "--",
			s.Memory and (math.floor(s.Memory) .. " MB") or "--",
			s.Players, Players.MaxPlayers
		)
	end

	------------------------------------------------------------------
	-- [18] HUD OVERLAY (draggable, stays visible while the window is hidden)
	------------------------------------------------------------------
	function Window:_buildHud()
		self._hudFields = { clock = true, fps = true, ping = true, health = false, speed = false, pos = false }
		local hud = new("Frame", {
			Name = "Hud", Position = UDim2.new(0, 14, 0.4, 0), Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY,
			BorderSizePixel = 0, BackgroundTransparency = 0.25, Active = true, Visible = false, ZIndex = 120, Parent = self.Gui,
		})
		corner(hud, 8)
		self:Paint(hud, { BackgroundColor3 = "Background" })
		self:GlowStroke(stroke(hud, Color3.new(1, 1, 1), 1.5), 55)
		padding(hud, 10, 7, 12, 7)
		list(hud, 2)
		local scale = new("UIScale", { Scale = math.max(self._dpi, 0.7), Parent = hud })
		local labels = {}
		for i, key in ipairs({ "clock", "fps", "ping", "health", "speed", "pos" }) do
			local l = self:Text(hud, "", 13, "Text", Enum.Font.Code, {
				Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, TextTruncate = Enum.TextTruncate.None,
				LayoutOrder = i, ZIndex = 121,
			})
			labels[key] = l
		end
		self._hud, self._hudLabels = hud, labels

		hud.InputBegan:Connect(function(input)
			if not isPointer(input) then return end
			local start, startPos = Vector2.new(input.Position.X, input.Position.Y), hud.Position
			trackDrag(self, function(p)
				local d = p - start
				hud.Position = startPos + UDim2.fromOffset(d.X, d.Y)
				clampToScreen(self.Gui, hud, scale.Scale)
			end, nil, input)
		end)

		local accum = 0
		self.Maid:Add(RunService.Heartbeat:Connect(function(dt)
			if not hud.Visible then return end
			accum = accum + dt
			if accum < 0.25 then return end
			accum = 0
			local f = self._hudFields
			local h, root = myHum(), myRoot()
			labels.clock.Visible = f.clock
			labels.clock.Text = "TIME   " .. os.date("%H:%M:%S")
			labels.fps.Visible = f.fps
			labels.fps.Text = "FPS    " .. math.floor((self._fpsNow or 0) + 0.5)
			labels.ping.Visible = f.ping
			local p = getPing()
			labels.ping.Text = "PING   " .. (p and (math.floor(p + 0.5) .. " ms") or "--")
			labels.health.Visible = f.health
			labels.health.Text = "HP     " .. (h and (math.floor(h.Health) .. "/" .. math.floor(h.MaxHealth)) or "--")
			labels.speed.Visible = f.speed
			labels.speed.Text = "SPEED  " .. (root and math.floor(root.AssemblyLinearVelocity.Magnitude + 0.5) or "--")
			labels.pos.Visible = f.pos
			labels.pos.Text = root and string.format("POS    %d, %d, %d", root.Position.X, root.Position.Y, root.Position.Z) or "POS    --"
		end))
	end

	function Window:SetHud(on)
		if self._hud then self._hud.Visible = on == true end
	end
	function Window:SetHudField(key, on)
		if self._hudFields then self._hudFields[key] = on == true end
	end

	------------------------------------------------------------------
	-- [19] AUTO-SAVE / AUTO-LOAD
	------------------------------------------------------------------
	function Window:SetAutoSave(on, interval)
		self._autoSave = on == true
		self._autoInterval = interval or self._autoInterval or 60
		if self._autoSave and not self._autoThread then
			self._autoThread = task.spawn(function()
				local last = os.clock()
				while self._autoSave and not self._destroyed do
					task.wait(1)
					if os.clock() - last >= self._autoInterval then
						last = os.clock()
						self:SavePreset("autosave")
					end
				end
				self._autoThread = nil
			end)
		end
	end

	------------------------------------------------------------------
	-- [23] PANIC KEY
	------------------------------------------------------------------
	function Window:Panic()
		if self._destroyed then return end
		if self._panicDestroy then
			self:Destroy()
			return
		end
		self._panicOn = not self._panicOn
		self.Gui.Enabled = not self._panicOn
		self._muted = self._panicOn
		if self._panicOn then
			if self._visible then self:Hide(nil, true) end
			if self.ClosePalette then self:ClosePalette() end
		end
	end

	------------------------------------------------------------------
	-- [24] CAMERA TOOLKIT
	------------------------------------------------------------------
	function Window:SetFov(v, lock)
		local cam = Workspace.CurrentCamera
		v = math.clamp(tonumber(v) or 70, 20, 120)
		if cam then cam.FieldOfView = v end
		self._fovLock = lock and v or nil
	end

	function Window:SetZoomLimits(minZ, maxZ)
		pcall(function()
			if minZ then LocalPlayer.CameraMinZoomDistance = math.clamp(minZ, 0.5, 400) end
			if maxZ then LocalPlayer.CameraMaxZoomDistance = math.clamp(maxZ, 5, 2000) end
		end)
	end

	function Window:Spectate(plr)
		local cam = Workspace.CurrentCamera
		if not cam then return false end
		if not plr then
			local h = myHum()
			if h then cam.CameraSubject = h end
			self._spectating = nil
			return true
		end
		local c = plr.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h then
			cam.CameraSubject = h
			self._spectating = plr
			return true
		end
		return false
	end

	------------------------------------------------------------------
	-- [25] LIGHTING & TIME OF DAY
	------------------------------------------------------------------
	local LIGHT_PROPS = { "Brightness", "ClockTime", "Ambient", "OutdoorAmbient", "FogColor", "FogEnd", "FogStart", "GlobalShadows", "ExposureCompensation" }
	local LIGHT_PRESETS = {
		Day = { ClockTime = 14, Brightness = 2, Ambient = Color3.fromRGB(70, 70, 70), OutdoorAmbient = Color3.fromRGB(140, 140, 140), FogColor = Color3.fromRGB(192, 210, 230), FogEnd = 100000, FogStart = 0 },
		Sunset = { ClockTime = 18.3, Brightness = 2, Ambient = Color3.fromRGB(110, 70, 60), OutdoorAmbient = Color3.fromRGB(190, 120, 90), FogColor = Color3.fromRGB(230, 140, 100), FogEnd = 8000, FogStart = 0 },
		Night = { ClockTime = 0, Brightness = 1, Ambient = Color3.fromRGB(20, 25, 45), OutdoorAmbient = Color3.fromRGB(30, 35, 60), FogColor = Color3.fromRGB(10, 12, 25), FogEnd = 6000, FogStart = 0 },
		Foggy = { ClockTime = 12, Brightness = 1.5, Ambient = Color3.fromRGB(130, 130, 135), OutdoorAmbient = Color3.fromRGB(150, 150, 155), FogColor = Color3.fromRGB(190, 190, 195), FogEnd = 250, FogStart = 0 },
		Neon = { ClockTime = 0, Brightness = 2, Ambient = Color3.fromRGB(40, 0, 80), OutdoorAmbient = Color3.fromRGB(80, 0, 120), FogColor = Color3.fromRGB(30, 0, 60), FogEnd = 3000, FogStart = 0 },
		Bright = { ClockTime = 12, Brightness = 4, Ambient = Color3.fromRGB(180, 180, 180), OutdoorAmbient = Color3.fromRGB(200, 200, 200), FogEnd = 100000, FogStart = 0, GlobalShadows = false },
	}
	local LIGHT_NAMES = { "Day", "Sunset", "Night", "Foggy", "Neon", "Bright" }

	function Window:_lightSnapshot()
		if self._lightOrig then return end
		self._lightOrig = {}
		for _, p in ipairs(LIGHT_PROPS) do
			pcall(function() self._lightOrig[p] = Lighting[p] end)
		end
	end

	function Window:SetLightingPreset(name)
		local preset = LIGHT_PRESETS[name]
		if not preset then return false end
		self:_lightSnapshot()
		for k, v in pairs(preset) do pcall(function() Lighting[k] = v end) end
		return true
	end

	function Window:SetLight(prop, value)
		self:_lightSnapshot()
		pcall(function() Lighting[prop] = value end)
	end

	function Window:ResetLighting()
		if not self._lightOrig then return end
		for k, v in pairs(self._lightOrig) do pcall(function() Lighting[k] = v end) end
		self._lightOrig = nil
	end

	------------------------------------------------------------------
	-- [26] POST-FX STUDIO
	------------------------------------------------------------------
	local FX_CLASS = { cc = "ColorCorrectionEffect", bloom = "BloomEffect", blur = "BlurEffect", sun = "SunRaysEffect", dof = "DepthOfFieldEffect" }
	local FX_PRESETS = {
		Cinematic = { cc = { Saturation = -0.1, Contrast = 0.15, TintColor = Color3.fromRGB(255, 235, 215) }, bloom = { Intensity = 0.4, Size = 24, Threshold = 1 } },
		Vivid = { cc = { Saturation = 0.6, Contrast = 0.1, TintColor = Color3.new(1, 1, 1) }, bloom = { Intensity = 0.6, Size = 20, Threshold = 1 } },
		Noir = { cc = { Saturation = -1, Contrast = 0.2, TintColor = Color3.new(1, 1, 1) } },
		Dreamy = { cc = { Saturation = 0.2, Contrast = -0.05, TintColor = Color3.fromRGB(255, 240, 250) }, bloom = { Intensity = 1.5, Size = 40, Threshold = 0.8 }, blur = { Size = 4 } },
	}
	local FX_PRESET_NAMES = { "Cinematic", "Vivid", "Noir", "Dreamy", "Off" }

	function Window:_fx(key)
		self._fxInst = self._fxInst or {}
		local inst = self._fxInst[key]
		if inst and inst.Parent then return inst end
		inst = Instance.new(FX_CLASS[key])
		inst.Name = "TUI_" .. key
		inst.Enabled = false
		inst.Parent = Lighting
		self._fxInst[key] = inst
		self.Maid:Add(inst)
		return inst
	end

	function Window:SetFx(key, prop, value)
		local inst = self:_fx(key)
		pcall(function() inst[prop] = value end)
	end

	function Window:SetFxPreset(name)
		for key in pairs(FX_CLASS) do self:_fx(key).Enabled = false end
		local p = FX_PRESETS[name]
		if not p then return true end
		for key, props in pairs(p) do
			local inst = self:_fx(key)
			for k, v in pairs(props) do pcall(function() inst[k] = v end) end
			inst.Enabled = true
		end
		return true
	end

	------------------------------------------------------------------
	-- [27] CROSSHAIR OVERLAY
	------------------------------------------------------------------
	function Window:_buildCrosshair()
		local cfg = { enabled = false, style = "Cross", size = 10, thick = 2, gap = 4, alpha = 1, outline = true, color = Color3.fromRGB(48, 255, 106) }
		self._xh = cfg
		local holder = new("Frame", {
			Name = "Crosshair", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(0, 0), Visible = false, ZIndex = 110, Active = false, Parent = self.Gui,
		})
		local parts = {}
		local function mk(name)
			local f = new("Frame", { Name = name, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 111, Active = false, Parent = holder })
			local s = stroke(f, Color3.new(0, 0, 0), 1, 0)
			parts[name] = { f = f, s = s }
		end
		for _, n in ipairs({ "top", "bottom", "left", "right", "dot" }) do mk(n) end
		local ring = new("Frame", { Name = "ring", BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 111, Active = false, Parent = holder })
		corner(ring, UDim.new(1, 0))
		local ringStroke = stroke(ring, cfg.color, 2, 0)

		local function update()
			holder.Visible = cfg.enabled
			local arms = cfg.style == "Cross" or cfg.style == "Cross + Dot"
			local g, L, T = cfg.gap, cfg.size, cfg.thick
			local function arm(p, x, y, w, h)
				p.f.Visible = arms
				p.f.Position = UDim2.fromOffset(x, y)
				p.f.Size = UDim2.fromOffset(w, h)
			end
			arm(parts.top, 0, -(g + L / 2), T, L)
			arm(parts.bottom, 0, g + L / 2, T, L)
			arm(parts.left, -(g + L / 2), 0, L, T)
			arm(parts.right, g + L / 2, 0, L, T)
			parts.dot.f.Visible = cfg.style == "Dot" or cfg.style == "Cross + Dot"
			parts.dot.f.Size = UDim2.fromOffset(T + 2, T + 2)
			parts.dot.f.Position = UDim2.fromOffset(0, 0)
			for _, p in pairs(parts) do
				p.f.BackgroundColor3 = cfg.color
				p.f.BackgroundTransparency = 1 - cfg.alpha
				p.s.Enabled = cfg.outline
				p.s.Transparency = 1 - cfg.alpha
			end
			ring.Visible = cfg.style == "Circle"
			ring.Size = UDim2.fromOffset(L * 2, L * 2)
			ringStroke.Color = cfg.color
			ringStroke.Thickness = T
			ringStroke.Transparency = 1 - cfg.alpha
		end
		self._xhUpdate = update
		update()
	end

	function Window:SetCrosshair(key, value)
		if not self._xh then return end
		self._xh[key] = value
		self._xhUpdate()
	end

	------------------------------------------------------------------
	-- [28] CINEMATIC MODE
	------------------------------------------------------------------
	local CORE_TYPES = { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Chat, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu }

	function Window:_buildCinematic()
		local cin = { on = false, bar = 0.1, vig = 0.5, hideRoblox = true, hideWindow = true }
		self._cin = cin
		local function bar(name, anchorY)
			return new("Frame", {
				Name = name, BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, anchorY),
				Position = UDim2.fromScale(0, anchorY), Size = UDim2.fromScale(1, 0), ZIndex = 100, Active = false, Parent = self.Gui,
			})
		end
		cin.top, cin.bottom = bar("BarTop", 0), bar("BarBottom", 1)
		cin.vigFrames = {}
		local function vig(name, pos, size, rot, anchor)
			local f = new("Frame", {
				Name = name, BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Position = pos, Size = size, AnchorPoint = anchor,
				BackgroundTransparency = 1, Visible = false, ZIndex = 99, Active = false, Parent = self.Gui,
			})
			new("UIGradient", { Transparency = NumberSequence.new(0, 1), Rotation = rot, Parent = f })
			table.insert(cin.vigFrames, f)
		end
		vig("VigTop", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.22), 90, Vector2.new(0, 0))
		vig("VigBottom", UDim2.fromScale(0, 1), UDim2.fromScale(1, 0.22), 270, Vector2.new(0, 1))
		vig("VigLeft", UDim2.fromScale(0, 0), UDim2.fromScale(0.16, 1), 0, Vector2.new(0, 0))
		vig("VigRight", UDim2.fromScale(1, 0), UDim2.fromScale(0.16, 1), 180, Vector2.new(1, 0))
		cin.saved = {}
	end

	function Window:_cinApply()
		local cin = self._cin
		if not cin then return end
		local h = cin.on and cin.bar or 0
		self:Tween(cin.top, 0.5, { Size = UDim2.fromScale(1, h) })
		self:Tween(cin.bottom, 0.5, { Size = UDim2.fromScale(1, h) })
		for _, f in ipairs(cin.vigFrames) do
			f.Visible = cin.on
			f.BackgroundTransparency = 1 - (cin.on and cin.vig or 0)
		end
	end

	function Window:SetCinematic(on)
		local cin = self._cin
		if not cin then return end
		on = on == true
		if on == cin.on then return end
		cin.on = on
		if on then
			if cin.hideWindow and self._visible then self:Hide(nil, true) end
			if cin.hideRoblox then
				for _, t in ipairs(CORE_TYPES) do
					pcall(function()
						cin.saved[t] = StarterGui:GetCoreGuiEnabled(t)
						StarterGui:SetCoreGuiEnabled(t, false)
					end)
				end
				cin.rbxHidden = true
			end
		else
			if cin.rbxHidden then
				for t, v in pairs(cin.saved) do pcall(function() StarterGui:SetCoreGuiEnabled(t, v) end) end
				cin.saved, cin.rbxHidden = {}, nil
			end
		end
		self:_cinApply()
	end

	------------------------------------------------------------------
	-- [29] TOOLTIPS
	------------------------------------------------------------------
	function Window:_buildTooltip()
		local tip = new("Frame", {
			Name = "Tooltip", Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, BorderSizePixel = 0,
			Visible = false, ZIndex = 300, Active = false, Parent = self.Gui,
		})
		corner(tip, 6)
		self:Paint(tip, { BackgroundColor3 = "Card" })
		local st = stroke(tip, self.Theme.Border, 1)
		self:Paint(st, { Color = "Border" })
		padding(tip, 9, 5, 9, 5)
		local sc = new("UIScale", { Scale = math.max(self._dpi, 0.7), Parent = tip })
		local lbl = self:Text(tip, "", 12, "Text", Enum.Font.GothamMedium, {
			Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, TextTruncate = Enum.TextTruncate.None, ZIndex = 301,
		})
		self._tip, self._tipLabel = tip, lbl
		self._tipsOn = true
		self.Maid:Add(RunService.RenderStepped:Connect(function()
			local target = self._tipTarget
			if self._tipsOn and target and target.Parent and os.clock() - (self._tipSince or 0) > 0.45 then
				lbl.Text = self._tipText or ""
				local m = UserInputService:GetMouseLocation()
				local vp = self.Gui.AbsoluteSize
				local w, h = tip.AbsoluteSize.X, tip.AbsoluteSize.Y
				local x = math.clamp(m.X + 14, 4, math.max(4, vp.X - w - 4))
				local y = math.clamp(m.Y + 18, 4, math.max(4, vp.Y - h - 4))
				tip.Position = UDim2.fromOffset(x, y)
				tip.Visible = true
			else
				tip.Visible = false
			end
		end))
		self._tipScale = sc
	end

	function Window:SetTooltip(inst, text)
		if not inst or not self._tip then return end
		inst.MouseEnter:Connect(function()
			self._tipTarget, self._tipText, self._tipSince = inst, text, os.clock()
		end)
		inst.MouseLeave:Connect(function()
			if self._tipTarget == inst then self._tipTarget = nil end
		end)
	end

	function Window:SetTooltipsEnabled(on) self._tipsOn = on == true end

	------------------------------------------------------------------
	-- [14] COMMAND PALETTE
	------------------------------------------------------------------
	function Window:RegisterCommand(name, fn, hint)
		self._commands = self._commands or {}
		for _, c in ipairs(self._commands) do
			if c.name == name then
				c.fn, c.hint = fn, hint or c.hint
				return
			end
		end
		table.insert(self._commands, { name = name, fn = fn, hint = hint or "" })
	end

	function Window:_commandList()
		local out = {}
		for _, c in ipairs(self._commands or {}) do table.insert(out, c) end
		for _, e in ipairs(self._shortcuts or {}) do
			local api = e.api
			if e.kind == "button" then
				table.insert(out, { name = e.title, hint = "button", fn = function() api:Press() end })
			elseif e.kind == "toggle" then
				table.insert(out, { name = e.title, hint = "toggle", fn = function() api:Toggle() end })
			end
		end
		return out
	end

	function Window:_buildPalette()
		local MAXR = 8
		local pal = new("Frame", {
			Name = "Palette", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(420, 48),
			BorderSizePixel = 0, Visible = false, ZIndex = 200, Parent = self.Gui,
		})
		corner(pal, 10)
		self:Paint(pal, { BackgroundColor3 = "Background" })
		self:GlowStroke(stroke(pal, Color3.new(1, 1, 1), 1.5), 60)
		new("UIScale", { Scale = math.max(self._dpi, 0.7), Parent = pal })
		local box = new("TextBox", {
			BackgroundTransparency = 1, Text = "", PlaceholderText = "Type a command...", ClearTextOnFocus = false, Font = Enum.Font.GothamMedium,
			TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 0, 48),
			ZIndex = 201, Parent = pal,
		})
		self:Paint(box, { TextColor3 = "Text", PlaceholderColor3 = "TextDim" })
		local results = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 1, -48), ZIndex = 201, Parent = pal })
		list(results, 2)
		padding(results, 8, 0, 8, 8)

		local rows, shown, sel = {}, {}, 1
		local hover = false
		pal.MouseEnter:Connect(function() hover = true end)
		pal.MouseLeave:Connect(function() hover = false end)

		local function paintSel()
			for i, r in ipairs(rows) do
				r.btn.BackgroundColor3 = (i == sel) and self.Theme.CardHover or self.Theme.Card
			end
		end
		local function run(i)
			local c = shown[i]
			if not c then return end
			self:ClosePalette()
			task.spawn(safe, c.fn)
		end
		for i = 1, MAXR do
			local b = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 28), BorderSizePixel = 0, Visible = false, LayoutOrder = i, ZIndex = 202, Parent = results })
			corner(b, 6)
			self:Paint(b, { BackgroundColor3 = "Card" })
			local nameL = self:Text(b, "", 13, "Text", Enum.Font.GothamMedium, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.7, -10, 1, 0), ZIndex = 203 })
			local hintL = self:Text(b, "", 11, "TextDim", Enum.Font.Code, {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0.3, 0, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 203,
			})
			rows[i] = { btn = b, name = nameL, hint = hintL }
			b.MouseButton1Click:Connect(function() run(i) end)
			b.MouseEnter:Connect(function() sel = i paintSel() end)
		end

		local function score(name, q)
			if q == "" then return 1 end
			local n = name:lower()
			if n:sub(1, #q) == q then return 100 end
			if n:find(q, 1, true) then return 50 end
			local idx = 1
			for ch in q:gmatch(".") do
				local f = n:find(ch, idx, true)
				if not f then return 0 end
				idx = f + 1
			end
			return 10
		end
		local function refresh()
			local q = (box.Text:lower():gsub("^%s+", ""))
			local scored = {}
			for _, c in ipairs(self:_commandList()) do
				local s = score(c.name, q)
				if s > 0 then table.insert(scored, { c = c, s = s }) end
			end
			table.sort(scored, function(a, b)
				if a.s ~= b.s then return a.s > b.s end
				return a.c.name < b.c.name
			end)
			shown = {}
			for i = 1, MAXR do
				local r, item = rows[i], scored[i]
				if item then
					shown[i] = item.c
					r.btn.Visible = true
					r.name.Text = item.c.name
					r.hint.Text = item.c.hint or ""
				else
					r.btn.Visible = false
				end
			end
			sel = math.clamp(sel, 1, math.max(1, #shown))
			paintSel()
			local n = math.min(#scored, MAXR)
			pal.Size = UDim2.fromOffset(420, 48 + (n > 0 and (n * 30 + 10) or 0))
		end

		function self:OpenPalette()
			if self._destroyed then return end
			pal.Visible = true
			self._palOpen = true
			box.Text = ""
			sel = 1
			refresh()
			task.defer(function() box:CaptureFocus() end)
		end
		function self:ClosePalette()
			self._palOpen = false
			pal.Visible = false
			pcall(function() box:ReleaseFocus() end)
		end
		function self:TogglePalette()
			if self._palOpen then self:ClosePalette() else self:OpenPalette() end
		end

		box:GetPropertyChangedSignal("Text"):Connect(function()
			if not self._palOpen then return end
			sel = 1
			refresh()
		end)
		box.FocusLost:Connect(function(enter)
			if enter then
				run(sel)
			else
				task.delay(0.25, function()
					if self._palOpen and not hover and not box:IsFocused() then self:ClosePalette() end
				end)
			end
		end)
		self.Maid:Add(UserInputService.InputBegan:Connect(function(input)
			if not self._palOpen then return end
			if input.KeyCode == Enum.KeyCode.Down then
				sel = math.min(sel + 1, math.max(1, #shown))
				paintSel()
			elseif input.KeyCode == Enum.KeyCode.Up then
				sel = math.max(sel - 1, 1)
				paintSel()
			elseif input.KeyCode == Enum.KeyCode.Escape then
				self:ClosePalette()
			end
		end))
	end

	------------------------------------------------------------------
	-- [30] TIMERS
	------------------------------------------------------------------
	function Window:_startTimers()
		self._sw = { running = false, t0 = 0, acc = 0, laps = {} }
		self._cd = { running = false, endT = 0, left = 0 }
		local accum = 0
		self.Maid:Add(RunService.Heartbeat:Connect(function(dt)
			local cd = self._cd
			if cd.running and os.clock() >= cd.endT then
				cd.running, cd.left = false, 0
				self:Notify({ Title = "TIMER", Content = "Countdown finished.", Type = "success", Duration = 6 })
				self:_play()
			end
			accum = accum + dt
			if accum < 0.1 then return end
			accum = 0
			if self._swLabel then self._swLabel:SetText(self:_swText()) end
			if self._cdLabel then self._cdLabel:SetText(self:_cdText()) end
		end))
	end

	function Window:_swElapsed()
		local s = self._sw
		return s.acc + (s.running and (os.clock() - s.t0) or 0)
	end
	function Window:_swText()
		local e = self:_swElapsed()
		local text = string.format("Stopwatch  %s.%02d", fmtTime(e), math.floor((e % 1) * 100))
		local laps = self._sw.laps
		if #laps > 0 then
			local out = {}
			for i = math.max(1, #laps - 3), #laps do out[#out + 1] = string.format("  Lap %d  %s", i, laps[i]) end
			text = text .. "\n" .. table.concat(out, "\n")
		end
		return text
	end
	function Window:_cdText()
		local cd = self._cd
		local left = cd.running and math.max(0, cd.endT - os.clock()) or cd.left
		return "Countdown  " .. fmtTime(math.ceil(left)) .. (cd.running and "  (running)" or "")
	end

	------------------------------------------------------------------
	-- [32] SERVER INFO & PLAYER WATCH
	------------------------------------------------------------------
	function Window:_startPlayerWatch()
		self._watch = { alerts = false, friendsOnly = false, names = {} }
		local function isFriend(p)
			local ok, r = pcall(function() return LocalPlayer:IsFriendsWith(p.UserId) end)
			return ok and r
		end
		local function onWatchList(p)
			for _, n in ipairs(self._watch.names) do
				if n ~= "" and (p.Name:lower() == n or p.DisplayName:lower() == n) then return true end
			end
			return false
		end
		self.Maid:Add(Players.PlayerAdded:Connect(function(p)
			if p == LocalPlayer then return end
			if onWatchList(p) then
				self:Notify({ Title = "WATCHLIST", Content = p.DisplayName .. " (@" .. p.Name .. ") joined.", Type = "warning", Duration = 6 })
			elseif self._watch.alerts and (not self._watch.friendsOnly or isFriend(p)) then
				self:Notify({ Title = "JOINED", Content = p.DisplayName .. " (@" .. p.Name .. ")", Type = "info", Duration = 3 })
			end
		end))
		self.Maid:Add(Players.PlayerRemoving:Connect(function(p)
			if p == LocalPlayer then return end
			if onWatchList(p) then
				self:Notify({ Title = "WATCHLIST", Content = p.DisplayName .. " (@" .. p.Name .. ") left.", Type = "warning", Duration = 6 })
			elseif self._watch.alerts and (not self._watch.friendsOnly or isFriend(p)) then
				self:Notify({ Title = "LEFT", Content = p.DisplayName .. " (@" .. p.Name .. ")", Type = "info", Duration = 3 })
			end
		end))
	end

	------------------------------------------------------------------
	-- BUILD: services + the "Systems" tab
	------------------------------------------------------------------
	function Window:_buildSystems(opts)
		local win = self
		self._motion, self._uiVolume, self._glowOn, self._glowMul = 1, 1, true, 1
		self._panicKey, self._palKey = Enum.KeyCode.End, Enum.KeyCode.K
		self._autoInterval = 60

		-- background services -----------------------------------------
		self:_startConsole()
		self:_startSession()
		self:_startTimers()
		self:_startPlayerWatch()
		self:_buildTooltip()
		self:_buildHud()
		self:_buildCrosshair()
		self:_buildCinematic()
		self:_buildPalette()

		-- global hotkeys: Ctrl+<key> = palette, <key> = panic
		self.Maid:Add(UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
			local typing = UserInputService:GetFocusedTextBox() ~= nil
			if self._panicKey and input.KeyCode == self._panicKey and not typing then
				self:Panic()
				return
			end
			if self._palKey and input.KeyCode == self._palKey
				and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)) then
				self:TogglePalette()
			end
		end))

		-- keep FOV locked when the game tries to change it
		self.Maid:Add(RunService.RenderStepped:Connect(function()
			local cam = Workspace.CurrentCamera
			if cam and self._fovLock then cam.FieldOfView = self._fovLock end
		end))

		-- restore everything we touched when the window is destroyed
		self.Maid:Add(function()
			pcall(function() self:ResetLighting() end)
			pcall(function() self:SetCinematic(false) end)
			pcall(function() self:Spectate(nil) end)
			self._fovLock = nil
		end)

		-- tab (deferred so your own tabs stay first in the sidebar) ------
		task.defer(function()
		if self._destroyed then return end
		local tab = self:AddTab({ Title = "Systems", Icon = "boxes" })
		local look = tab:AddSubTab({ Title = "Look", Icon = "palette" })
		local tools = tab:AddSubTab({ Title = "Tools", Icon = "wrench" })
		local data = tab:AddSubTab({ Title = "Data", Icon = "save" })
		local world = tab:AddSubTab({ Title = "World", Icon = "globe" })
		local server = tab:AddSubTab({ Title = "Server", Icon = "server" })

		local function tip(api, text)
			if api and api.Frame then self:SetTooltip(api.Frame, text) end
			return api
		end

		-- [13] Black theme gallery -------------------------------------
		local s13 = look:AddSection({ Title = "Theme Gallery (Black)", Icon = "palette" })
		tip(s13:AddDropdown({
			Title = "Theme", Options = THEME_NAMES, Default = "Black", Flag = "sys_theme",
			Callback = function(v) self:SetThemeByName(v) end,
		}), "Pure-black themes with a colored accent")
		tip(s13:AddToggle({ Title = "Glow Borders", Default = true, Shortcut = false, Flag = "sys_glow", Callback = function(v) self:SetGlow(v) end }), "Spinning gradient borders on/off")
		s13:AddSlider({ Title = "Glow Speed", Min = 0, Max = 3, Step = 0.1, Default = 1, Flag = "sys_glowspeed", Callback = function(v) self:SetGlowSpeed(v) end })

		-- [21] Sound manager -------------------------------------------
		local s21 = look:AddSection({ Title = "Sound Manager", Icon = "volume-2", Collapsed = true })
		s21:AddSlider({ Title = "UI Volume", Min = 0, Max = 1, Step = 0.05, Default = 1, Flag = "sys_vol", Callback = function(v) self:SetUiVolume(v) end })
		s21:AddSlider({ Title = "UI Pitch", Min = 0.5, Max = 2, Step = 0.05, Default = 1, Flag = "sys_pitch", Callback = function(v) self:SetUiPitch(v) end })
		s21:AddToggle({ Title = "Mute UI Sounds", Default = false, Shortcut = false, Flag = "sys_mute", Callback = function(v) self:SetUiMuted(v) end })
		s21:AddInput({ Title = "Click Sound ID", Placeholder = "empty = default", Flag = "sys_clicksnd", Callback = function(t) self:SetClickSound(t) end })

		-- [22] Motion & contrast ---------------------------------------
		local s22 = look:AddSection({ Title = "Motion & Contrast", Icon = "accessibility", Collapsed = true })
		local MOTION = { ["Off (instant)"] = 0, ["Fast"] = 0.5, ["Normal"] = 1, ["Slow"] = 1.7 }
		s22:AddDropdown({
			Title = "Animation Speed", Options = { "Off (instant)", "Fast", "Normal", "Slow" }, Default = "Normal", Flag = "sys_motion",
			Callback = function(v) self:SetMotion(MOTION[v] or 1) end,
		})
		s22:AddToggle({ Title = "High Contrast Text", Default = false, Shortcut = false, Flag = "sys_contrast", Callback = function(v) self:SetHighContrast(v) end })

		-- [29] Tooltips -------------------------------------------------
		local s29 = look:AddSection({ Title = "Tooltips", Icon = "message-square", Collapsed = true })
		s29:AddToggle({ Title = "Show Tooltips", Default = true, Shortcut = false, Flag = "sys_tips", Callback = function(v) self:SetTooltipsEnabled(v) end })
		s29:AddLabel("Developers: Window:SetTooltip(guiObject, \"text\") adds a tooltip to any element.")

		-- [14] Command palette -----------------------------------------
		local s14 = tools:AddSection({ Title = "Command Palette", Icon = "terminal" })
		s14:AddLabel("Press Ctrl + K (or the button) and type to run any button or toggle in the UI.")
		tip(s14:AddButton({ Title = "Open Palette", Icon = "search", Shortcut = false, Callback = function() self:OpenPalette() end }), "Search and run any command")
		s14:AddInput({
			Title = "Palette Key (with Ctrl)", Default = "K", Flag = "sys_palkey",
			Callback = function(t)
				local k = keyFromChar(t)
				if k then self._palKey = k end
			end,
		})

		-- [15] Notification history ------------------------------------
		local s15 = tools:AddSection({ Title = "Notification History", Icon = "bell", Collapsed = true })
		local histLabel = s15:AddLabel("No notifications yet.")
		s15:AddButton({ Title = "Refresh", Icon = "refresh-cw", Shortcut = false, Callback = function() histLabel:SetText(historyText(self)) end })
		s15:AddButton({ Title = "Clear History", Icon = "trash-2", Shortcut = false, Callback = function()
			self._notifLog = {}
			histLabel:SetText(historyText(self))
		end })
		s15:AddToggle({ Title = "Do Not Disturb", Default = false, Shortcut = false, Flag = "sys_dnd", Callback = function(v) self._dnd = v end })

		-- [16] Console viewer ------------------------------------------
		local s16 = tools:AddSection({ Title = "Console Viewer", Icon = "scroll-text", Collapsed = true })
		local conFilter = "All"
		local conLabel = s16:AddLabel("(press Refresh)")
		s16:AddDropdown({ Title = "Filter", Options = { "All", "OUT", "INFO", "WARN", "ERR" }, Default = "All", Callback = function(v)
			conFilter = v
			conLabel:SetText(consoleText(self, conFilter))
		end })
		s16:AddButton({ Title = "Refresh", Icon = "refresh-cw", Shortcut = false, Callback = function() conLabel:SetText(consoleText(self, conFilter)) end })
		s16:AddButton({ Title = "Copy Log", Icon = "copy", Shortcut = false, Callback = function()
			local out = {}
			for _, e in ipairs(self._console or {}) do out[#out + 1] = string.format("[%s] %s %s", e.t, e.k, e.m) end
			clip(table.concat(out, "\n"))
			self:Notify({ Title = "CONSOLE", Content = "Log copied (if your executor supports clipboard).", Type = "success", Duration = 2 })
		end })
		s16:AddButton({ Title = "Clear", Icon = "trash-2", Shortcut = false, Callback = function()
			self._console = {}
			conLabel:SetText("(empty)")
		end })

		-- [17] Session stats -------------------------------------------
		local s17 = tools:AddSection({ Title = "Session Stats", Icon = "activity", Collapsed = true })
		local sessLabel = s17:AddLabel(sessionText(self))
		s17:AddButton({ Title = "Refresh", Icon = "refresh-cw", Shortcut = false, Callback = function() sessLabel:SetText(sessionText(self)) end })
		s17:AddToggle({ Title = "Live Update", Default = false, Shortcut = false, Callback = function(v)
			self._sessLive = v
			if v then
				task.spawn(function()
					while self._sessLive and not self._destroyed do
						sessLabel:SetText(sessionText(self))
						task.wait(0.5)
					end
				end)
			end
		end })

		-- [18] HUD overlay ----------------------------------------------
		local s18 = tools:AddSection({ Title = "HUD Overlay", Icon = "layout-dashboard", Collapsed = true })
		s18:AddLabel("A small draggable panel that stays on screen even when the window is hidden.")
		tip(s18:AddToggle({ Title = "Show HUD", Default = false, Shortcut = false, Flag = "sys_hud", Callback = function(v) self:SetHud(v) end }), "Drag the panel to move it")
		for _, f in ipairs({ { "clock", "Clock", true }, { "fps", "FPS", true }, { "ping", "Ping", true }, { "health", "Health", false }, { "speed", "Speed", false }, { "pos", "Position", false } }) do
			s18:AddToggle({ Title = "HUD: " .. f[2], Default = f[3], Shortcut = false, Flag = "sys_hud_" .. f[1], Callback = function(v) self:SetHudField(f[1], v) end })
		end
		s18:AddSlider({ Title = "HUD Opacity", Min = 0, Max = 1, Step = 0.05, Default = 0.75, Flag = "sys_hudalpha", Callback = function(v)
			if self._hud then self._hud.BackgroundTransparency = 1 - v end
		end })

		-- [19] Auto-save -------------------------------------------------
		local s19 = data:AddSection({ Title = "Auto-Save", Icon = "save" })
		s19:AddToggle({ Title = "Auto-Save", Default = false, Shortcut = false, Callback = function(v) self:SetAutoSave(v, self._autoInterval) end })
		s19:AddSlider({ Title = "Interval", Min = 10, Max = 300, Step = 10, Default = 60, Suffix = "s", Flag = "sys_autoint", Callback = function(v)
			self._autoInterval = v
		end })
		local autoLoad = metaRead(self)
		s19:AddToggle({ Title = "Load Auto-Save On Start", Default = autoLoad, Shortcut = false, Callback = function(v) metaWrite(self, v) end })
		s19:AddButton({ Title = "Save Now", Icon = "save", Shortcut = false, Callback = function()
			self:SavePreset("autosave")
			self:Notify({ Title = "SAVED", Content = "Auto-save slot updated.", Type = "success", Duration = 2 })
		end })
		s19:AddButton({ Title = "Load Auto-Save", Icon = "folder-open", Shortcut = false, Callback = function()
			local ok = self:LoadPreset("autosave")
			self:Notify({ Title = ok and "LOADED" or "NOT FOUND", Content = ok and "Auto-save restored." or "No auto-save yet.", Type = ok and "success" or "warning", Duration = 2 })
		end })

		-- [20] Profile slots ---------------------------------------------
		local s20 = data:AddSection({ Title = "Profile Slots", Icon = "users" })
		local SLOTS = { "Slot 1", "Slot 2", "Slot 3", "Slot 4", "Slot 5" }
		local slot = SLOTS[1]
		local slotLabel
		local function slotName() return "Slot_" .. slot:match("%d") end
		local function slotRefresh()
			if not slotLabel then return end
			slotLabel:SetText(slot .. ": " .. (presetExists(self, slotName()) and "saved" or "empty"))
		end
		s20:AddDropdown({ Title = "Slot", Options = SLOTS, Default = slot, Callback = function(v)
			slot = v
			slotRefresh()
		end })
		slotLabel = s20:AddLabel("")
		slotRefresh()
		s20:AddButton({ Title = "Save To Slot", Icon = "save", Style = "primary", Shortcut = false, Callback = function()
			self:SavePreset(slotName())
			slotRefresh()
			self:Notify({ Title = "PROFILE", Content = slot .. " saved.", Type = "success", Duration = 2 })
		end })
		s20:AddButton({ Title = "Load Slot", Icon = "folder-open", Shortcut = false, Callback = function()
			local ok = self:LoadPreset(slotName())
			self:Notify({ Title = "PROFILE", Content = ok and (slot .. " loaded.") or (slot .. " is empty."), Type = ok and "success" or "warning", Duration = 2 })
		end })
		s20:AddButton({ Title = "Delete Slot", Icon = "trash-2", Style = "danger", Shortcut = false, Callback = function()
			self:Confirm("Delete " .. slot, "This removes the saved profile.", function()
				self:DeletePreset(slotName())
				slotRefresh()
			end)
		end })

		-- [23] Panic key -------------------------------------------------
		local s23 = data:AddSection({ Title = "Panic Key", Icon = "shield-alert", Collapsed = true })
		s23:AddLabel("One key hides every part of the UI and mutes it. Press it again to bring overlays back.")
		s23:AddInput({
			Title = "Panic Key", Default = "End", Flag = "sys_panickey",
			Callback = function(t)
				local k = keyFromChar(t)
				if k then self._panicKey = k end
			end,
		})
		s23:AddToggle({ Title = "Destroy UI On Panic", Default = false, Shortcut = false, Callback = function(v) self._panicDestroy = v end })
		s23:AddButton({ Title = "Panic Now", Icon = "eye-off", Style = "danger", Shortcut = false, Callback = function() self:Panic() end })

		-- [31] Notes -------------------------------------------------------
		local s31 = data:AddSection({ Title = "Notes", Icon = "notebook-pen", Collapsed = true })
		local noteHolder = new("Frame", { Size = UDim2.new(1, 0, 0, 130), BorderSizePixel = 0, LayoutOrder = nextOrder(s31), Parent = s31._container })
		corner(noteHolder, 6)
		self:Paint(noteHolder, { BackgroundColor3 = "Card" })
		local nst = stroke(noteHolder, self.Theme.Border, 1)
		self:Paint(nst, { Color = "Border" })
		local noteBox = new("TextBox", {
			BackgroundTransparency = 1, MultiLine = true, TextWrapped = true, ClearTextOnFocus = false, Text = "", PlaceholderText = "Write notes here (saved with your config)...",
			Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(1, -16, 1, -16), Position = UDim2.fromOffset(8, 8), Parent = noteHolder,
		})
		self:Paint(noteBox, { TextColor3 = "Text", PlaceholderColor3 = "TextDim" })
		self.Flags["sys_notes"] = { Get = function() return noteBox.Text end, Set = function(v) noteBox.Text = tostring(v or "") end }
		s31:AddButton({ Title = "Copy Notes", Icon = "copy", Shortcut = false, Callback = function() clip(noteBox.Text) end })
		s31:AddButton({ Title = "Clear Notes", Icon = "trash-2", Style = "danger", Shortcut = false, Callback = function()
			self:Confirm("Clear notes", "Delete everything you wrote?", function() noteBox.Text = "" end)
		end })

		-- [30] Timers ------------------------------------------------------
		local s30 = data:AddSection({ Title = "Timers", Icon = "timer", Collapsed = true })
		self._swLabel = s30:AddLabel(self:_swText())
		s30:AddButton({ Title = "Start / Pause Stopwatch", Icon = "play", Shortcut = false, Callback = function()
			local s = self._sw
			if s.running then
				s.acc = s.acc + (os.clock() - s.t0)
				s.running = false
			else
				s.t0, s.running = os.clock(), true
			end
		end })
		s30:AddButton({ Title = "Lap", Icon = "flag", Shortcut = false, Callback = function()
			local e = self:_swElapsed()
			table.insert(self._sw.laps, string.format("%s.%02d", fmtTime(e), math.floor((e % 1) * 100)))
		end })
		s30:AddButton({ Title = "Reset Stopwatch", Icon = "rotate-ccw", Shortcut = false, Callback = function()
			self._sw = { running = false, t0 = 0, acc = 0, laps = {} }
		end })
		self._cdLabel = s30:AddLabel(self:_cdText())
		local cdMinutes = 5
		s30:AddInput({ Title = "Countdown (minutes)", Default = "5", Numeric = true, Callback = function(t) cdMinutes = math.clamp(tonumber(t) or 5, 0.1, 600) end })
		s30:AddButton({ Title = "Start / Pause Countdown", Icon = "hourglass", Style = "primary", Shortcut = false, Callback = function()
			local cd = self._cd
			if cd.running then
				cd.left = math.max(0, cd.endT - os.clock())
				cd.running = false
			else
				if cd.left <= 0 then cd.left = cdMinutes * 60 end
				cd.endT, cd.running = os.clock() + cd.left, true
			end
		end })
		s30:AddButton({ Title = "Reset Countdown", Icon = "rotate-ccw", Shortcut = false, Callback = function()
			self._cd = { running = false, endT = 0, left = 0 }
		end })

		-- [24] Camera toolkit --------------------------------------------
		local s24 = world:AddSection({ Title = "Camera Toolkit", Icon = "camera" })
		local fovLock = false
		local fovVal = (Workspace.CurrentCamera and Workspace.CurrentCamera.FieldOfView) or 70
		s24:AddSlider({ Title = "Field Of View", Min = 30, Max = 120, Step = 1, Default = math.floor(fovVal + 0.5), Flag = "sys_fov", Callback = function(v)
			fovVal = v
			self:SetFov(v, fovLock)
		end })
		s24:AddToggle({ Title = "Lock FOV", Default = false, Shortcut = false, Flag = "sys_fovlock", Callback = function(v)
			fovLock = v
			self:SetFov(fovVal, v)
		end })
		s24:AddSlider({ Title = "Max Zoom", Min = 10, Max = 1000, Step = 10, Default = 128, Callback = function(v) self:SetZoomLimits(nil, v) end })
		s24:AddSlider({ Title = "Min Zoom", Min = 0.5, Max = 50, Step = 0.5, Default = 0.5, Callback = function(v) self:SetZoomLimits(v, nil) end })
		local function playerNames()
			local t = {}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LocalPlayer then table.insert(t, p.Name) end
			end
			if #t == 0 then t[1] = "(nobody)" end
			return t
		end
		local specName = playerNames()[1]
		local specDD = s24:AddDropdown({ Title = "Spectate", Options = playerNames(), Default = specName, Callback = function(v) specName = v end })
		local function refreshSpec() pcall(function() specDD:SetOptions(playerNames(), true) end) end
		self.Maid:Add(Players.PlayerAdded:Connect(refreshSpec))
		self.Maid:Add(Players.PlayerRemoving:Connect(function() task.defer(refreshSpec) end))
		s24:AddButton({ Title = "Spectate Player", Icon = "eye", Shortcut = false, Callback = function()
			local p = Players:FindFirstChild(specName)
			if not (p and self:Spectate(p)) then
				self:Notify({ Title = "SPECTATE", Content = "Player not available.", Type = "warning", Duration = 2 })
			end
		end })
		s24:AddButton({ Title = "Stop Spectating", Icon = "eye-off", Shortcut = false, Callback = function() self:Spectate(nil) end })

		-- [25] Lighting -----------------------------------------------------
		local s25 = world:AddSection({ Title = "Lighting & Time Of Day", Icon = "sun", Collapsed = true })
		s25:AddLabel("Client-side only. Everything is restored when you press Reset or close the UI.")
		s25:AddDropdown({ Title = "Preset", Options = LIGHT_NAMES, Default = "Day", Callback = function(v) self:SetLightingPreset(v) end })
		s25:AddSlider({ Title = "Time Of Day", Min = 0, Max = 24, Step = 0.25, Default = 14, Callback = function(v) self:SetLight("ClockTime", v) end })
		s25:AddSlider({ Title = "Brightness", Min = 0, Max = 6, Step = 0.1, Default = 2, Callback = function(v) self:SetLight("Brightness", v) end })
		s25:AddSlider({ Title = "Fog Distance", Min = 100, Max = 10000, Step = 100, Default = 10000, Callback = function(v) self:SetLight("FogEnd", v) end })
		s25:AddSlider({ Title = "Exposure", Min = -3, Max = 3, Step = 0.1, Default = 0, Callback = function(v) self:SetLight("ExposureCompensation", v) end })
		s25:AddToggle({ Title = "Global Shadows", Default = true, Shortcut = false, Callback = function(v) self:SetLight("GlobalShadows", v) end })
		s25:AddButton({ Title = "Reset Lighting", Icon = "rotate-ccw", Shortcut = false, Callback = function() self:ResetLighting() end })

		-- [26] Post-FX studio -----------------------------------------------
		local s26 = world:AddSection({ Title = "Post-FX Studio", Icon = "sparkles", Collapsed = true })
		local fxSliders = {}
		local function fxSlider(key, prop, title, mn, mx, step, def)
			fxSliders[key .. prop] = s26:AddSlider({ Title = title, Min = mn, Max = mx, Step = step, Default = def, Callback = function(v) self:SetFx(key, prop, v) end })
		end
		s26:AddDropdown({ Title = "Preset", Options = FX_PRESET_NAMES, Default = "Off", Callback = function(v)
			self:SetFxPreset(v)
			for key, props in pairs(FX_PRESETS[v] or {}) do
				for prop, val in pairs(props) do
					local sl = fxSliders[key .. prop]
					if sl and type(val) == "number" then pcall(sl.Set, sl, val, true) end
				end
			end
		end })
		s26:AddToggle({ Title = "Color Grading", Default = false, Shortcut = false, Callback = function(v) self:SetFx("cc", "Enabled", v) end })
		fxSlider("cc", "Saturation", "Saturation", -1, 2, 0.05, 0)
		fxSlider("cc", "Contrast", "Contrast", -1, 1, 0.05, 0)
		fxSlider("cc", "Brightness", "Brightness", -0.5, 0.5, 0.02, 0)
		s26:AddColorPresets({ Title = "Tint", Default = "#FFFFFF", Callback = function(c) self:SetFx("cc", "TintColor", c) end })
		s26:AddToggle({ Title = "Bloom", Default = false, Shortcut = false, Callback = function(v) self:SetFx("bloom", "Enabled", v) end })
		fxSlider("bloom", "Intensity", "Bloom Intensity", 0, 3, 0.05, 0.4)
		fxSlider("bloom", "Size", "Bloom Size", 0, 56, 1, 24)
		s26:AddToggle({ Title = "Blur", Default = false, Shortcut = false, Callback = function(v) self:SetFx("blur", "Enabled", v) end })
		fxSlider("blur", "Size", "Blur Size", 0, 40, 1, 8)
		s26:AddToggle({ Title = "Sun Rays", Default = false, Shortcut = false, Callback = function(v) self:SetFx("sun", "Enabled", v) end })
		fxSlider("sun", "Intensity", "Sun Rays Intensity", 0, 1, 0.02, 0.25)
		s26:AddToggle({ Title = "Depth Of Field", Default = false, Shortcut = false, Callback = function(v) self:SetFx("dof", "Enabled", v) end })
		fxSlider("dof", "FarIntensity", "DoF Far Intensity", 0, 1, 0.02, 0.4)
		fxSlider("dof", "FocusDistance", "DoF Focus Distance", 0, 200, 1, 40)

		-- [27] Crosshair -------------------------------------------------------
		local s27 = world:AddSection({ Title = "Crosshair Overlay", Icon = "crosshair", Collapsed = true })
		s27:AddToggle({ Title = "Show Crosshair", Default = false, Shortcut = false, Flag = "sys_xh", Callback = function(v) self:SetCrosshair("enabled", v) end })
		s27:AddDropdown({ Title = "Style", Options = { "Cross", "Dot", "Circle", "Cross + Dot" }, Default = "Cross", Flag = "sys_xhstyle", Callback = function(v) self:SetCrosshair("style", v) end })
		s27:AddSlider({ Title = "Size", Min = 2, Max = 40, Step = 1, Default = 10, Flag = "sys_xhsize", Callback = function(v) self:SetCrosshair("size", v) end })
		s27:AddSlider({ Title = "Thickness", Min = 1, Max = 8, Step = 1, Default = 2, Flag = "sys_xhthick", Callback = function(v) self:SetCrosshair("thick", v) end })
		s27:AddSlider({ Title = "Gap", Min = 0, Max = 24, Step = 1, Default = 4, Flag = "sys_xhgap", Callback = function(v) self:SetCrosshair("gap", v) end })
		s27:AddSlider({ Title = "Opacity", Min = 0.1, Max = 1, Step = 0.05, Default = 1, Flag = "sys_xhalpha", Callback = function(v) self:SetCrosshair("alpha", v) end })
		s27:AddToggle({ Title = "Outline", Default = true, Shortcut = false, Flag = "sys_xhoutline", Callback = function(v) self:SetCrosshair("outline", v) end })
		s27:AddColorPresets({ Title = "Color", Default = "#30FF6A", Callback = function(c) self:SetCrosshair("color", c) end })

		-- [28] Cinematic mode ----------------------------------------------------
		local s28 = world:AddSection({ Title = "Cinematic Mode", Icon = "clapperboard", Collapsed = true })
		s28:AddToggle({ Title = "Cinematic Mode", Default = false, Shortcut = false, Callback = function(v) self:SetCinematic(v) end })
		s28:AddSlider({ Title = "Letterbox Bars", Min = 0, Max = 0.2, Step = 0.01, Default = 0.1, Callback = function(v)
			self._cin.bar = v
			self:_cinApply()
		end })
		s28:AddSlider({ Title = "Vignette", Min = 0, Max = 1, Step = 0.05, Default = 0.5, Callback = function(v)
			self._cin.vig = v
			self:_cinApply()
		end })
		s28:AddToggle({ Title = "Hide Roblox UI", Default = true, Shortcut = false, Callback = function(v) self._cin.hideRoblox = v end })
		s28:AddToggle({ Title = "Hide This Window", Default = true, Shortcut = false, Callback = function(v) self._cin.hideWindow = v end })

		-- [32] Server info & player watch -----------------------------------------
		local s32 = server:AddSection({ Title = "Server Info", Icon = "server" })
		local infoLabel = s32:AddLabel("")
		local function refreshInfo()
			infoLabel:SetText(string.format(
				"Place ID  %s\nJob ID  %s\nPlayers  %d / %d\nServer age  %s",
				tostring(game.PlaceId), tostring(game.JobId ~= "" and game.JobId or "(studio)"), #Players:GetPlayers(), Players.MaxPlayers,
				fmtTime(Workspace.DistributedGameTime)
			))
		end
		refreshInfo()
		s32:AddButton({ Title = "Refresh", Icon = "refresh-cw", Shortcut = false, Callback = refreshInfo })
		s32:AddButton({ Title = "Copy Place ID", Icon = "copy", Shortcut = false, Callback = function() clip(tostring(game.PlaceId)) end })
		s32:AddButton({ Title = "Copy Job ID", Icon = "copy", Shortcut = false, Callback = function() clip(tostring(game.JobId)) end })
		s32:AddButton({ Title = "Rejoin Server", Icon = "log-in", Style = "danger", Shortcut = false, Callback = function()
			self:Confirm("Rejoin", "Reconnect to this server?", function()
				local ok = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end)
				if not ok then pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end) end
			end)
		end })
		local pw = server:AddSection({ Title = "Player Watch", Icon = "user-search" })
		pw:AddToggle({ Title = "Join / Leave Alerts", Default = false, Shortcut = false, Flag = "sys_alerts", Callback = function(v) self._watch.alerts = v end })
		pw:AddToggle({ Title = "Friends Only", Default = false, Shortcut = false, Flag = "sys_friends", Callback = function(v) self._watch.friendsOnly = v end })
		pw:AddInput({ Title = "Watchlist (names, comma separated)", Placeholder = "name1, name2", Flag = "sys_watch", Callback = function(t)
			local names = {}
			for n in tostring(t):gmatch("[^,]+") do
				n = n:gsub("^%s+", ""):gsub("%s+$", ""):lower()
				if n ~= "" then table.insert(names, n) end
			end
			self._watch.names = names
		end })

		-- palette commands ---------------------------------------------------------
		for _, t in ipairs(THEME_NAMES) do
			self:RegisterCommand("Theme: " .. t, function() self:SetThemeByName(t) end, "theme")
		end
		for _, n in ipairs(LIGHT_NAMES) do
			self:RegisterCommand("Lighting: " .. n, function() self:SetLightingPreset(n) end, "world")
		end
		self:RegisterCommand("Lighting: Reset", function() self:ResetLighting() end, "world")
		for _, n in ipairs(FX_PRESET_NAMES) do
			self:RegisterCommand("Post-FX: " .. n, function() self:SetFxPreset(n) end, "world")
		end
		self:RegisterCommand("HUD: Toggle", function()
			self:SetHud(not (self._hud and self._hud.Visible))
		end, "tools")
		self:RegisterCommand("Crosshair: Toggle", function() self:SetCrosshair("enabled", not self._xh.enabled) end, "world")
		self:RegisterCommand("Cinematic Mode: Toggle", function() self:SetCinematic(not self._cin.on) end, "world")
		self:RegisterCommand("Panic", function() self:Panic() end, "safety")
		self:RegisterCommand("Spectate: Stop", function() self:Spectate(nil) end, "camera")
		self:RegisterCommand("Do Not Disturb: Toggle", function() self._dnd = not self._dnd end, "notify")
		self:RegisterCommand("Save: Auto-Save Now", function() self:SavePreset("autosave") end, "data")
		self:RegisterCommand("Load: Auto-Save", function() self:LoadPreset("autosave") end, "data")
		self:RegisterCommand("Mute UI Sounds: Toggle", function() self:SetUiMuted(not self._uiMuted) end, "sound")

		-- optional: auto-load the last auto-save
		if autoLoad and presetExists(self, "autosave") then
			task.delay(0.6, function()
				if not self._destroyed then self:LoadPreset("autosave") end
			end)
		end
		end) -- end task.defer (Systems tab)
	end
end

installExtraSystems()


return Library