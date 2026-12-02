--// CLANMERY AUTH GATE
-- Проверка ключа выполняется ДО запуска основного скрипта.
local AUTH_API = "https://clanmery-key-system.18killov.workers.dev"

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local function getRequestFunction()
    if type(request) == "function" then return request end
    if type(http_request) == "function" then return http_request end
    if syn and type(syn.request) == "function" then return syn.request end
    if http and type(http.request) == "function" then return http.request end
    return nil
end

local httpRequest = getRequestFunction()
local authGuiParent
pcall(function()
    authGuiParent = (gethui and gethui()) or game:GetService("CoreGui")
end)
if not authGuiParent then
    authGuiParent = LocalPlayer:WaitForChild("PlayerGui")
end

local oldAuthGui = authGuiParent:FindFirstChild("ClanmeryAuth")
if oldAuthGui then oldAuthGui:Destroy() end

local authGui = Instance.new("ScreenGui")
authGui.Name = "ClanmeryAuth"
authGui.ResetOnSpawn = false
authGui.IgnoreGuiInset = true
authGui.Parent = authGuiParent

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(360, 220)
panel.Position = UDim2.new(0.5, -180, 0.5, -110)
panel.BackgroundColor3 = Color3.fromRGB(19, 20, 27)
panel.BorderSizePixel = 0
panel.Parent = authGui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(65, 61, 105)
stroke.Thickness = 1
stroke.Parent = panel

local function makeLabel(text, pos, size, fontSize, color)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = pos
    label.Size = size
    label.Font = Enum.Font.Gotham
    label.TextSize = fontSize
    label.TextColor3 = color
    label.Text = text
    label.Parent = panel
    return label
end

makeLabel("CLANMERY  |  KEY SYSTEM", UDim2.fromOffset(18, 14), UDim2.new(1, -36, 0, 25), 15, Color3.fromRGB(235, 237, 245)).Font = Enum.Font.GothamBold
makeLabel("Введи ключ, чтобы запустить скрипт", UDim2.fromOffset(18, 43), UDim2.new(1, -36, 0, 20), 11, Color3.fromRGB(145, 149, 170))

local keyBox = Instance.new("TextBox")
keyBox.Position = UDim2.fromOffset(18, 72)
keyBox.Size = UDim2.new(1, -36, 0, 36)
keyBox.BackgroundColor3 = Color3.fromRGB(31, 33, 43)
keyBox.BorderSizePixel = 0
keyBox.PlaceholderText = "CLAN-..."
keyBox.Text = ""
keyBox.ClearTextOnFocus = false
keyBox.Font = Enum.Font.Gotham
keyBox.TextSize = 12
keyBox.TextColor3 = Color3.fromRGB(240, 240, 245)
keyBox.PlaceholderColor3 = Color3.fromRGB(120, 124, 145)
keyBox.Parent = panel
Instance.new("UICorner", keyBox).CornerRadius = UDim.new(0, 6)

local function makeButton(text, pos, size)
    local button = Instance.new("TextButton")
    button.Position = pos
    button.Size = size
    button.BackgroundColor3 = Color3.fromRGB(111, 96, 220)
    button.BorderSizePixel = 0
    button.Text = text
    button.Font = Enum.Font.GothamBold
    button.TextSize = 11
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.AutoButtonColor = true
    button.Parent = panel
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)
    return button
end

local verifyButton = makeButton("ПРОВЕРИТЬ КЛЮЧ", UDim2.fromOffset(18, 119), UDim2.new(1, -36, 0, 34))
local getKeyButton = makeButton("ПОЛУЧИТЬ КЛЮЧ", UDim2.fromOffset(18, 160), UDim2.new(1, -36, 0, 28))
getKeyButton.BackgroundColor3 = Color3.fromRGB(43, 46, 60)

local statusLabel = makeLabel("Статус: ожидание ключа", UDim2.fromOffset(18, 192), UDim2.new(1, -36, 0, 18), 10, Color3.fromRGB(160, 164, 183))
statusLabel.TextXAlignment = Enum.TextXAlignment.Left

local authorized = false
local busy = false

local function setStatus(message, isError)
    statusLabel.Text = message
    statusLabel.TextColor3 = isError and Color3.fromRGB(240, 105, 115) or Color3.fromRGB(160, 210, 170)
end

local function sendRequest(options)
    if not httpRequest then
        return nil, "Executor не поддерживает HTTP-запросы"
    end

    local ok, response = pcall(function()
        return httpRequest(options)
    end)

    if not ok or type(response) ~= "table" then
        return nil, "Не удалось связаться с сервером"
    end

    local body = response.Body or response.body
    if type(body) ~= "string" then
        return nil, "Сервер вернул пустой ответ"
    end

    local decodedOk, decoded = pcall(function()
        return HttpService:JSONDecode(body)
    end)

    if not decodedOk or type(decoded) ~= "table" then
        return nil, "Некорректный ответ сервера"
    end

    return decoded
end

verifyButton.MouseButton1Click:Connect(function()
    if busy or authorized then return end

    local enteredKey = tostring(keyBox.Text or ""):gsub("%s+", "")
    if enteredKey == "" then
        setStatus("Сначала введи ключ", true)
        return
    end

    busy = true
    verifyButton.Text = "ПРОВЕРКА..."
    setStatus("Связываюсь с сервером...", false)

    task.spawn(function()
        local result, err = sendRequest({
            Url = AUTH_API .. "/api/verify",
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = HttpService:JSONEncode({ key = enteredKey })
        })

        busy = false
        verifyButton.Text = "ПРОВЕРИТЬ КЛЮЧ"

        if not result then
            setStatus(err or "Ошибка соединения", true)
            return
        end

        if result.valid == true then
            authorized = true
            setStatus("Ключ принят. Запускаю Clanmery...", false)
            task.wait(0.5)
            authGui:Destroy()
        else
            setStatus("Ключ неверный или срок истёк", true)
        end
    end)
end)

getKeyButton.MouseButton1Click:Connect(function()
    if busy or authorized then return end

    busy = true
    getKeyButton.Text = "СОЗДАЮ ССЫЛКУ..."
    setStatus("Создаю персональную ссылку...", false)

    task.spawn(function()
        local session, err = sendRequest({
            Url = AUTH_API .. "/api/start",
            Method = "GET"
        })

        if not session or session.success ~= true or type(session.url) ~= "string" or type(session.puid) ~= "string" then
            busy = false
            getKeyButton.Text = "ПОЛУЧИТЬ КЛЮЧ"
            setStatus(err or "Не удалось создать ссылку", true)
            return
        end

        local copied = false
        pcall(function()
            if setclipboard then
                setclipboard(session.url)
                copied = true
            elseif toclipboard then
                toclipboard(session.url)
                copied = true
            end
        end)

        if not copied then
            keyBox.Text = session.url
            setStatus("Скопируй ссылку из поля и открой в браузере", false)
        else
            setStatus("Ссылка скопирована. Открой её в браузере и выполни задание.", false)
        end

        getKeyButton.Text = "ОЖИДАНИЕ ЗАДАНИЯ..."

        -- Проверяем статус сессии каждые 3 секунды, максимум 30 минут.
        for attempt = 1, 600 do
            task.wait(3)

            local status = sendRequest({
                Url = AUTH_API .. "/api/status?puid=" .. session.puid,
                Method = "GET"
            })

            if status and status.status == "completed" and type(status.key) == "string" then
                keyBox.Text = status.key
                busy = false
                getKeyButton.Text = "ПОЛУЧИТЬ КЛЮЧ"
                setStatus("Ключ получен. Нажми «ПРОВЕРИТЬ КЛЮЧ».", false)
                return
            elseif status and status.status == "not_found" then
                busy = false
                getKeyButton.Text = "ПОЛУЧИТЬ КЛЮЧ"
                setStatus("Сессия истекла. Создай новую ссылку.", true)
                return
            end

            if attempt % 10 == 0 then
                setStatus("Жду завершения задания LootLabs...", false)
            end
        end

        busy = false
        getKeyButton.Text = "ПОЛУЧИТЬ КЛЮЧ"
        setStatus("Время ожидания истекло. Попробуй получить новую ссылку.", true)
    end)
end)

-- Основной код Clanmery не выполняется, пока сервер не подтвердит ключ.
repeat
    task.wait(0.1)
until authorized

--// END CLANMERY AUTH GATE

