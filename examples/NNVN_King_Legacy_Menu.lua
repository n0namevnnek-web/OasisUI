-- NNVN Hub menu preview. UI only: no game remotes, farming or teleports.
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/n0namevnnek-web/OasisUI/main/examples/NNVN_King_Legacy_Menu.lua"))()
-- Pin the matching library build so a stale main-branch CDN response cannot
-- load the previous open button while this example is being tested.
local OasisUI = getgenv().OasisUI_Dev or loadstring(game:HttpGet("https://raw.githubusercontent.com/n0namevnnek-web/OasisUI/708cb49/dist/OasisUI.lua", true))()
local env = (getgenv and getgenv()) or _G
if env.NNVN_MenuExampleWindow then pcall(function() env.NNVN_MenuExampleWindow:Destroy() end) end
local logo = "rbxassetid://83451581365613"
local Window = OasisUI:CreateWindow({
    Title = "NNVN Hub", Subtitle = "King Legacy • Full menu preview", Icon = logo,
    Folder = "NNVN-KingLegacy-MenuExample", Size = UDim2.fromOffset(860, 620),
    MinSize = Vector2.new(500, 420), Theme = "Obsidian", ToggleKey = Enum.KeyCode.RightControl,
    OpenButton = { Style = "Liquid", Title = "NNVN Hub", Logo = logo, Status = "Preview" },
    User = { Name = "Anonymous", Subtitle = "@anonymous", Tier = "FREE" },
})
env.NNVN_MenuExampleWindow = Window

local log
local function report(label)
    return function(value)
        if log then log:Add(label .. " → " .. tostring(value)) end
        Window:SetOpenButtonStatus(label)
    end
end
local function section(tab, title, icon, side)
    return tab:Section({ Title = title, Icon = icon, Side = side or "Left" })
end
local function toggle(tab, title, icon, side, names)
    local card = section(tab, title, icon, side)
    for _, name in ipairs(names) do
        card:Toggle({ Title = name, Default = false, Callback = report(name) })
    end
    return card
end
local function dropdown(card, title, values, default)
    return card:Dropdown({ Title = title, Values = values, Default = default or values[1], Search = true, Callback = report(title) })
end
local function button(card, title, icon)
    card:Button({ Title = title, Icon = icon or "play", Callback = report(title) })
end

Window:TabSection("NNVN Hub")
local tabs = {}
local sub = {}
for _, def in ipairs({
    {"Home","house"}, {"Farm","swords"}, {"Combat","crosshair"},
    {"Quest","scroll-text"}, {"Item","backpack"}, {"Progress","chart-bar"},
    {"Halloween","ghost"}, {"Priority","list-ordered"}, {"Fruit","citrus"},
    {"Player","user"}, {"Shop","shopping-cart"}, {"Visuals","eye"},
    {"Notification","bell"}, {"Extra","sparkles"}, {"Dungeon","shield"},
    {"Server Hop","server"}, {"Boss","crown"}, {"Teleport","map"}, {"Sea","fish"},
}) do
    tabs[def[1]] = Window:Tab({ Title = def[1], Icon = def[2] })
end

do
    local home = tabs.Home:SubTab({ Title = "General", Icon = "house" })
    local welcome = section(home, "NNVN Hub", "sparkles")
    welcome:Paragraph({ Title = "King Legacy", Content = "This is the complete menu layout preview. Every control logs a demo action only." })
    log = welcome:Log({ Title = "Actions", Height = 130, MaxLines = 60 })
    local plans = section(home, "Normal & Premium", "gem", "Right")
    plans:Paragraph({ Title = "Features", Content = "Free: core farming, quests and travel. Premium: live server directory, boss alerts and advanced automation." })
    local links = section(home, "Community", "message-circle", "Right")
    button(links, "Discord", "message-circle")
    button(links, "Lifetime Key", "crown")
    local history = tabs.Home:SubTab({ Title = "Log", Icon = "file-text" })
    section(history, "Update Log", "file-text"):Paragraph({ Title = "Preview", Content = "Liquid-style open button and the full NNVN Hub navigation." })
