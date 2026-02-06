local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

-[span_0](start_span)- ゲーム内のイベントやフォルダを取得[span_0](end_span)
local GrabEvents = ReplicatedStorage:WaitForChild("GrabEvents")
local MenuToys = ReplicatedStorage:WaitForChild("MenuToys")
local CharacterEvents = ReplicatedStorage:WaitForChild("CharacterEvents")
local SetNetworkOwner = GrabEvents:WaitForChild("SetNetworkOwner")
local Struggle = CharacterEvents:WaitForChild("Struggle")
local CreateLine = GrabEvents:WaitForChild("CreateGrabLine")
local DestroyLine = GrabEvents:WaitForChild("DestroyGrabLine")
local DestroyToy = MenuToys:WaitForChild("DestroyToy")

local localPlayer = Players.LocalPlayer
local playerCharacter = localPlayer.Character or localPlayer.CharacterAdded:Wait()

localPlayer.CharacterAdded:Connect(function(character)
    playerCharacter = character
end)

-[span_1](start_span)- 変数の初期化[span_1](end_span)
local AutoRecoverDroppedPartsCoroutine
local connectionBombReload
local reloadBombCoroutine
local antiExplosionConnection
local poisonAuraCoroutine
local deathAuraCoroutine
local poisonCoroutines = {}
local strengthConnection
local autoStruggleCoroutine
local autoDefendCoroutine
local fireAllCoroutine
local ragdollAllCoroutine
local anchoredParts = {}
local anchoredConnections = {}
local compiledGroups = {}
local compileConnections = {}
local kickGrabConnections = {}

-[span_2](start_span)- UIライブラリとユーティリティの読み込み[span_2](end_span)
local OrionLib = loadstring(game:HttpGet(('https://raw.githubusercontent.com/Undebolted/FTAP/main/OrionLib.lua')))()
local U = loadstring(game:HttpGet("https://raw.githubusercontent.com/Undebolted/Utilities/main/utilities.lua", true))()

local toysFolder = workspace:FindFirstChild(localPlayer.Name.."SpawnedInToys")
local ownedToys = {}
local bombList = {}
_G.ToyToLoad = "BombMissile"
_G.MaxMissiles = 9
_[span_3](start_span)G.strength = 500 -- デフォルトの投げ飛ばし強度[span_3](end_span)

-- === 主要な関数群 ===

-[span_4](start_span)- 指定したアイテム（おもちゃ）を削除する[span_4](end_span)
local function DestroyT(toy)
    local toy = toy or toysFolder:FindFirstChildWhichIsA("Model")
    DestroyToy:FireServer(toy)
end

-[span_5](start_span)- 相手を燃やす（キャンプファイアを利用）[span_5](end_span)
local function arson(part)
    if not toysFolder:FindFirstChild("Campfire") then
        local cframe = CFrame.new(Vector3.new(-72.9304581, -5.96906614, -265.543732))
        ReplicatedStorage.MenuToys.SpawnToyRemoteFunction:InvokeServer("Campfire", cframe, Vector3.new(0, 90, 0))
    end
    local campfire = toysFolder:FindFirstChild("Campfire")
    local burnPart = campfire:FindFirstChild("FirePlayerPart") or campfire.FirePlayerPart
    burnPart.Size = Vector3.new(7, 7, 7)
    burnPart.Position = part.Position
    task.wait(0.3)
    burnPart.Position = Vector3.new(0, -50, 0)
end

-[span_6](start_span)- 掴んでいる相手に特定の効果（毒やペイント）を与える[span_6](end_span)
local function grabHandler(grabType)
    while true do
        pcall(function()
            local child = workspace:FindFirstChild("GrabParts")
            if child then
                local grabPart = child:FindFirstChild("GrabPart")
                local grabbedPart = grabPart.WeldConstraint.Part1
                local head = grabbedPart.Parent:FindFirstChild("Head")
                if head then
                    -- 毒やペイントパーツを相手の頭の位置に移動させ続ける
                    -- (コード詳細は省略)
                end
            end
        end)
        wait()
    end
end

-[span_7](start_span)- 全員を燃やす「Fire All」[span_7](end_span)
local function fireAll()
    while true do
        pcall(function()
            -- キャンプファイアを自分の頭上に召喚し、その当たり判定を他プレイヤーに追従させる
            -- (コード詳細は省略)
        end)
        wait()
    end
end

-[span_8](start_span)- === UIの構築 (Shogai Hub部分) ===[span_8](end_span)
local Window = OrionLib:MakeWindow({
    Name = "Shogai Hub - Unknown ftap", 
    IntroText = "Welcome to Shogai Hub"
})

-[span_9](start_span)[span_10](start_span)- 掴み強化タブ[span_9](end_span)[span_10](end_span)
local GrabTab = Window:MakeTab({Name = "Grab", Icon = "rbxassetid://18624615643"})

GrabTab:AddSlider({
    Name = "Strength (投げ飛ばし強度)",
    Min = 500, Max = 10000, Default = 500,
    Callback = function(value) _G.strength = value end
})

GrabTab:AddToggle({
    Name = "Fire Grab (掴み発火)",
    Callback = function(enabled)
        if enabled then fireGrabCoroutine = coroutine.create(fireGrab); coroutine.resume(fireGrabCoroutine)
        else coroutine.close(fireGrabCoroutine) end
    end
})

-[span_11](start_span)[span_12](start_span)- 防御タブ[span_11](end_span)[span_12](end_span)
local DefenseTab = Window:MakeTab({Name = "Defense", Icon = "rbxassetid://18624604880"})

DefenseTab:AddToggle({
    Name = "Anti-Grab (掴み無効)",
    Callback = function(enabled)
        if enabled then
            autoStruggleCoroutine = RunService.Heartbeat:Connect(function()
                -- 掴まれた瞬間にStruggle(もがく)を実行し、自分を固定して脱出する
            end)
        else
            autoStruggleCoroutine:Disconnect()
        end
    end
})

DefenseTab:AddToggle({
    Name = "Anti-Explosion (爆発無効)",
    Callback = function(enabled)
        -- 爆発の衝撃を受けた際、自分のパーツをAnchoredにして吹き飛ばされないようにする
    end
})

OrionLib:Init()