--[[
    Clanmery | MM2
    Открыть/скрыть меню: RightShift
    Fly по умолчанию: F (WASD + Space / LeftCtrl)
]]

if getgenv and getgenv().Clanmery_Unload then
	pcall(getgenv().Clanmery_Unload)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LP = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local guiParent
pcall(function()
	guiParent = (gethui and gethui()) or CoreGui
end)
if not guiParent then
	guiParent = LP:WaitForChild("PlayerGui")
end

--// Конфиг функций
local S = {
	Running = true,
	-- Визуалы / ESP
	ESP = false,
	ESPNames = true,
	ESPDist = true,
	ESPGunDrop = true,
	ESPFillTrans = 0.65,
	-- Аим и бой
	Aim = false,
	SilentAim = false,
	AimMode = "Авто",
	AimPart = "Head",
	FOV = 150,
	Smooth = 45,
	ShowFOV = true,
	RMBOnly = true,
	WallCheck = true,
	AimPrediction = 0.08,
	-- Подбор пистолета и Kill All
	AutoGunPickup = false,
	GunReturnPos = true,
	GunPickupDelay = 0.14,
	KillAllActive = false,
	KillStepDelay = 0.05,
	KillHitsPerTarget = 3,
	KillReturnPos = true,
	-- Движение
	Speed = false,
	SpeedValue = 32,
	Fly = false,
	FlySpeed = 60,
	Noclip = false,
	-- Автофарм
	AutoFarm = false,
	FarmMode = "Ближайшие", -- "Ближайшие" | "По кругу" | "Случайные"
	FarmSpeed = 30,
	FarmNoclip = true,
	FarmDelay = 0.08,
	FarmHeightOffset = 1.4,
	FarmMaxCoins = 0, -- 0 = без лимита
	FarmAutoStopOnFull = true,
	FarmReturnPos = false,
	FarmBagLimit = 40,
	Collected = 0,
}

local Binds = {
	Menu = Enum.KeyCode.RightShift,
	Fly = Enum.KeyCode.F,
	KillAll = nil,
	AutoGun = nil,
	AutoFarm = nil,
	Noclip = nil,
	Speed = nil,
	SilentAim = nil,
}

local connections = {}
local function Connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(connections, c)
	return c
end

--// Спокойная тёмная палитра без лишнего глянца
local C = {
	bg = Color3.fromRGB(16, 17, 22),
	rail = Color3.fromRGB(20, 21, 28),
	card = Color3.fromRGB(26, 28, 36),
	cardHover = Color3.fromRGB(32, 34, 44),
	line = Color3.fromRGB(42, 45, 58),
	accent = Color3.fromRGB(124, 108, 242),
	accentSoft = Color3.fromRGB(154, 142, 250),
	text = Color3.fromRGB(235, 237, 245),
	muted = Color3.fromRGB(134, 140, 162),
	off = Color3.fromRGB(50, 53, 68),
	murder = Color3.fromRGB(224, 72, 92),
	sheriff = Color3.fromRGB(72, 165, 224),
	innocent = Color3.fromRGB(68, 194, 138),
	gold = Color3.fromRGB(228, 178, 64),
}

local function New(class, props, children)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	for _, ch in ipairs(children or {}) do
		ch.Parent = inst
	end
	return inst
end

local function Corner(r)
	return New("UICorner", { CornerRadius = UDim.new(0, r or 8) })
end

local function Border(color, thickness, tr)
	return New("UIStroke", {
		Color = color or C.line,
		Thickness = thickness or 1,
		Transparency = tr or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function getChar() return LP.Character end
local function getHum()
	local c = getChar()
	return c and c:FindFirstChildOfClass("Humanoid")
end
local function getHRP()
	local c = getChar()
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function getRole(plr)
	local char = plr.Character
	local bp = plr:FindFirstChild("Backpack")
	local function has(name)
		return (char and char:FindFirstChild(name)) or (bp and bp:FindFirstChild(name))
	end
	if has("Knife") then return "Убийца", C.murder end
	if has("Gun") then return "Шериф", C.sheriff end
	return "Мирный", C.innocent
end

--// GUI
local gui = New("ScreenGui", {
	Name = "ClanmeryUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = guiParent,
})

local fovCircle = New("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Size = UDim2.fromOffset(S.FOV * 2, S.FOV * 2),
	Visible = false,
	Parent = gui,
}, {
	Corner(999),
	Border(C.accentSoft, 1.2, 0.35),
})

local notifStack = New("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -16, 1, -16),
	Size = UDim2.fromOffset(265, 220),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	New("UIListLayout", {
		Padding = UDim.new(0, 6),
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local function Notify(msg, col)
	local accentCol = col or C.accent
	local item = New("Frame", {
		Size = UDim2.fromOffset(256, 36),
		BackgroundColor3 = C.card,
		ClipsDescendants = true,
		Parent = notifStack,
	}, {
		Corner(8),
		Border(C.line, 1, 0.2),
		New("Frame", {
			Size = UDim2.new(0, 3, 1, 0),
			BackgroundColor3 = accentCol,
			BorderSizePixel = 0,
		}),
		New("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 11, 0, 0),
			Size = UDim2.new(1, -16, 1, 0),
			Text = msg,
			TextColor3 = C.text,
			Font = Enum.Font.GothamMedium,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}),
	})
	item.Position = UDim2.new(1, 40, 0, 0)
	TweenService:Create(item, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Position = UDim2.new(0, 0, 0, 0),
	}):Play()
	task.delay(2.4, function()
		if not item.Parent then return end
		local out = TweenService:Create(item, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
			Position = UDim2.new(1, 40, 0, 0),
			BackgroundTransparency = 1,
		})
		out:Play()
		out.Completed:Wait()
		if item.Parent then item:Destroy() end
	end)
end

--// Плавная загрузка Clanmery при старте
local function runBootAnimation(doneCb)
	local boot = New("Frame", {
		Name = "ClanmeryBoot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(280, 92),
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 40,
		Parent = gui,
	}, {
		Corner(10),
	})
	local bStroke = Border(C.line, 1, 1)
	bStroke.Parent = boot

	local brand = New("TextLabel", {
		Position = UDim2.new(0, 18, 0, 16),
		Size = UDim2.new(1, -36, 0, 22),
		BackgroundTransparency = 1,
		Text = "Clanmery",
		Font = Enum.Font.GothamBold,
		TextSize = 17,
		TextColor3 = C.text,
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 41,
		Parent = boot,
	})

	local sub = New("TextLabel", {
		Position = UDim2.new(0, 18, 0, 38),
		Size = UDim2.new(1, -36, 0, 16),
		BackgroundTransparency = 1,
		Text = "Подготовка модулей...",
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = C.muted,
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 41,
		Parent = boot,
	})

	local track = New("Frame", {
		Position = UDim2.new(0, 18, 1, -20),
		Size = UDim2.new(1, -36, 0, 3),
		BackgroundColor3 = C.off,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 41,
		Parent = boot,
	}, { Corner(2) })

	local fill = New("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = C.accent,
		BorderSizePixel = 0,
		ZIndex = 42,
		Parent = track,
	}, { Corner(2) })

	task.spawn(function()
		boot.Position = UDim2.new(0.5, 0, 0.5, 10)
		TweenService:Create(boot, TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 0,
		}):Play()
		TweenService:Create(bStroke, TweenInfo.new(0.24), { Transparency = 0 }):Play()
		TweenService:Create(brand, TweenInfo.new(0.22), { TextTransparency = 0 }):Play()
		TweenService:Create(sub, TweenInfo.new(0.22), { TextTransparency = 0 }):Play()
		TweenService:Create(track, TweenInfo.new(0.22), { BackgroundTransparency = 0 }):Play()

		task.wait(0.14)
		sub.Text = "Проверка окружения и биндов..."
		TweenService:Create(fill, TweenInfo.new(0.26, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Size = UDim2.new(0.55, 0, 1, 0),
		}):Play()
		task.wait(0.26)

		sub.Text = "Готово"
		TweenService:Create(fill, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Size = UDim2.new(1, 0, 1, 0),
		}):Play()
		task.wait(0.24)

		TweenService:Create(boot, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
			Position = UDim2.new(0.5, 0, 0.5, -8),
			BackgroundTransparency = 1,
		}):Play()
		TweenService:Create(bStroke, TweenInfo.new(0.18), { Transparency = 1 }):Play()
		TweenService:Create(brand, TweenInfo.new(0.16), { TextTransparency = 1 }):Play()
		TweenService:Create(sub, TweenInfo.new(0.16), { TextTransparency = 1 }):Play()
		TweenService:Create(track, TweenInfo.new(0.16), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(fill, TweenInfo.new(0.16), { BackgroundTransparency = 1 }):Play()
		task.wait(0.2)
		if boot.Parent then boot:Destroy() end
		if doneCb then doneCb() end
	end)