end

do
    local main = tabs.Farm:SubTab({ Title = "Main", Icon = "swords" })
    sub.FarmMain = main
    local level = toggle(main, "Level Farm", "trending-up", "Left", {"Auto Farm Level", "Skip Boss", "Auto Stats"})
    dropdown(level, "Farm Method", {"Smart", "Sword", "Fruit", "Fighting Style"}, "Smart")
    local skills = toggle(main, "Auto Skills", "wand-sparkles", "Right", {"Auto Use Skills", "Use Basic Attack", "Switch On Cooldown"})
    dropdown(skills, "Skill Order", {"Z, X, C, V, B, E", "Z, X, C, V", "Custom"})
    local material = toggle(main, "Material Farm", "package", "Left", {"Auto Farm Material"})
    dropdown(material, "Select Material", {
        { Title = "Candy", Icon = "rbxassetid://17219227162" },
        { Title = "Aqua Gem", Icon = "gem" },
        { Title = "Sea King's Blood", Icon = "droplet" },
    })
    toggle(main, "Mob Farm", "target", "Right", {"Auto Farm Selected Mob", "Auto Farm Boss", "Kill Aura"})
    local fish = tabs.Farm:SubTab({ Title = "Fishing", Icon = "fish" })
    sub.FarmFishing = fish
    toggle(fish, "Fishing", "fish", "Left", {"Auto Fishing", "Auto Cast", "Auto Reel", "Auto Perfect"})
    local spot = section(fish, "Fishing Spot", "map-pin", "Right")
    button(spot, "Save Current Spot", "bookmark")
end

toggle(tabs.Combat, "Bounty Hunt", "crosshair", "Left", {"Auto Bounty Hunt", "Skip Safezones", "Swap On Cooldown"})
toggle(tabs.Combat, "Fight Settings", "shield", "Right", {"Auto Armament Haki", "Auto Observation Haki"})

do
    local world = tabs.Quest:SubTab({ Title = "World", Icon = "globe" })
    sub.QuestWorld = world
    toggle(world, "Daily Quest", "calendar", "Left", {"Auto Daily Quest", "Auto All Daily Quests"})
    toggle(world, "World Unlocks", "unlock", "Right", {"Auto Observation V2", "Auto Armament V2", "Auto Titles"})
    local seas = tabs.Quest:SubTab({ Title = "Seas", Icon = "compass" })
    sub.QuestSeas = seas
    toggle(seas, "Sea Progression", "compass", "Left", {"Auto Unlock Sea 2", "Auto Unlock Sea 3"})
    local race = tabs.Quest:SubTab({ Title = "Race", Icon = "users" })
    sub.QuestRace = race
    toggle(race, "Race Upgrades", "sparkles", "Left", {"Auto Demon V1", "Auto Demon V2", "Auto Demon V3", "Auto Fish V2", "Auto Fish V3"})
    local styles = tabs.Quest:SubTab({ Title = "Fighting Styles", Icon = "swords" })
    sub.QuestStyles = styles
    toggle(styles, "Fighting Styles", "swords", "Left", {"Auto Galaxy Impact", "Auto Style V2", "Auto Style V3"})
    local fruits = tabs.Quest:SubTab({ Title = "Fruit", Icon = "apple" })
    sub.QuestFruit = fruits
    toggle(fruits, "Fruit Awakening", "apple", "Left", {"Auto Awaken Fruit", "Auto Snakeman"})
end

do
    local swords = toggle(tabs.Item, "Swords", "sword", "Left", {"Auto Obtain Selected Sword"})
    dropdown(swords, "Choose Sword", {
        { Title = "Abyssal Crab Axe", Icon = "rbxassetid://108304331061116" },
        { Title = "Acrodagger", Icon = "sword" },
    })
    local accessories = toggle(tabs.Item, "Accessories", "backpack", "Right", {"Auto Obtain Selected Accessory"})
    dropdown(accessories, "Choose Accessory", {"Adventure Scarf", "Dragon Necklace", "Sea King Mask"})
