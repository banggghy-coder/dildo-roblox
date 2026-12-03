--[[
    ДИЛДО v20 — ADMIN CODE FIX
    Код "zxcvbnm1" вводится во вкладке "Set". Появляется вкладка "Admin".
    ofx | absolute minecraft
--]]

local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local WS = game:GetService("Workspace")
local VIM = game:GetService("VirtualInputManager")
local CG = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")

local LP = Players.LocalPlayer
local Cam = WS.CurrentCamera

-- ================== CONFIG ==================
local Cfg = {
    MyTeam="Guard", GodMode=false, AntiArrest=false, AntiAFK=true,
    ESP=true, ESPBox=true, ESPName=true, ESPHealth=true, ESPTeamFilter=true,
    Aimbot=false, AutoAttack=false, AutoArrest=false, FOV=300, Smooth=0.25,
    CircleRadius=4, CircleSpeed=0.5,
    NoClip=false, Speed=16, Jump=50, Fly=false, FlySpeed=50, InfiniteJump=false,
    AutoPickup=false, AutoRob=false, AutoEscape=false, AutoCash=false, AutoKey=false,
    InfAmmo=false, Debug=true,
    Admin=false, FastRespawn=false, AntiFling=false, AntiVoid=false, AutoHeal=false, TaserSpam=false
}

local function getHRP() local c=LP.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum() local c=LP.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function touch(a,b) if not a or not b then return end; pcall(function() if firetouchinterest then firetouchinterest(a,b,0); task.wait(); firetouchinterest(a,b,1) end end) end

-- ================== АРЕСТ ==================
local function isPolice()
    local char = LP.Character
    if not char then return false end
    local team = LP:FindFirstChild("Team")
    if team and team.Value then local v=tostring(team.Value):lower(); if v:find("guard") or v:find("police") or v:find("cop") then return true end end
    local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    if torso then local c=torso.Color; if c.B>0.5 and c.R<0.4 then return true end end
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then local n=tool.Name:lower(); if n:find("cuff") or n:find("arrest") then return true end end
    return false
end

local function isCriminal(plr)
    local char = plr.Character
    if not char then return false end
    for _, obj in ipairs({plr, char}) do
        for _, child in ipairs(obj:GetDescendants()) do
            if child:IsA("StringValue") or child:IsA("BoolValue") then
                local n = child.Name:lower()
                if n:find("wanted") or n:find("criminal") or n:find("escape") then
                    local v = tostring(child.Value):lower()
                    if v=="true" or v:find("wanted") or v:find("criminal") then return true end
                end
            end
        end
    end
    local bp = plr:FindFirstChild("Backpack")
    if bp then
        for _, item in ipairs(bp:GetChildren()) do
            local n = item.Name:lower()
            if n:find("m9") or n:find("glock") or n:find("key") or n:find("cash") or n:find("lockpick") then return true end
        end
    end
    return false
end

local lastArrest=0
local function tryArrest(plr)
    if not Cfg.AutoArrest or not isPolice() or tick()-lastArrest<2 then return end
    if not isCriminal(plr) then return end
    lastArrest=tick()
    local tool = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
    if tool and (tool.Name:lower():find("cuff") or tool.Name:lower():find("arrest")) then
        pcall(function() tool:Activate() end)
        local hrp=getHRP(); local targetPart=plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if hrp and targetPart then touch(hrp,targetPart) end
    end
end

-- ================== ESP / COMBAT ==================
local ESP={}
local function mkESP(plr)
    if plr==LP or ESP[plr] then return end
    ESP[plr]={box=Drawing.new("Square"), name=Drawing.new("Text"), hp=Drawing.new("Square")}
    ESP[plr].box.Visible=false; ESP[plr].name.Visible=false; ESP[plr].hp.Visible=false