end

--// Главное окно Clanmery
local main = New("Frame", {
	Name = "ClanmeryMain",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(630, 425),
	BackgroundColor3 = C.bg,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
	Parent = gui,
}, {
	Corner(10),
	Border(C.line, 1, 0),
})

local header = New("Frame", {
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundColor3 = C.rail,
	BorderSizePixel = 0,
	Parent = main,
}, {
	New("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = C.line,
		BorderSizePixel = 0,
	}),
})

New("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 16, 0, 6),
	Size = UDim2.new(0, 150, 0, 20),
	Text = "Clanmery",
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	TextColor3 = C.text,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = header,
})

local roleSubtitle = New("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 16, 0, 24),
	Size = UDim2.new(1, -120, 0, 15),
	Text = "Роль: определение...  ·  RightShift — меню",
	RichText = true,
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextColor3 = C.muted,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = header,
})

local function WinBtn(txt, xOffset, hoverCol)
	local b = New("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, xOffset, 0.5, 0),
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = C.card,
		Text = txt,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = C.muted,
		AutoButtonColor = false,
		Parent = header,
	}, { Corner(6), Border(C.line, 1, 0.2) })
	b.MouseEnter:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.12), {
			BackgroundColor3 = hoverCol or C.cardHover,
			TextColor3 = C.text,
		}):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.12), {
			BackgroundColor3 = C.card,
			TextColor3 = C.muted,
		}):Play()
	end)
	return b
end

local closeBtn = WinBtn("×", -12, Color3.fromRGB(165, 48, 64))
local miniBtn = WinBtn("–", -44, C.cardHover)

do
	local dragging, dragStart, startPos
	Connect(header.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = i.Position
			startPos = main.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	Connect(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

local body = New("Frame", {
	Position = UDim2.new(0, 0, 0, 44),
	Size = UDim2.new(1, 0, 1, -44),
	BackgroundTransparency = 1,
	Parent = main,
})

New("Frame", {
	Position = UDim2.new(0, 156, 0, 0),
	Size = UDim2.new(0, 1, 1, 0),
	BackgroundColor3 = C.line,
	BorderSizePixel = 0,
	ZIndex = 4,
	Parent = body,
})

local sidebar = New("ScrollingFrame", {
	Size = UDim2.new(0, 156, 1, 0),
	BackgroundColor3 = C.rail,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = C.accent,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = body,
}, {
	New("UIListLayout", {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}),
	New("UIPadding", {
		PaddingTop = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 10),
	}),
})

local content = New("Frame", {
	Position = UDim2.new(0, 157, 0, 0),
	Size = UDim2.new(1, -157, 1, 0),
	BackgroundTransparency = 1,
	Parent = body,
})

--// Вкладки
local pages, tabButtons, tabIndicators, tabLabels = {}, {}, {}, {}

local function SelectTab(name)
	for n, page in pairs(pages) do
		page.Visible = (n == name)
	end
	for n, btn in pairs(tabButtons) do
		local active = (n == name)
		TweenService:Create(btn, TweenInfo.new(0.14), {
			BackgroundColor3 = active and C.card or C.rail,
		}):Play()
		if tabLabels[n] then
			TweenService:Create(tabLabels[n], TweenInfo.new(0.14), {
				TextColor3 = active and C.text or C.muted,
			}):Play()
		end
		if tabIndicators[n] then
			TweenService:Create(tabIndicators[n], TweenInfo.new(0.14), {
				Size = active and UDim2.new(0, 2, 0, 16) or UDim2.new(0, 2, 0, 0),
				BackgroundTransparency = active and 0 or 1,
			}):Play()
		end
	end
end

local function AddTab(name, order)
	local btn = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = C.rail,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order,
		ZIndex = 2,
		Parent = sidebar,
	}, { Corner(7) })

	local ind = New("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.new(0, 2, 0, 0),
		BackgroundColor3 = C.accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = btn,
	}, { Corner(1) })

	local lbl = New("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0, 0),
		Size = UDim2.new(1, -16, 1, 0),
		Text = name,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = C.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
		Parent = btn,
	})

	btn.MouseEnter:Connect(function()
		if pages[name] and not pages[name].Visible then
			TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = C.cardHover }):Play()
		end
	end)
	btn.MouseLeave:Connect(function()
		if pages[name] and not pages[name].Visible then
			TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = C.rail }):Play()
		end
	end)

	local page = New("ScrollingFrame", {
		Size = UDim2.new(1, -6, 1, -6),
		Position = UDim2.new(0, 3, 0, 3),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = C.accent,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Visible = false,
		Parent = content,
	}, {
		New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		New("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10) }),
	})

	pages[name] = page
	tabButtons[name] = btn
	tabIndicators[name] = ind
	tabLabels[name] = lbl

	btn.MouseButton1Click:Connect(function()
		SelectTab(name)
	end)
	return page
end

--// UI-элементы
local function Section(page, text)
	return New("TextLabel", {
		Size = UDim2.new(1, -4, 0, 18),
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = C.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = page,
	})
end

local function Toggle(page, text, default, cb)
	local frame = New("Frame", {
		Size = UDim2.new(1, -4, 0, 38),
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		Parent = page,
	}, { Corner(8), Border(C.line, 1, 0.25) })

	New("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0, 0),
		Size = UDim2.new(1, -66, 1, 0),
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})

	local sw = New("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -11, 0.5, 0),
		Size = UDim2.fromOffset(38, 20),
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = C.off,
		Parent = frame,
	}, { Corner(10) })

	local knob = New("Frame", {
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.new(0, 3, 0.5, -7),
		BackgroundColor3 = C.text,
		Parent = sw,
	}, { Corner(7) })

	local state = default
	local obj = {}
	local function render()
		TweenService:Create(sw, TweenInfo.new(0.14), { BackgroundColor3 = state and C.accent or C.off }):Play()
		TweenService:Create(knob, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {
			Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
		}):Play()
	end
	function obj.Set(v)
		state = v
		render()
		cb(v)
	end
	function obj.Get() return state end
	sw.MouseButton1Click:Connect(function() obj.Set(not state) end)
	render()
	return obj
end

local function Slider(page, text, min, max, default, step, suffix, cb)
	step = step or 1
	suffix = suffix or ""
	local frame = New("Frame", {
		Size = UDim2.new(1, -4, 0, 52),
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		Parent = page,
	}, { Corner(8), Border(C.line, 1, 0.25) })

	New("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0, 5),
		Size = UDim2.new(1, -86, 0, 20),
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})

	local function fmt(v)
		if step < 1 then
			return string.format("%.2f%s", v, suffix)
		end
		return tostring(math.floor(v + 0.5)) .. suffix
	end

	local valLabel = New("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -12, 0, 5),
		Size = UDim2.fromOffset(72, 20),
		Text = fmt(default),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.accentSoft,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = frame,
	})

	local bar = New("Frame", {
		Position = UDim2.new(0, 12, 0, 35),
		Size = UDim2.new(1, -24, 0, 4),
		BackgroundColor3 = C.off,
		BorderSizePixel = 0,
		Parent = frame,
	}, { Corner(2) })

	local rel0 = math.clamp((default - min) / (max - min), 0, 1)
	local fill = New("Frame", {
		Size = UDim2.new(rel0, 0, 1, 0),
		BackgroundColor3 = C.accent,
		BorderSizePixel = 0,
		Parent = bar,
	}, { Corner(2) })

	local knob = New("Frame", {
		Size = UDim2.fromOffset(12, 12),
		Position = UDim2.new(rel0, -6, 0.5, -6),
		BackgroundColor3 = C.text,
		Parent = bar,
	}, { Corner(6) })

	local hit = New("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		Position = UDim2.new(0, 0, 0, -10),
		Size = UDim2.new(1, 0, 1, 20),
		Parent = bar,
	})

	local dragging = false
	local function setFromX(x)
		local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local raw = min + (max - min) * rel
		local snapped = math.clamp(math.floor(raw / step + 0.5) * step, min, max)
		local exactRel = (snapped - min) / (max - min)
		fill.Size = UDim2.new(exactRel, 0, 1, 0)
		knob.Position = UDim2.new(exactRel, -6, 0.5, -6)
		valLabel.Text = fmt(snapped)
		cb(snapped)
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(i.Position.X)
		end
	end)
	Connect(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			setFromX(i.Position.X)
		end
	end)
	Connect(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local function Cycle(page, text, options, default, cb)
	local idx = table.find(options, default) or 1
	local btn = New("TextButton", {
		Size = UDim2.new(1, -4, 0, 38),
		BackgroundColor3 = C.card,
		Text = "",
		AutoButtonColor = false,
		Parent = page,
	}, { Corner(8), Border(C.line, 1, 0.25) })

	local lbl = New("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0, 0),
		Size = UDim2.new(1, -24, 1, 0),
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		RichText = true,
		Parent = btn,
	})
	local function render()
		lbl.Text = text .. ":  <font color='#9a8efa'>" .. tostring(options[idx]) .. "</font>"
	end
	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = C.cardHover }):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = C.card }):Play()
	end)
	btn.MouseButton1Click:Connect(function()
		idx = idx % #options + 1
		render()
		cb(options[idx])
	end)
	render()