end

toggle(tabs.Progress, "Progression", "chart-bar", "Left", {"Auto Equip Best Sword", "Auto Equip Best Accessory"})
toggle(tabs.Halloween, "Halloween", "ghost", "Left", {"Auto Farm Candy", "Auto Jack O'Lantern", "Auto Skull King"})
local priority = section(tabs.Priority, "Farm Priority", "list-ordered")
dropdown(priority, "Primary Task", {"Level", "Material", "Boss", "Dungeon", "Bounty"})
toggle(tabs.Fruit, "Fruit", "citrus", "Left", {"Auto Collect Map Fruit", "Auto Store Fruit", "Auto Drop Fruit", "Auto Snipe Fruit"})
toggle(tabs.Player, "Player", "user", "Left", {"Anti AFK", "Auto Race V3"})
local shop = section(tabs.Shop, "Shop", "shopping-cart")
dropdown(shop, "Select Key", {"Copper Key", "Iron Key", "Gold Key"})
button(shop, "Buy Selected Key", "shopping-cart")
toggle(tabs.Visuals, "ESP", "eye", "Left", {"Player ESP", "Boss ESP", "Fruit ESP", "Sea Event Radar"})
toggle(tabs.Notification, "Boss Alerts", "bell", "Left", {"Notify Boss Spawn", "Notify Sea Events"})
local extra = section(tabs.Extra, "Script", "settings")
button(extra, "Restore Defaults", "rotate-ccw")
button(extra, "Unload Script", "power")

do
    local dungeon = toggle(tabs.Dungeon, "Dungeon", "shield", "Left", {"Auto Clear Dungeon", "Auto Select Difficulty", "Auto Dodge"})
    dropdown(dungeon, "Difficulty", {"Easy", "Normal"})
    local safeguards = section(tabs.Dungeon, "Dungeon Safeguards", "shield-check", "Right")
    safeguards:Slider({ Title = "Retreat Health", Min = 1, Max = 100, Default = 30, Suffix = "%", Callback = report("Retreat Health") })
    local free = tabs["Server Hop"]:SubTab({ Title = "Free", Icon = "shuffle" })
    sub.HopFree = free
    local freeHop = toggle(free, "Boss Search", "search", "Left", {"Auto Hop Until Found"})
    dropdown(freeHop, "Search For", {"Any Special Boss", "Hydra", "Serpent", "Ghost Ship"})
    local premium = tabs["Server Hop"]:SubTab({ Title = "Premium", Icon = "crown" })
    sub.HopPremium = premium
    local directory = section(premium, "Live Server Directory", "server")
    directory:Paragraph({ Title = "FREE 14 DAY", Content = "Preview of live boss and chest reports." })
    dropdown(directory, "Boss To Watch", {"Hydra", "Sea King & Hydra Chest", "Ghost Ship"})
    button(directory, "Join Best Server", "navigation")
end

toggle(tabs.Boss, "Special Bosses", "crown", "Left", {"Auto Hunt Selected Boss", "Auto Hop Boss"})
local teleport = section(tabs.Teleport, "Sea Travel", "map")
dropdown(teleport, "Select Sea", {"First Sea", "Second Sea", "Third Sea"})
button(teleport, "Travel", "navigation")
local sea = toggle(tabs.Sea, "Sea Bosses", "fish", "Left", {"Auto Fight Hydra", "Auto Fight Sea King & Hydra", "Auto Fight Serpent", "Auto Fight Ghost Ship"})
dropdown(sea, "Sea Event", {"Sea King & Hydra", "Serpent", "Ghost Ship"})
toggle(tabs.Sea, "Sea Rewards", "package-check", "Right", {"Auto Claim Sea King & Hydra Chest"})