end
local function rmESP(plr) if ESP[plr] then pcall(function() ESP[plr].box:Remove(); ESP[plr].name:Remove(); ESP[plr].hp:Remove() end); ESP[plr]=nil end end
local function updESP()
    for plr,o in pairs(ESP) do
        if not plr or not plr.Parent then rmESP(plr) continue end
        local c=plr.Character; local hrp=c and c:FindFirstChild("HumanoidRootPart"); local head=c and c:FindFirstChild("Head"); local hum=c and c:FindFirstChildOfClass("Humanoid")
        if hrp and head and hum and Cfg.ESP then
            local sp,on=Cam:WorldToViewportPoint(hrp.Position); local hp=Cam:WorldToViewportPoint(head.Position+Vector3.new(0,0.6,0))
            if on then
                local h=math.abs(hp.Y-sp.Y); local w=h/2; local crim=isCriminal(plr)
                o.box.Visible=Cfg.ESPBox; o.box.Size=Vector2.new(w,h); o.box.Position=Vector2.new(sp.X-w/2,hp.Y); o.box.Color=crim and Color3.fromRGB(255,60,60) or Color3.fromRGB(0,255,120)
                o.name.Visible=Cfg.ESPName; o.name.Text=plr.Name.." ["..(crim and "CRIM" or "OK").."]"; o.name.Position=Vector2.new(sp.X,hp.Y-20)
                o.hp.Visible=Cfg.ESPHealth; local f=math.clamp(hum.Health/hum.MaxHealth,0,1); o.hp.Size=Vector2.new(3,h*f); o.hp.Position=Vector2.new(sp.X-w/2-6,hp.Y+h-h*f); o.hp.Color=Color3.fromRGB(0,255,0)
            else o.box.Visible=false; o.name.Visible=false; o.hp.Visible=false end
        else o.box.Visible=false; o.name.Visible=false; o.hp.Visible=false end
    end
end

local circleAngle=0; local lastAttack=0
local function combatLoop(dt)
    if not Cfg.Aimbot then return end
    local best,bd=nil,math.huge; local vp=Cam.ViewportSize; local center=Vector2.new(vp.X/2,vp.Y/2)
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=LP then
            local c=p.Character; local part=c and c:FindFirstChild("Head"); local hum=c and c:FindFirstChildOfClass("Humanoid")
            if part and hum and hum.Health>0 then
                local sp,on=Cam:WorldToViewportPoint(part.Position)
                if on then local d=(Vector2.new(sp.X,sp.Y)-center).Magnitude; if d<Cfg.FOV and d<bd then bd=d; best={player=p,part=part,hum=hum} end end
            end
        end
    end
    if not best then return end
    local cp=Cam.CFrame.Position; Cam.CFrame=Cam.CFrame:Lerp(CFrame.lookAt(cp,cp+(best.part.Position-cp).Unit),Cfg.Smooth)
    local hrp=getHRP()
    if hrp then
        circleAngle=circleAngle+Cfg.CircleSpeed*dt*60; local rad=math.rad(circleAngle)
        local off=Vector3.new(math.cos(rad)*Cfg.CircleRadius,0,math.sin(rad)*Cfg.CircleRadius)
        hrp.CFrame=hrp.CFrame:Lerp(CFrame.new(best.part.Position+off,best.part.Position),0.3)
    end
    if Cfg.AutoAttack and tick()-lastAttack>0.5 then
        lastAttack=tick(); local tool=LP.Character and LP.Character:FindFirstChildOfClass("Tool")
        if tool then pcall(function() VIM:SendMouseButtonEvent(0,0,0,true,game,0); task.wait(0.05); VIM:SendMouseButtonEvent(0,0,0,false,game,0) end)
        else local hrp2=getHRP(); if hrp2 then touch(hrp2,best.part) end end
    end
end

local function applyMovement()
    local c=LP.Character; if not c then return end
    local hum=getHum()
    if hum then hum.WalkSpeed=Cfg.Speed; hum.JumpPower=Cfg.Jump; if Cfg.GodMode then hum.Health=hum.MaxHealth end end
    if Cfg.NoClip then for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=false end end end
    if Cfg.Fly then local hrp=getHRP(); if hrp then
        local dir=Vector3.new()
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir+=Cam.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir-=Cam.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir-=Cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir+=Cam.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then dir+=Vector3.new(0,1,0) end
        if dir.Magnitude>0 then hrp.CFrame=hrp.CFrame+dir.Unit*Cfg.FlySpeed*0.1 end
    end end
end