end

local function Button(page, text, color, cb)
	local bgCol = color or C.accent
	local btn = New("TextButton", {
		Size = UDim2.new(1, -4, 0, 36),
		BackgroundColor3 = bgCol,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = C.text,
		AutoButtonColor = false,
		Parent = page,
	}, { Corner(8) })

	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundTransparency = 0.15 }):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
	end)
	btn.MouseButton1Click:Connect(cb)
	return btn
end

local function InfoCard(page, text, h)
	local card = New("Frame", {
		Size = UDim2.new(1, -4, 0, h or 34),
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		Parent = page,
	}, { Corner(8), Border(C.line, 1, 0.35) })

	local lbl = New("TextLabel", {
		Position = UDim2.new(0, 11, 0, 6),
		Size = UDim2.new(1, -22, 1, -12),
		BackgroundTransparency = 1,
		Text = text,
		RichText = true,
		TextWrapped = true,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = C.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = card,
	})
	return lbl, card
end

--// ============ ФУНКЦИОНАЛ ============

local function clearESP()
	for _, p in ipairs(Players:GetPlayers()) do
		local ch = p.Character
		if ch then
			local hl = ch:FindFirstChild("CM_HL")
			if hl then hl:Destroy() end
			local head = ch:FindFirstChild("Head")
			local bb = head and head:FindFirstChild("CM_BB")
			if bb then bb:Destroy() end
		end
	end
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj.Name == "CM_GunHL" or obj.Name == "CM_GunBB" then
			obj:Destroy()
		end
	end
end

local function updateESP()
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and p.Character then
			local ch = p.Character
			local hum = ch:FindFirstChildOfClass("Humanoid")
			local head = ch:FindFirstChild("Head")
			if hum and hum.Health > 0 and head then
				local role, color = getRole(p)

				local hl = ch:FindFirstChild("CM_HL")
				if not hl then
					hl = New("Highlight", {
						Name = "CM_HL",
						DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
						OutlineTransparency = 0,
						Parent = ch,
					})
				end
				hl.FillColor = color
				hl.OutlineColor = color
				hl.FillTransparency = S.ESPFillTrans

				local bb = head:FindFirstChild("CM_BB")
				if S.ESPNames or S.ESPDist then
					if not bb then
						bb = New("BillboardGui", {
							Name = "CM_BB",
							Adornee = head,
							AlwaysOnTop = true,
							Size = UDim2.fromOffset(170, 34),
							StudsOffset = Vector3.new(0, 2.5, 0),
							Parent = head,
						}, {
							New("TextLabel", {
								Name = "T",
								Size = UDim2.fromScale(1, 1),
								BackgroundTransparency = 1,
								Font = Enum.Font.GothamBold,
								TextSize = 12,
								TextStrokeTransparency = 0.3,
							}),
						})
					end
					local parts = {}
					if S.ESPNames then
						table.insert(parts, p.DisplayName .. " [" .. role .. "]")
					end
					local hrp = getHRP()
					if S.ESPDist and hrp and ch:FindFirstChild("HumanoidRootPart") then
						local d = math.floor((hrp.Position - ch.HumanoidRootPart.Position).Magnitude)
						table.insert(parts, tostring(d) .. " м")
					end
					bb.T.Text = table.concat(parts, "\n")
					bb.T.TextColor3 = color
				elseif bb then
					bb:Destroy()
				end
			end
		end
	end

	if S.ESPGunDrop then
		local gunDrop = workspace:FindFirstChild("GunDrop", true)
		if gunDrop and gunDrop:IsA("BasePart") then
			if not gunDrop:FindFirstChild("CM_GunHL") then
				New("Highlight", {
					Name = "CM_GunHL",
					DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
					FillColor = C.gold,
					OutlineColor = C.gold,
					FillTransparency = 0.4,
					Parent = gunDrop,
				})
			end
			if not gunDrop:FindFirstChild("CM_GunBB") then
				New("BillboardGui", {
					Name = "CM_GunBB",
					Adornee = gunDrop,
					AlwaysOnTop = true,
					Size = UDim2.fromOffset(120, 24),
					StudsOffset = Vector3.new(0, 1.7, 0),
					Parent = gunDrop,
				}, {
					New("TextLabel", {
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						Text = "Пистолет",
						TextColor3 = C.gold,
						Font = Enum.Font.GothamBold,
						TextSize = 12,
						TextStrokeTransparency = 0.3,
					}),
				})
			end
		end
	end
end

task.spawn(function()
	while S.Running do
		if S.ESP then
			pcall(updateESP)
		end
		local myRole, myCol = getRole(LP)
		local hex = string.format("#%02x%02x%02x", math.floor(myCol.R * 255), math.floor(myCol.G * 255), math.floor(myCol.B * 255))
		roleSubtitle.Text = string.format("Роль: <font color='%s'><b>%s</b></font>  ·  RightShift — меню", hex, myRole)
		task.wait(0.25)
	end
end)

-- Aim & Silent Aim
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function isVisible(part)
	local ignore = { part.Parent }
	if LP.Character then table.insert(ignore, LP.Character) end
	rayParams.FilterDescendantsInstances = ignore
	local origin = Camera.CFrame.Position
	return workspace:Raycast(origin, part.Position - origin, rayParams) == nil
end

local function getAimPoint(part)
	local vel = part.AssemblyLinearVelocity or Vector3.zero
	return part.Position + vel * S.AimPrediction
end

local function getTarget()
	local best, bestDist
	local mouse = UIS:GetMouseLocation()
	local myRole = getRole(LP)

	local onlyMurderer
	if S.AimMode == "Только убийца" then
		onlyMurderer = true
	elseif S.AimMode == "Авто" then
		onlyMurderer = (myRole ~= "Убийца")
	else
		onlyMurderer = false
	end

	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and p.Character then
			local hum = p.Character:FindFirstChildOfClass("Humanoid")
			local part = p.Character:FindFirstChild(S.AimPart)
			if hum and hum.Health > 0 and part then
				if onlyMurderer and getRole(p) ~= "Убийца" then continue end
				local pt = getAimPoint(part)
				local pos, onScreen = Camera:WorldToViewportPoint(pt)
				if onScreen then
					local d = (Vector2.new(pos.X, pos.Y) - mouse).Magnitude
					if d <= S.FOV and (not bestDist or d < bestDist) then
						if not S.WallCheck or isVisible(part) then
							best, bestDist = part, d
						end
					end
				end
			end
		end
	end
	return best
end

local silentHooked = false
local function setupSilentAimHook()
	if silentHooked or not hookmetamethod then return end
	silentHooked = true
	local oldIndex
	pcall(function()
		oldIndex = hookmetamethod(game, "__index", function(self, key)
			if S.Running and S.SilentAim and not checkcaller() then
				local targetPart = getTarget()
				if targetPart and targetPart.Parent then
					local mouse = LP:GetMouse()
					if self == mouse then
						local pt = getAimPoint(targetPart)
						if key == "Hit" then
							return CFrame.new(pt)
						elseif key == "Target" then
							return targetPart
						elseif key == "UnitRay" then
							local origin = Camera.CFrame.Position
							return Ray.new(origin, (pt - origin).Unit)
						end
					end
				end
			end
			return oldIndex(self, key)
		end)
	end)
