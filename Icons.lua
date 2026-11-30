-- Load icons
local IconsV2 = loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/Footagesus/Icons/main/Main-v2.lua"))()

-- optional. Set Icons Type (default is lucide)
IconsV2.SetIconsType("lucide") -- lucide, craft and more...

-- Use Icons
local HouseIcon = IconsV2.GetIcon("house") -- default is lucide

local ImageLabel = Instance.new("ImageLabel")
ImageLabel.Image = HouseIcon

local SFSymbolsHouseFill = IconsV2.GetIcon("sfsymbols:HouseFill") -- get sf-symbol icon

local ImageLabel2 = Instance.new("ImageLabel")
ImageLabel2.Image = SFSymbolsHouseFill
ImageLabel2.ImageColor3 = Color3.fromHex("#30ff6a") -- set color