-- Remaining sections from the production menu. The cards are deliberately
-- lightweight, but every tab and section has a visible place in this preview.
local remaining = {
    {sub.FarmMain, "Auto Equip", "backpack"}, {sub.FarmMain, "Loot", "package"},
    {sub.FarmFishing, "Fishing Automation", "fish"},
    {tabs.Boss, "Quick Boss Hunts", "crown"}, {tabs.Boss, "Skull King", "skull"},
    {tabs.Boss, "Expert Swordman • Lv. 3000", "sword"}, {tabs.Boss, "Live Boss Status", "activity"},
    {tabs.Boss, "Special Boss Status", "radar"},
    {tabs.Sea, "Sea Server Intel", "radar"}, {tabs.Sea, "Sea Events", "fish"},
    {tabs.Sea, "Sea Server Hop", "shuffle"},
    {sub.QuestWorld, "Armament Haki V2", "shield"}, {sub.QuestWorld, "Observation Haki V2", "eye"},
    {sub.QuestWorld, "Titles", "award"}, {sub.QuestWorld, "Quest Catalogue", "scroll-text"},
    {sub.QuestSeas, "Main Progression", "compass"}, {sub.QuestSeas, "Traveler Map Quest • Sea 1 / Sea 2", "map"},
    {sub.QuestSeas, "Unlock Third Sea", "unlock"}, {sub.QuestRace, "Race Progression", "users"},
    {sub.QuestRace, "Demon", "flame"}, {sub.QuestRace, "Sea Beast", "fish"},
    {sub.QuestStyles, "Galaxy Impact (Justice Fist)", "swords"},
    {sub.QuestStyles, "Fighting Style Upgrades", "sparkles"},
    {sub.QuestFruit, "Rubber • Snakeman", "apple"},
    {tabs.Halloween, "Candy Farm", "candy"}, {tabs.Halloween, "Skull King", "skull"},
    {tabs.Halloween, "Jack O'Lantern", "ghost"},
    {tabs.Combat, "Movement", "move"}, {tabs.Combat, "Attack", "swords"},
    {tabs.Combat, "Kill Aura", "zap"}, {tabs.Combat, "Bounty Server Hop", "shuffle"},
    {tabs.Player, "Stats", "chart-bar"}, {tabs.Player, "Rewards", "gift"},
    {tabs.Player, "Codes", "ticket"}, {tabs.Player, "Character Progress", "user"},
    {tabs.Fruit, "Fruit Stock Watch", "eye"}, {tabs.Fruit, "Fruit Exchange", "repeat"},
    {tabs.Fruit, "Codes", "ticket"},
    {tabs.Shop, "Gacha Keys", "key"}, {tabs.Shop, "Key Counter", "key"},
    {tabs.Shop, "Chest Counter", "package"}, {tabs.Shop, "Fruit Market", "apple"},
    {tabs.Shop, "Rewards", "gift"}, {tabs.Shop, "Live Stock", "activity"},
    {tabs.Dungeon, "Dungeon Party Travel", "users"},
    {tabs.Visuals, "World Alerts", "bell"}, {tabs.Visuals, "Passive Tree", "tree-pine"},
    {tabs.Teleport, "NPC Travel", "user"}, {tabs.Teleport, "Map Access", "map"},
    {tabs.Extra, "Movement", "move"}, {tabs.Extra, "Character & Camera", "camera"},
    {tabs.Extra, "Haki", "shield"}, {tabs.Extra, "World", "globe"},
    {tabs.Extra, "Default Features", "rotate-ccw"}, {tabs.Extra, "Safety", "shield-check"},
    {tabs.Extra, "Performance", "gauge"}, {tabs.Extra, "Server", "server"},
    {tabs.Extra, "Race Power", "sparkles"},
}
for index, entry in ipairs(remaining) do
    local card = section(entry[1], entry[2], entry[3], index % 2 == 0 and "Right" or "Left")
    card:Paragraph({ Title = "Preview", Content = "Production section layout. Controls are shown in the live script." })
end

Window:SetOpenButtonStatus("Preview")
OasisUI:Notify({ Title = "NNVN Hub", Content = "Full menu preview loaded. Controls only log demo actions.", Type = "Success" })