end
pcall(setupSilentAimHook)

local function fireSilentAtTarget(targetPart)
	if not targetPart or not targetPart.Parent then return end
	local char = getChar()
	local gun = char and char:FindFirstChild("Gun")
	if gun then
		local pt = getAimPoint(targetPart)
		for _, rem in ipairs(gun:GetDescendants()) do
			if rem:IsA("RemoteEvent") then
				pcall(function()
					rem:FireServer(pt, targetPart)
				end)
			end
		end
	end
end

Connect(UIS.InputBegan, function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 and S.SilentAim then
		local t = getTarget()
		if t then
			fireSilentAtTarget(t)
		end
	end
end)

-- Auto Gun Pickup
local gunBusy = false
local function pickupGunOnce()
	if gunBusy then return end
	local hrp = getHRP()
	local hum = getHum()
	if not hrp or not hum or hum.Health <= 0 then return end

	local gunDrop = workspace:FindFirstChild("GunDrop", true)
	if not gunDrop or not gunDrop:IsA("BasePart") or not gunDrop.Parent then
		return
	end

	gunBusy = true
	local oldCF = hrp.CFrame
	pcall(function()
		hrp.CFrame = gunDrop.CFrame + Vector3.new(0, 1, 0)
		if firetouchinterest then
			firetouchinterest(hrp, gunDrop, 0)
			task.wait(0.04)
			firetouchinterest(hrp, gunDrop, 1)
		end
	end)
	task.wait(S.GunPickupDelay)
	if S.GunReturnPos and hrp and hrp.Parent and getHum() and getHum().Health > 0 then
		hrp.CFrame = oldCF
	end
	gunBusy = false
	Notify("Пистолет подобран", C.gold)
end

task.spawn(function()
	while S.Running do
		if S.AutoGunPickup then
			local gunDrop = workspace:FindFirstChild("GunDrop", true)
			if gunDrop and gunDrop:IsA("BasePart") then
				pcall(pickupGunOnce)
			end
		end
		task.wait(0.15)
	end
end)

-- Kill All
local function findKnife()
	local char = getChar()
	local bp = LP:FindFirstChild("Backpack")
	if char then
		local k = char:FindFirstChild("Knife")
		if k and k:IsA("Tool") then return k end
	end
	if bp then
		local k = bp:FindFirstChild("Knife")
		if k and k:IsA("Tool") then return k end
	end
	return nil
end

local function KillAll()
	if S.KillAllActive then
		Notify("Kill All уже выполняется", C.gold)
		return
	end

	local char = getChar()
	local hum = getHum()
	local hrp = getHRP()
	if not char or not hum or not hrp then
		Notify("Персонаж не найден", C.murder)
		return
	end

	local knife = findKnife()
	if not knife then
		Notify("Нож не найден", C.murder)
		return
	end

	S.KillAllActive = true
	Notify("Kill All запущен", C.murder)

	task.spawn(function()
		local savedCF = hrp.CFrame
		if knife.Parent ~= char then
			hum:EquipTool(knife)
			task.wait(0.12)
		end

		local handle = knife:FindFirstChild("Handle")
		local killedCount = 0

		for _, plr in ipairs(Players:GetPlayers()) do
			if not S.Running or not S.KillAllActive then break end
			if plr ~= LP and plr.Character then
				local tHum = plr.Character:FindFirstChildOfClass("Humanoid")
				local tHRP = plr.Character:FindFirstChild("HumanoidRootPart")
				if tHum and tHum.Health > 0 and tHRP then
					for _ = 1, S.KillHitsPerTarget do
						if not tHum or tHum.Health <= 0 or not tHRP.Parent then break end
						hrp.CFrame = tHRP.CFrame * CFrame.new(0, 0, 1.5)
						pcall(function() knife:Activate() end)
						if handle and firetouchinterest then
							pcall(function()
								firetouchinterest(handle, tHRP, 0)
								task.wait()
								firetouchinterest(handle, tHRP, 1)
							end)
						end
						task.wait(S.KillStepDelay)
					end
					if tHum.Health <= 0 then
						killedCount += 1
					end
				end
			end
		end

		if S.KillReturnPos and hrp and hrp.Parent then
			hrp.CFrame = savedCF
		end
		S.KillAllActive = false
		Notify("Готово. Убито: " .. tostring(killedCount), C.innocent)
	end)
end

-- Inventory Viewer
local rarityColors = {
	Ancient = "#ff4d6d",
	Godly = "#f43f5e",
	Chroma = "#a855f7",
	Vintage = "#f59e0b",
	Legendary = "#ef4444",
	Rare = "#22c55e",
	Uncommon = "#38bdf8",
	Common = "#94a3b8",
}

local function formatItemName(rawName, itemData)
	local label = tostring(rawName)
	local rarity = nil
	if typeof(itemData) == "table" then
		label = tostring(itemData.ItemName or itemData.Name or itemData.DisplayName or rawName)
		rarity = itemData.Rarity
	elseif typeof(itemData) == "Instance" then
		label = itemData.Name
		rarity = itemData:GetAttribute("Rarity")
	end
	if rarity and rarityColors[rarity] then
		return string.format("<font color='%s'>%s [%s]</font>", rarityColors[rarity], label, rarity)
	end
	return label
end