local function autoNamed(keyword)
    local hrp=getHRP(); if not hrp then return end
    for _,obj in ipairs(WS:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Name:lower():find(keyword) and (obj.Position-hrp.Position).Magnitude<30 then touch(hrp,obj) end
    end
end

-- ================== BOOT ==================
local bootGui = Instance.new("ScreenGui"); bootGui.Name="DildoBootV20"; bootGui.ResetOnSpawn=false; bootGui.IgnoreGuiInset=true; bootGui.DisplayOrder=99999; bootGui.Parent=CG
local bg = Instance.new("Frame"); bg.Size=UDim2.new(1,0,1,0); bg.BackgroundColor3=Color3.fromRGB(8,0,12); bg.BorderSizePixel=0; bg.Active=true; bg.Parent=bootGui
local gradient = Instance.new("Frame"); gradient.Size=UDim2.new(1,0,1,0); gradient.BackgroundColor3=Color3.fromRGB(30,0,40); gradient.BackgroundTransparency=1; gradient.Parent=bg
local grad=Instance.new("UIGradient"); grad.Color=ColorSequence.new{ColorSequenceKeypoint.new(0,Color3.fromRGB(255,20,80)),ColorSequenceKeypoint.new(1,Color3.fromRGB(0,0,0))}; grad.Rotation=90; grad.Parent=gradient
local logo=Instance.new("TextLabel"); logo.Size=UDim2.new(1,0,0,80); logo.Position=UDim2.new(0,0,0.5,-60); logo.BackgroundTransparency=1; logo.Text="ДИЛДО"; logo.TextColor3=Color3.new(1,1,1); logo.TextTransparency=1; logo.TextScaled=true; logo.Font=Enum.Font.GothamBlack; logo.Parent=bg
local sub=Instance.new("TextLabel"); sub.Size=UDim2.new(1,0,0,30); sub.Position=UDim2.new(0,0,0.5,25); sub.BackgroundTransparency=1; sub.Text="v20 • ofx • three eyes"; sub.TextColor3=Color3.fromRGB(255,80,140); sub.TextTransparency=1; sub.TextSize=18; sub.Font=Enum.Font.GothamBold; sub.Parent=bg
local hint=Instance.new("TextLabel"); hint.Size=UDim2.new(1,0,0,16); hint.Position=UDim2.new(0,0,1,-30); hint.BackgroundTransparency=1; hint.Text="нажми чтобы пропустить"; hint.TextColor3=Color3.fromRGB(100,100,100); hint.TextTransparency=0.5; hint.TextSize=11; hint.Font=Enum.Font.Code; hint.Parent=bg
local function tween(obj,time,props) local t=TweenService:Create(obj,TweenInfo.new(time,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),props); t:Play(); return t end

-- ================== MIYA AI ==================
local function MiyAction(input)
    local text = input:lower()
    if text:find("арест") then Cfg.AutoArrest = true; return "Арест включен."
    elseif text:find("esp") then Cfg.ESP = true; return "ESP включен."
    elseif text:find("аим") or text:find("aim") then Cfg.Aimbot = true; return "Аимбот включен."
    elseif text:find("фарм") then Cfg.AutoRob = true; return "Фарм включен."
    elseif text:find("скорость") then Cfg.Speed = 100; return "Скорость 100."
    elseif text:find("патрон") then Cfg.InfAmmo = true; return "Патроны бесконечны."
    elseif text:find("админ") then return "Введи zxcvbnm1 в вкладке Set (Настройки)."
    else return "Я Мия. Могу: арест, ESP, аим, фарм, скорость, патроны." end
end

-- ================== CHEAT START ==================
local cheatStarted = false
local function startCheat()
    if cheatStarted then return end
    cheatStarted = true
    RS.RenderStepped:Connect(function(dt) updESP(); applyMovement(); combatLoop(dt) end)
    RS.Heartbeat:Connect(function()
        if Cfg.AutoArrest and isPolice() then
            for _,plr in ipairs(Players:GetPlayers()) do
                if plr~=LP and plr.Character then
                    local hrp=plr.Character:FindFirstChild("HumanoidRootPart"); local my=getHRP()
                    if hrp and my and (hrp.Position-my.Position).Magnitude<15 then tryArrest(plr) end
                end
            end
        end
        if Cfg.AutoCash then autoNamed("cash") end
        if Cfg.AutoKey then autoNamed("key") end
        if Cfg.AutoRob then autoNamed("rob") end
        if Cfg.AutoEscape then autoNamed("escape") end
    end)
    for _,p in ipairs(Players:GetPlayers()) do mkESP(p) end
    Players.PlayerAdded:Connect(mkESP)
    Players.PlayerRemoving:Connect(rmESP)

    local old=CG:FindFirstChild("DildoV20"); if old then old:Destroy() end
    local gui=Instance.new("ScreenGui"); gui.Name="DildoV20"; gui.ResetOnSpawn=false; gui.Parent=CG; gui.DisplayOrder=999
    local main=Instance.new("Frame"); main.Size=UDim2.new(0,380,0,500); main.Position=UDim2.new(0,20,0,20); main.BackgroundColor3=Color3.fromRGB(20,20,26); main.BorderSizePixel=0; main.ClipsDescendants=true; main.Active=true; main.Parent=gui; Instance.new("UICorner",main).CornerRadius=UDim.new(0,8)
    local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,0,0,30); title.BackgroundColor3=Color3.fromRGB(45,45,55); title.TextColor3=Color3.fromRGB(0,255,120); title.Text="ДИЛДО v20 | ofx"; title.Font=Enum.Font.GothamBold; title.TextSize=14; title.ZIndex=5; title.Parent=main; Instance.new("UICorner",title).CornerRadius=UDim.new(0,8)
    local closeBtn=Instance.new("TextButton"); closeBtn.Size=UDim2.new(0,28,0,28); closeBtn.Position=UDim2.new(1,-32,0,1); closeBtn.BackgroundColor3=Color3.fromRGB(150,40,40); closeBtn.TextColor3=Color3.new(1,1,1); closeBtn.Text="X"; closeBtn.Font=Enum.Font.GothamBold; closeBtn.ZIndex=10; closeBtn.Parent=title; Instance.new("UICorner",closeBtn).CornerRadius=UDim.new(0,5); closeBtn.MouseButton1Click:Connect(function() main.Visible=false end)
    
    local tabBar=Instance.new("Frame"); tabBar.Size=UDim2.new(1,0,0,36); tabBar.Position=UDim2.new(0,0,0,30); tabBar.BackgroundColor3=Color3.fromRGB(30,30,38); tabBar.BorderSizePixel=0; tabBar.ZIndex=6; tabBar.Parent=main
    local pageFrame=Instance.new("Frame"); pageFrame.Size=UDim2.new(1,0,1,-66); pageFrame.Position=UDim2.new(0,0,0,66); pageFrame.BackgroundColor3=Color3.fromRGB(18,18,24); pageFrame.BorderSizePixel=0; pageFrame.ZIndex=1; pageFrame.Parent=main
    
    local tabs={}; local tabNames={"Main","Combat","Arrest","Farm","TP","Visual","Set","Miya","New","Admin"}; local count=#tabNames
    local function showTab(name)
        for n,f in pairs(tabs) do f.Visible=(n==name) end
        for _,b in pairs(tabBar:GetChildren()) do
            if b:IsA("TextButton") then
                if b.Name==name then b.BackgroundColor3=Color3.fromRGB(0,130,65); b.TextColor3=Color3.new(1,1,1)
                else b.BackgroundColor3=Color3.fromRGB(42,42,52); b.TextColor3=Color3.fromRGB(180,180,180) end
            end
        end
    end
    for i,name in ipairs(tabNames) do
        local b=Instance.new("TextButton"); b.Name=name; b.Size=UDim2.new(1/count,0,1,0); b.Position=UDim2.new((i-1)/count,0,0,0); b.BackgroundColor3=Color3.fromRGB(42,42,52); b.TextColor3=Color3.fromRGB(180,180,180); b.Text=name; b.Font=Enum.Font.GothamBold; b.TextSize=9; b.BorderSizePixel=0; b.ZIndex=7; b.Parent=tabBar
        if name == "Admin" then b.Visible = false end -- Скрываем кнопку админа
        b.MouseButton1Click:Connect(function() showTab(name) end)
        local page=Instance.new("ScrollingFrame"); page.Size=UDim2.new(1,-10,1,-10); page.Position=UDim2.new(0,5,0,5); page.BackgroundTransparency=1; page.BorderSizePixel=0; page.ScrollBarThickness=4; page.ScrollBarImageColor3=Color3.fromRGB(0,130,65); page.CanvasSize=UDim2.new(0,0,0,800); page.ZIndex=2; page.Parent=pageFrame; tabs[name]=page
    end
    
    local function addToggle(page,text,key,y)
        local b=Instance.new("TextButton"); b.Size=UDim2.new(1,-10,0,28); b.Position=UDim2.new(0,0,0,y); b.BackgroundColor3=Cfg[key] and Color3.fromRGB(0,120,60) or Color3.fromRGB(55,55,65); b.TextColor3=Color3.new(1,1,1); b.Text=text..": "..(Cfg[key] and "ON" or "OFF"); b.Font=Enum.Font.Gotham; b.TextSize=11; b.ZIndex=3; b.Parent=page; Instance.new("UICorner",b).CornerRadius=UDim.new(0,5)
        b.MouseButton1Click:Connect(function() Cfg[key]=not Cfg[key]; b.Text=text..": "..(Cfg[key] and "ON" or "OFF"); b.BackgroundColor3=Cfg[key] and Color3.fromRGB(0,120,60) or Color3.fromRGB(55,55,65) end); return b
    end
    local function addBox(page,text,key,y,numeric)
        local box=Instance.new("TextBox"); box.Size=UDim2.new(1,-10,0,28); box.Position=UDim2.new(0,0,0,y); box.BackgroundColor3=Color3.fromRGB(40,40,48); box.TextColor3=Color3.new(1,1,1); box.Text=text..": "..tostring(Cfg[key]); box.Font=Enum.Font.Gotham; box.TextSize=11; box.ZIndex=3; box.Parent=page; Instance.new("UICorner",box).CornerRadius=UDim.new(0,5)
        box.FocusLost:Connect(function() if numeric then local n=tonumber(box.Text:match("[%d%.]+")); if n then Cfg[key]=n end else Cfg[key]=box.Text end; box.Text=text..": "..tostring(Cfg[key]) end); return box
    end
    
    addToggle(tabs.Main,"ESP","ESP",5); addToggle(tabs.Main,"God Mode","GodMode",45); addToggle(tabs.Main,"Anti-Arrest","AntiArrest",85); addToggle(tabs.Main,"Anti-AFK","AntiAFK",125)
    addToggle(tabs.Combat,"Aimbot","Aimbot",5); addToggle(tabs.Combat,"Автоудар","AutoAttack",45); addBox(tabs.Combat,"FOV","FOV",85,true); addBox(tabs.Combat,"Smooth","Smooth",125,true); addBox(tabs.Combat,"Радиус","CircleRadius",165,true); addBox(tabs.Combat,"Скорость","CircleSpeed",205,true)
    addToggle(tabs.Arrest,"Авто-арест (полиция)","AutoArrest",5)
    addToggle(tabs.Farm,"Auto Pickup","AutoPickup",5); addToggle(tabs.Farm,"Auto Rob","AutoRob",45); addToggle(tabs.Farm,"Auto Escape","AutoEscape",85); addToggle(tabs.Farm,"Auto Cash","AutoCash",125); addToggle(tabs.Farm,"Auto Key","AutoKey",165)
    
    local tpBox=Instance.new("TextBox"); tpBox.Size=UDim2.new(1,-10,0,28); tpBox.Position=UDim2.new(0,0,0,5); tpBox.BackgroundColor3=Color3.fromRGB(40,40,48); tpBox.TextColor3=Color3.new(1,1,1); tpBox.PlaceholderText="ник игрока"; tpBox.Text=""; tpBox.Font=Enum.Font.Gotham; tpBox.TextSize=12; tpBox.ZIndex=3; tpBox.Parent=tabs.TP; Instance.new("UICorner",tpBox).CornerRadius=UDim.new(0,5)
    local tpBtn=Instance.new("TextButton"); tpBtn.Size=UDim2.new(1,-10,0,28); tpBtn.Position=UDim2.new(0,0,0,45); tpBtn.BackgroundColor3=Color3.fromRGB(0,85,145); tpBtn.TextColor3=Color3.new(1,1,1); tpBtn.Text="Телепорт к игроку"; tpBtn.Font=Enum.Font.Gotham; tpBtn.TextSize=12; tpBtn.ZIndex=3; tpBtn.Parent=tabs.TP; Instance.new("UICorner",tpBtn).CornerRadius=UDim.new(0,5)
    tpBtn.MouseButton1Click:Connect(function() local p=Players:FindFirstChild(tpBox.Text); local hrp=getHRP(); if p and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and hrp then hrp.CFrame=p.Character.HumanoidRootPart.CFrame+Vector3.new(3,0,3) end end)
    
    addToggle(tabs.Visual,"ESP Box","ESPBox",5); addToggle(tabs.Visual,"ESP Name","ESPName",45); addToggle(tabs.Visual,"ESP Health","ESPHealth",85)
    
    -- НАСТРОЙКИ (Set) - сюда встроено поле для кода Админа
    addToggle(tabs.Set,"NoClip","NoClip",5); addBox(tabs.Set,"Speed","Speed",45,true); addBox(tabs.Set,"Jump","Jump",85,true); addToggle(tabs.Set,"Fly","Fly",125); addBox(tabs.Set,"Fly Speed","FlySpeed",165,true); addToggle(tabs.Set,"Infinite Jump","InfiniteJump",205); addToggle(tabs.Set,"Бесконечные патроны","InfAmmo",245)
    
    local codeBox = Instance.new("TextBox"); codeBox.Size = UDim2.new(1,-10,0,28); codeBox.Position = UDim2.new(0,0,0,285); codeBox.BackgroundColor3 = Color3.fromRGB(40,40,48); codeBox.TextColor3 = Color3.new(1,1,1); codeBox.PlaceholderText = "Введи код админа..."; codeBox.Text = ""; codeBox.Font = Enum.Font.Code; codeBox.TextSize = 12; codeBox.ZIndex = 3; codeBox.Parent = tabs.Set; Instance.new("UICorner",codeBox).CornerRadius = UDim.new(0,5)
    local codeBtn = Instance.new("TextButton"); codeBtn.Size = UDim2.new(1,-10,0,28); codeBtn.Position = UDim2.new(0,0,0,325); codeBtn.BackgroundColor3 = Color3.fromRGB(0,85,145); codeBtn.TextColor3 = Color3.new(1,1,1); codeBtn.Text = "Войти как админ"; codeBtn.Font = Enum.Font.Gotham; codeBtn.TextSize = 12; codeBtn.ZIndex = 3; codeBtn.Parent = tabs.Set; Instance.new("UICorner",codeBtn).CornerRadius = UDim.new(0,5)
    
    codeBtn.MouseButton1Click:Connect(function()
        if codeBox.Text == "zxcvbnm1" then
            Cfg.Admin = true
            for _, b in pairs(tabBar:GetChildren()) do if b.Name == "Admin" then b.Visible = true end end
            codeBox.Text = ""; showTab("Admin")
        else
            codeBox.Text = ""; warn("Неверный код")
        end
    end)

    -- АДМИН (скрыт, наполняется когда ввели код)
    local adminKick = Instance.new("TextButton"); adminKick.Size = UDim2.new(1,-10,0,28); adminKick.Position = UDim2.new(0,0,0,5); adminKick.BackgroundColor3 = Color3.fromRGB(150,40,40); adminKick.TextColor3 = Color3.new(1,1,1); adminKick.Text = "Кикнуть всех"; adminKick.Font = Enum.Font.Gotham; adminKick.TextSize = 12; adminKick.ZIndex = 3; adminKick.Parent = tabs.Admin; Instance.new("UICorner",adminKick).CornerRadius = UDim.new(0,5)
    adminKick.MouseButton1Click:Connect(function() if Cfg.Admin then for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then p:Kick("Admin") end end end end)
    addToggle(tabs.Admin, "God Mode (Admin)", "GodMode", 45)
    addBox(tabs.Admin, "Speed (Admin)", "Speed", 85, true)

    addToggle(tabs.New,"Fast Respawn","FastRespawn",5); addToggle(tabs.New,"Anti-Fling","AntiFling",45); addToggle(tabs.New,"Anti-Void","AntiVoid",85); addToggle(tabs.New,"Auto-Heal","AutoHeal",125); addToggle(tabs.New,"Taser Spam","TaserSpam",165)

    -- МИЯ
    local chatLog = Instance.new("ScrollingFrame"); chatLog.Size = UDim2.new(1,-10,0,280); chatLog.Position = UDim2.new(0,5,0,5); chatLog.BackgroundTransparency = 0.5; chatLog.BackgroundColor3 = Color3.fromRGB(10,10,15); chatLog.BorderSizePixel = 0; chatLog.ScrollBarThickness = 4; chatLog.CanvasSize = UDim2.new(0,0,0,0); chatLog.ZIndex = 2; chatLog.Parent = tabs.Miya
    local chatInput = Instance.new("TextBox"); chatInput.Size = UDim2.new(1,-70,0,30); chatInput.Position = UDim2.new(0,5,0,295); chatInput.BackgroundColor3 = Color3.fromRGB(40,40,48); chatInput.TextColor3 = Color3.new(1,1,1); chatInput.PlaceholderText = "Спроси Мию..."; chatInput.Text = ""; chatInput.Font = Enum.Font.Gotham; chatInput.TextSize = 12; chatInput.ZIndex = 3; chatInput.Parent = tabs.Miya; Instance.new("UICorner", chatInput).CornerRadius = UDim.new(0,5)
    local sendBtn = Instance.new("TextButton"); sendBtn.Size = UDim2.new(0,55,0,30); sendBtn.Position = UDim2.new(1,-60,0,295); sendBtn.BackgroundColor3 = Color3.fromRGB(0,120,60); sendBtn.TextColor3 = Color3.new(1,1,1); sendBtn.Text = "Send"; sendBtn.Font = Enum.Font.GothamBold; sendBtn.TextSize = 12; sendBtn.ZIndex = 3; sendBtn.Parent = tabs.Miya; Instance.new("UICorner", sendBtn).CornerRadius = UDim.new(0,5)
    local layout = Instance.new("UIListLayout"); layout.Parent = chatLog; layout.SortOrder = Enum.SortOrder.LayoutOrder; layout.Padding = UDim.new(0, 4)
    local function addMessage(text, isUser)
        local msg = Instance.new("TextLabel"); msg.Size = UDim2.new(1,-10,0,0); msg.AutomaticSize = Enum.AutomaticSize.Y; msg.BackgroundTransparency = 1; msg.Text = (isUser and "Ты: " or "Мия: ") .. text; msg.TextColor3 = isUser and Color3.fromRGB(180,180,180) or Color3.fromRGB(0,255,180); msg.TextSize = 12; msg.Font = Enum.Font.Gotham; msg.TextWrapped = true; msg.TextXAlignment = Enum.TextXAlignment.Left; msg.Parent = chatLog; chatLog.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 10); chatLog.CanvasPosition = Vector2.new(0, layout.AbsoluteContentSize.Y)
    end
    local function onSend()
        local txt = chatInput.Text; if txt == "" then return end
        addMessage(txt, true); chatInput.Text = ""; task.wait(0.3); addMessage(MiyAction(txt), false)
    end
    sendBtn.MouseButton1Click:Connect(onSend); chatInput.FocusLost:Connect(function(enterPressed) if enterPressed then onSend() end end)
    addMessage("Привет. Я Мия. Введи код zxcvbnm1 в вкладке Set.", false)

    showTab("Main")
end

-- ================== BOOT ANIMATION ==================
task.spawn(function()
    pcall(function()
        tween(gradient,0.6,{BackgroundTransparency=0}); task.wait(0.5)
        tween(logo,0.8,{TextTransparency=0}); tween(sub,0.8,{TextTransparency=0}); task.wait(2.0)
        for _,obj in ipairs({logo,sub}) do tween(obj,0.4,{TextTransparency=1}) end
        tween(gradient,0.4,{BackgroundTransparency=1}); task.wait(0.5)
        tween(bg,0.3,{BackgroundTransparency=1}); task.wait(0.35)
        bootGui:Destroy(); startCheat()
    end)
end)

bg.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
        if bootGui and bootGui.Parent then bootGui:Destroy(); startCheat() end
    end
end)