local function inspectPlayerInventory(plr)
	local lines = {}
	local role, roleCol = getRole(plr)
	local rHex = string.format("#%02x%02x%02x", math.floor(roleCol.R * 255), math.floor(roleCol.G * 255), math.floor(roleCol.B * 255))

	table.insert(lines, string.format("<b>Игрок:</b> %s (@%s)", plr.DisplayName, plr.Name))
	table.insert(lines, string.format("<b>Роль:</b> <font color='%s'>%s</font>", rHex, role))

	local equippedList = {}
	local seen = {}
	local function scanContainer(cont)
		if not cont then return end
		for _, item in ipairs(cont:GetChildren()) do
			if item:IsA("Tool") then
				local skinAttr = item:GetAttribute("ItemName") or item:GetAttribute("Skin") or item:GetAttribute("DisplayName")
				local entry = skinAttr and (item.Name .. " (" .. tostring(skinAttr) .. ")") or item.Name
				if not seen[entry] then
					seen[entry] = true
					table.insert(equippedList, entry)
				end
			end
		end
	end
	scanContainer(plr.Character)
	scanContainer(plr:FindFirstChild("Backpack"))

	local dataFolders = { "WeaponData", "Inventory", "Data", "Skins", "Equipped", "Weapons", "Pets" }
	local extraItems = {}

	for _, folderName in ipairs(dataFolders) do
		local f = plr:FindFirstChild(folderName) or (plr.Character and plr.Character:FindFirstChild(folderName))
		if f then
			for _, child in ipairs(f:GetDescendants()) do
				if child:IsA("ValueBase") then
					local v = tostring(child.Value)
					if v ~= "" and v ~= "0" and v ~= "false" then
						table.insert(extraItems, child.Name .. ": " .. v)
					end
				elseif child:IsA("Folder") or child:IsA("Configuration") then
					local rarity = child:GetAttribute("Rarity")
					table.insert(extraItems, formatItemName(child.Name, { Rarity = rarity }))
				end
			end
		end
	end

	for attrName, attrVal in pairs(plr:GetAttributes()) do
		local low = attrName:lower()
		if low:find("knife") or low:find("gun") or low:find("weapon") or low:find("pet") or low:find("effect") or low:find("radio") or low:find("toy") then
			table.insert(extraItems, attrName .. ": <font color='#9a8efa'>" .. tostring(attrVal) .. "</font>")
		end
	end

	local remoteItems = {}
	pcall(function()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local invFolder = remotes and remotes:FindFirstChild("Inventory")
		local getInv = invFolder and (invFolder:FindFirstChild("GetPlayerInventory") or invFolder:FindFirstChild("GetInventory"))
		if getInv and getInv:IsA("RemoteFunction") then
			local res = getInv:InvokeServer(plr)
			if type(res) == "table" then
				local weapons = res.Weapons or res.Owned or res
				if type(weapons) == "table" then
					for k, v in pairs(weapons) do
						if type(v) == "table" then
							for itemId, count in pairs(v) do
								table.insert(remoteItems, formatItemName(itemId, count) .. (type(count) == "number" and count > 1 and (" ×" .. count) or ""))
							end
						else
							table.insert(remoteItems, formatItemName(k, v))
						end
					end
				end
			end
		end
	end)

	table.insert(lines, "\n<b>В руках / рюкзаке:</b>")
	if #equippedList > 0 then
		table.insert(lines, "• " .. table.concat(equippedList, "\n• "))
	else
		table.insert(lines, "• Пусто")
	end

	if #extraItems > 0 then
		table.insert(lines, "\n<b>Скины и атрибуты:</b>")
		table.insert(lines, "• " .. table.concat(extraItems, "\n• "))
	end

	if #remoteItems > 0 then
		table.insert(lines, "\n<b>Инвентарь (" .. #remoteItems .. "):</b>")
		local maxShow = math.min(#remoteItems, 45)
		for i = 1, maxShow do
			table.insert(lines, "• " .. remoteItems[i])
		end
		if #remoteItems > maxShow then
			table.insert(lines, "... ещё " .. (#remoteItems - maxShow))
		end
	elseif #extraItems == 0 then
		table.insert(lines, "\n<i>Полный инвентарь скрыт сервером, показаны доступные данные.</i>")
	end

	return table.concat(lines, "\n")
end

-- Fly
local flyBV, flyBG
local function stopFly()
	if flyBV then flyBV:Destroy() flyBV = nil end
	if flyBG then flyBG:Destroy() flyBG = nil end
	local hum = getHum()
	if hum then hum.PlatformStand = false end
end

local function startFly()
	local hrp, hum = getHRP(), getHum()
	if not hrp or not hum then return end
	stopFly()
	flyBV = New("BodyVelocity", {
		MaxForce = Vector3.new(9e9, 9e9, 9e9),
		Velocity = Vector3.zero,
		Parent = hrp,
	})
	flyBG = New("BodyGyro", {
		MaxTorque = Vector3.new(9e9, 9e9, 9e9),
		P = 9e4,
		CFrame = hrp.CFrame,
		Parent = hrp,
	})
	hum.PlatformStand = true
end

-- Гибкий AutoFarm
local activeFarmTween
local farmStatusLabel
local farmCounterLabel
local farmStartCF
local uiToggles = {}

local function stopFarmTween()
	if activeFarmTween then
		pcall(function() activeFarmTween:Cancel() end)
		activeFarmTween = nil
	end
end

local function isValidCoinPart(inst)
	if not inst or not inst:IsA("BasePart") or not inst.Parent then return false end
	if inst.Transparency >= 0.98 then return false end
	if inst:FindFirstChildOfClass("TouchTransmitter") then return true end
	local n = inst.Name:lower()
	return n:find("coin") or n:find("candy") or n:find("beachball") or n:find("snowflake") or n:find("egg") or n:find("token")
end

local function collectCoinsList()
	local list = {}
	local foundContainer = false
	for _, container in ipairs(workspace:GetDescendants()) do
		if container.Name == "CoinContainer" then
			foundContainer = true
			for _, obj in ipairs(container:GetDescendants()) do
				if isValidCoinPart(obj) then
					table.insert(list, obj)
				end
			end
		end
	end
	if not foundContainer then
		for _, obj in ipairs(workspace:GetDescendants()) do
			if isValidCoinPart(obj) then
				table.insert(list, obj)
			end
		end
	end
	return list
end

local function pickCoinTarget(originPos)
	local coins = collectCoinsList()
	if #coins == 0 then return nil, nil end

	if S.FarmMode == "Случайные" then
		local chosen = coins[math.random(1, #coins)]
		return chosen, (chosen.Position - originPos).Magnitude
	elseif S.FarmMode == "По кругу" then
		table.sort(coins, function(a, b)
			return tostring(a:GetDebugId()) < tostring(b:GetDebugId())
		end)
		local chosen = coins[1]
		return chosen, (chosen.Position - originPos).Magnitude
	else
		local best, bestDist
		for _, c in ipairs(coins) do
			local d = (c.Position - originPos).Magnitude
			if not bestDist or d < bestDist then
				best, bestDist = c, d
			end
		end
		return best, bestDist
	end
end

task.spawn(function()
	while S.Running do
		if S.AutoFarm then
			if S.FarmMaxCoins > 0 and S.Collected >= S.FarmMaxCoins then
				S.AutoFarm = false
				stopFarmTween()
				if uiToggles.AutoFarm then uiToggles.AutoFarm.Set(false) end
				if farmStatusLabel then
					farmStatusLabel.Text = "Статус: лимит сессии достигнут (" .. tostring(S.FarmMaxCoins) .. ")"
				end
				Notify("Лимит автофарма достигнут", C.innocent)
				task.wait(0.25)
				continue
			end

			local hrp = getHRP()
			local hum = getHum()
			if hrp and hum and hum.Health > 0 then
				if not farmStartCF then
					farmStartCF = hrp.CFrame
				end
				local coin, dist = pickCoinTarget(hrp.Position)
				if coin and coin.Parent then
					if farmStatusLabel then
						farmStatusLabel.Text = string.format("Статус: %s · %d м", S.FarmMode, math.floor(dist))
					end
					local duration = math.clamp(dist / math.max(S.FarmSpeed, 1), 0.04, 10)
					stopFarmTween()
					local goalCF = CFrame.new(coin.Position + Vector3.new(0, S.FarmHeightOffset, 0))
					activeFarmTween = TweenService:Create(
						hrp,
						TweenInfo.new(duration, Enum.EasingStyle.Linear),
						{ CFrame = goalCF }
					)
					activeFarmTween:Play()
					local done = false
					local conn = activeFarmTween.Completed:Connect(function()
						done = true
					end)
					while not done and S.AutoFarm and S.Running and coin.Parent and coin.Transparency < 0.98 do
						task.wait(0.05)
					end
					if conn then conn:Disconnect() end
					stopFarmTween()

					if not coin.Parent or coin.Transparency >= 0.98 or (hrp.Position - coin.Position).Magnitude < 6 then
						S.Collected += 1
						if farmCounterLabel then
							farmCounterLabel.Text = "Собрано:  <font color='#9a8efa'>" .. tostring(S.Collected) .. "</font>  (мешок: " .. tostring(S.Collected % S.FarmBagLimit) .. "/" .. tostring(S.FarmBagLimit) .. ")"
						end
						if S.FarmAutoStopOnFull and S.FarmBagLimit > 0 and (S.Collected % S.FarmBagLimit == 0) then
							S.AutoFarm = false
							if uiToggles.AutoFarm then uiToggles.AutoFarm.Set(false) end
							if farmStatusLabel then
								farmStatusLabel.Text = "Статус: мешок заполнен (" .. tostring(S.FarmBagLimit) .. ")"
							end
							Notify("Мешок заполнен — автофарм остановлен", C.gold)
							if S.FarmReturnPos and farmStartCF and hrp and hrp.Parent then
								hrp.CFrame = farmStartCF
							end
							task.wait(0.25)
							continue
						end
					end
					task.wait(S.FarmDelay)
				else
					if farmStatusLabel then
						farmStatusLabel.Text = "Статус: ожидание монет..."
					end
					task.wait(0.35)
				end
			else
				task.wait(0.3)
			end
		else
			stopFarmTween()
			if S.FarmReturnPos and farmStartCF then
				local hrp = getHRP()
				if hrp and hrp.Parent then
					pcall(function() hrp.CFrame = farmStartCF end)
				end
				farmStartCF = nil
			end
			task.wait(0.25)
		end
	end
end)

-- Главный цикл
local wasSpeed = false
Connect(RunService.RenderStepped, function()
	Camera = workspace.CurrentCamera

	local showFov = (S.Aim or S.SilentAim) and S.ShowFOV
	fovCircle.Visible = showFov
	if showFov then
		local m = UIS:GetMouseLocation()
		fovCircle.Position = UDim2.fromOffset(m.X, m.Y)
		fovCircle.Size = UDim2.fromOffset(S.FOV * 2, S.FOV * 2)
	end

	if S.Aim and (not S.RMBOnly or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)) then
		local t = getTarget()
		if t then
			local alpha = math.clamp(1 - S.Smooth / 100, 0.03, 1)
			local camPos = Camera.CFrame.Position
			local pt = getAimPoint(t)
			Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(camPos, pt), alpha)
		end
	end

	if S.Fly then
		local hrp = getHRP()
		if hrp then
			if not flyBV or not flyBV.Parent then startFly() end
			if flyBV and flyBG then
				local cf = Camera.CFrame
				local dir = Vector3.zero
				if UIS:IsKeyDown(Enum.KeyCode.W) then dir += cf.LookVector end
				if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= cf.LookVector end
				if UIS:IsKeyDown(Enum.KeyCode.D) then dir += cf.RightVector end
				if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= cf.RightVector end
				if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
				if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.yAxis end
				flyBV.Velocity = dir.Magnitude > 0 and dir.Unit * S.FlySpeed or Vector3.zero
				flyBG.CFrame = cf
			end
		end
	end
end)

Connect(RunService.Heartbeat, function()
	local hum = getHum()
	if hum then
		if S.Speed then
			hum.WalkSpeed = S.SpeedValue
			wasSpeed = true
		elseif wasSpeed then
			hum.WalkSpeed = 16
			wasSpeed = false
		end
	end
end)

Connect(RunService.Stepped, function()
	if S.Noclip or (S.AutoFarm and S.FarmNoclip) then
		local ch = getChar()
		if ch then
			for _, v in ipairs(ch:GetDescendants()) do
				if v:IsA("BasePart") and v.CanCollide then
					v.CanCollide = false
				end
			end
		end
	end
end)

Connect(LP.CharacterAdded, function()
	task.wait(0.5)
	if S.Fly then startFly() end
end)

--// Разделы
local pVisuals = AddTab("Визуалы", 1)
local pCombat = AddTab("Аим и бой", 2)
local pInv = AddTab("Инвентарь", 3)
local pFarm = AddTab("Автофарм", 4)
local pMove = AddTab("Движение", 5)
local pBinds = AddTab("Бинды", 6)
local pInfo = AddTab("Инфо", 7)

-- 1. Визуалы
Section(pVisuals, "Подсветка игроков и предметов")
Toggle(pVisuals, "ESP игроков", S.ESP, function(v)
	S.ESP = v
	if not v then clearESP() end
end)
Toggle(pVisuals, "Имена и роли", S.ESPNames, function(v) S.ESPNames = v end)
Toggle(pVisuals, "Дистанция", S.ESPDist, function(v) S.ESPDist = v end)
Toggle(pVisuals, "Выпавший пистолет", S.ESPGunDrop, function(v) S.ESPGunDrop = v end)
Slider(pVisuals, "Прозрачность заливки ESP", 0.1, 0.95, S.ESPFillTrans, 0.05, "", function(v)
	S.ESPFillTrans = v
end)
Section(pVisuals, "Цвета")
InfoCard(pVisuals, "<font color='#e0485c'>■</font> Убийца    <font color='#48a5e0'>■</font> Шериф    <font color='#44c28a'>■</font> Мирный    <font color='#e4b240'>■</font> Пистолет", 30)

-- 2. Аим и бой
Section(pCombat, "Kill All и пистолет")
Button(pCombat, "Убить всех (Kill All)", C.murder, function()
	KillAll()
end)
Slider(pCombat, "Ударов на цель", 1, 8, S.KillHitsPerTarget, 1, "", function(v) S.KillHitsPerTarget = v end)
Slider(pCombat, "Задержка между шагами", 0.02, 0.25, S.KillStepDelay, 0.01, " с", function(v) S.KillStepDelay = v end)
Toggle(pCombat, "Возвращаться после Kill All", S.KillReturnPos, function(v) S.KillReturnPos = v end)

uiToggles.AutoGun = Toggle(pCombat, "Автоподбор пистолета", S.AutoGunPickup, function(v)
	S.AutoGunPickup = v
end)
Toggle(pCombat, "Возвращаться после подбора", S.GunReturnPos, function(v) S.GunReturnPos = v end)
Slider(pCombat, "Пауза после подбора", 0.05, 0.6, S.GunPickupDelay, 0.05, " с", function(v) S.GunPickupDelay = v end)
Button(pCombat, "Подобрать пистолет сейчас", C.cardHover, function()
	pickupGunOnce()
end)

Section(pCombat, "Silent Aim и Aim")
uiToggles.SilentAim = Toggle(pCombat, "Silent Aim", S.SilentAim, function(v)
	S.SilentAim = v
	pcall(setupSilentAimHook)
end)
Toggle(pCombat, "Обычный Aim", S.Aim, function(v) S.Aim = v end)
Toggle(pCombat, "Только по ПКМ", S.RMBOnly, function(v) S.RMBOnly = v end)
Toggle(pCombat, "Проверка стен", S.WallCheck, function(v) S.WallCheck = v end)
Toggle(pCombat, "Круг FOV", S.ShowFOV, function(v) S.ShowFOV = v end)
Cycle(pCombat, "Цель", { "Авто", "Только убийца", "Ближайший" }, S.AimMode, function(v) S.AimMode = v end)
Cycle(pCombat, "Часть тела", { "Head", "HumanoidRootPart" }, S.AimPart, function(v) S.AimPart = v end)
Slider(pCombat, "Радиус FOV", 40, 500, S.FOV, 5, " px", function(v) S.FOV = v end)
Slider(pCombat, "Упреждение по скорости", 0, 0.35, S.AimPrediction, 0.01, " с", function(v) S.AimPrediction = v end)
Slider(pCombat, "Плавность обычного Aim", 0, 95, S.Smooth, 1, "%", function(v) S.Smooth = v end)

-- 3. Инвентарь
Section(pInv, "Игрок")
local selectedPlayer = LP
local playerCycleLbl
local invResultLbl

local playerSelectBtn = New("TextButton", {
	Size = UDim2.new(1, -4, 0, 38),
	BackgroundColor3 = C.card,
	Text = "",
	AutoButtonColor = false,
	Parent = pInv,
}, { Corner(8), Border(C.line, 1, 0.25) })

playerCycleLbl = New("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 12, 0, 0),
	Size = UDim2.new(1, -24, 1, 0),
	Font = Enum.Font.GothamMedium,
	TextSize = 12,
	TextColor3 = C.text,
	TextXAlignment = Enum.TextXAlignment.Left,
	RichText = true,
	Text = "Игрок:  <font color='#9a8efa'>" .. LP.DisplayName .. "</font>  (сменить)",
	Parent = playerSelectBtn,
})

local function refreshInventoryView()
	if not selectedPlayer or not selectedPlayer.Parent then
		selectedPlayer = LP
	end
	playerCycleLbl.Text = "Игрок:  <font color='#9a8efa'>" .. selectedPlayer.DisplayName .. "</font>  (сменить)"
	if invResultLbl then
		invResultLbl.Text = inspectPlayerInventory(selectedPlayer)
	end
end

playerSelectBtn.MouseButton1Click:Connect(function()
	local list = Players:GetPlayers()
	if #list == 0 then return end
	local idx = table.find(list, selectedPlayer) or 0
	selectedPlayer = list[(idx % #list) + 1]
	refreshInventoryView()
end)

Button(pInv, "Обновить данные", C.accent, function()
	refreshInventoryView()
	Notify("Обновлено: " .. selectedPlayer.DisplayName, C.accent)
end)

Section(pInv, "Предметы и скины")
invResultLbl = InfoCard(pInv, "Выбери игрока и нажми «Обновить данные».", 170)
refreshInventoryView()

-- 4. Гибкий автофарм
Section(pFarm, "Режим и движение")
uiToggles.AutoFarm = Toggle(pFarm, "Автофарм", S.AutoFarm, function(v)
	S.AutoFarm = v
	if not v then
		stopFarmTween()
		if farmStatusLabel then farmStatusLabel.Text = "Статус: выключен" end
	else
		farmStartCF = nil
		Notify("Автофарм включён", C.gold)
	end
end)
Cycle(pFarm, "Режим выбора", { "Ближайшие", "По кругу", "Случайные" }, S.FarmMode, function(v) S.FarmMode = v end)
Slider(pFarm, "Скорость перемещения", 10, 80, S.FarmSpeed, 1, "", function(v) S.FarmSpeed = v end)
Slider(pFarm, "Высота над целью", -1, 4, S.FarmHeightOffset, 0.1, " st", function(v) S.FarmHeightOffset = v end)
Slider(pFarm, "Задержка между целями", 0, 1, S.FarmDelay, 0.02, " с", function(v) S.FarmDelay = v end)
Toggle(pFarm, "Noclip при фарме", S.FarmNoclip, function(v) S.FarmNoclip = v end)
Toggle(pFarm, "Возврат в точку старта", S.FarmReturnPos, function(v) S.FarmReturnPos = v end)

Section(pFarm, "Лимиты и остановка")
Slider(pFarm, "Размер мешка", 10, 100, S.FarmBagLimit, 5, "", function(v) S.FarmBagLimit = v end)
Toggle(pFarm, "Стоп при заполнении мешка", S.FarmAutoStopOnFull, function(v) S.FarmAutoStopOnFull = v end)
Slider(pFarm, "Лимит за сессию (0 = ∞)", 0, 500, S.FarmMaxCoins, 10, "", function(v) S.FarmMaxCoins = v end)

Section(pFarm, "Состояние")
farmStatusLabel = InfoCard(pFarm, "Статус: выключен", 30)
farmCounterLabel = InfoCard(pFarm, "Собрано:  <font color='#9a8efa'>0</font>  (мешок: 0/" .. tostring(S.FarmBagLimit) .. ")", 30)
Button(pFarm, "Сбросить счётчик", C.cardHover, function()
	S.Collected = 0
	farmCounterLabel.Text = "Собрано:  <font color='#9a8efa'>0</font>  (мешок: 0/" .. tostring(S.FarmBagLimit) .. ")"
end)

-- 5. Движение
Section(pMove, "Скорость")
uiToggles.Speed = Toggle(pMove, "Ускорение", S.Speed, function(v) S.Speed = v end)
Slider(pMove, "Скорость бега", 16, 120, S.SpeedValue, 1, "", function(v) S.SpeedValue = v end)
Section(pMove, "Полёт")
uiToggles.Fly = Toggle(pMove, "Fly", S.Fly, function(v)
	S.Fly = v
	if v then startFly() else stopFly() end
end)
Slider(pMove, "Скорость полёта", 20, 200, S.FlySpeed, 5, "", function(v) S.FlySpeed = v end)
Section(pMove, "Прочее")
uiToggles.Noclip = Toggle(pMove, "Noclip", S.Noclip, function(v) S.Noclip = v end)

-- 6. Бинды
Section(pBinds, "Клавиши (ПКМ — сброс)")
InfoCard(pBinds, "Нажми на кнопку бинда и выбери клавишу. Esc — отмена, ПКМ — очистить.", 32)

local listeningBindName = nil
local listeningBindBtn = nil

local function bindDisplayName(kc)
	if not kc then return "Нет" end
	return kc.Name
end

local function createBindRow(labelText, bindKey)
	local row = New("Frame", {
		Size = UDim2.new(1, -4, 0, 38),
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		Parent = pBinds,
	}, { Corner(8), Border(C.line, 1, 0.25) })

	New("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0, 0),
		Size = UDim2.new(1, -124, 1, 0),
		Text = labelText,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})

	local keyBtn = New("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(104, 24),
		BackgroundColor3 = C.rail,
		Text = "[" .. bindDisplayName(Binds[bindKey]) .. "]",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = C.accentSoft,
		AutoButtonColor = false,
		Parent = row,
	}, { Corner(6), Border(C.line, 1, 0.2) })

	keyBtn.MouseButton1Click:Connect(function()
		if listeningBindBtn and listeningBindBtn ~= keyBtn then
			local prevKey = listeningBindBtn:GetAttribute("BindKey")
			listeningBindBtn.Text = "[" .. bindDisplayName(Binds[prevKey]) .. "]"
		end
		listeningBindName = bindKey
		listeningBindBtn = keyBtn
		keyBtn:SetAttribute("BindKey", bindKey)
		keyBtn.Text = "[ Клавиша... ]"
	end)

	keyBtn.MouseButton2Click:Connect(function()
		Binds[bindKey] = nil
		if listeningBindName == bindKey then
			listeningBindName = nil
			listeningBindBtn = nil
		end
		keyBtn.Text = "[ Нет ]"
		Notify("Бинд снят: " .. labelText, C.muted)
	end)
end

createBindRow("Меню", "Menu")
createBindRow("Fly", "Fly")
createBindRow("Silent Aim", "SilentAim")
createBindRow("Автоподбор пистолета", "AutoGun")
createBindRow("Kill All", "KillAll")
createBindRow("Автофарм", "AutoFarm")
createBindRow("Noclip", "Noclip")
createBindRow("Ускорение", "Speed")

-- 7. Инфо
Section(pInfo, "Clanmery")
InfoCard(pInfo, "• RightShift — открыть или скрыть меню\n• Автофарм поддерживает выбор режима, высоту, лимит мешка и возврат в старт\n• Все клавиши настраиваются в разделе «Бинды»", 64)
Button(pInfo, "Выгрузить скрипт", Color3.fromRGB(165, 48, 64), function()
	if getgenv then getgenv().Clanmery_Unload() end
end)

SelectTab("Визуалы")

--// Окно и выгрузка
local minimized = false
miniBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	TweenService:Create(main, TweenInfo.new(0.2, Enum.EasingStyle.Quint), {
		Size = minimized and UDim2.fromOffset(630, 44) or UDim2.fromOffset(630, 425),
	}):Play()
end)

local function Unload()
	if not S.Running then return end
	S.Running = false
	S.Fly = false
	S.Speed = false
	S.Noclip = false
	S.AutoFarm = false
	S.AutoGunPickup = false
	S.SilentAim = false
	S.KillAllActive = false
	stopFarmTween()
	stopFly()
	clearESP()
	local hum = getHum()
	if hum then hum.WalkSpeed = 16 end
	for _, c in ipairs(connections) do
		pcall(function() c:Disconnect() end)
	end
	gui:Destroy()
end
if getgenv then getgenv().Clanmery_Unload = Unload end
closeBtn.MouseButton1Click:Connect(Unload)

local function triggerBindAction(name)
	if name == "Menu" then
		main.Visible = not main.Visible
	elseif name == "Fly" and uiToggles.Fly then
		uiToggles.Fly.Set(not uiToggles.Fly.Get())
	elseif name == "SilentAim" and uiToggles.SilentAim then
		uiToggles.SilentAim.Set(not uiToggles.SilentAim.Get())
	elseif name == "AutoGun" and uiToggles.AutoGun then
		uiToggles.AutoGun.Set(not uiToggles.AutoGun.Get())
	elseif name == "KillAll" then
		KillAll()
	elseif name == "AutoFarm" and uiToggles.AutoFarm then
		uiToggles.AutoFarm.Set(not uiToggles.AutoFarm.Get())
	elseif name == "Noclip" and uiToggles.Noclip then
		uiToggles.Noclip.Set(not uiToggles.Noclip.Get())
	elseif name == "Speed" and uiToggles.Speed then
		uiToggles.Speed.Set(not uiToggles.Speed.Get())
	end
end

Connect(UIS.InputBegan, function(input, gp)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

	if listeningBindName then
		if input.KeyCode == Enum.KeyCode.Escape then
			if listeningBindBtn then
				listeningBindBtn.Text = "[" .. bindDisplayName(Binds[listeningBindName]) .. "]"
			end
			listeningBindName = nil
			listeningBindBtn = nil
			return
		end
		Binds[listeningBindName] = input.KeyCode
		if listeningBindBtn then
			listeningBindBtn.Text = "[" .. input.KeyCode.Name .. "]"
		end
		Notify("Бинд: " .. tostring(listeningBindName) .. " -> " .. input.KeyCode.Name, C.accent)
		listeningBindName = nil
		listeningBindBtn = nil
		return
	end

	if gp then return end
	for actionName, boundKey in pairs(Binds) do
		if boundKey and input.KeyCode == boundKey then
			triggerBindAction(actionName)
		end
	end
end)

--// Запуск анимации и плавное появление меню
runBootAnimation(function()
	if not S.Running or not main.Parent then return end
	main.Visible = true
	main.Position = UDim2.new(0.5, 0, 0.5, 14)
	main.Size = UDim2.fromOffset(630, 425)
	TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.5),
	}):Play()
	Notify("Clanmery готов · RightShift — меню", C.accent)
end)
