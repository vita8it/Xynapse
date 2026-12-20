local _ENV = (getgenv or getrenv or getfenv)()

local Owner = "vita8it"
local Repository = "Xynapse"

local Bundles, Cached = {}, {} do
    Bundles.TextLabels = {}
    Bundles.Settings = {}
    Bundles.Toggles = {}
end

function Bundles:NewBundle(Name, Function)
    Bundles[ Name ] = Function({
        Name = Name, Cached = {}
    }) return Bundles[ Name ]
end

function Bundles:Import(Path)
    local Github = 'https://raw.githubusercontent.com/%s'
    local Direct = `{Owner}/{Repository}/main/{Path}.luau`

    local Formater = Github:format(Direct)
    local Success, Result = pcall(function()
        return game:HttpGet(Formater)
    end)
    
    return loadstring(Result)
end 

local VirtualInputManager = game:GetService("VirtualInputManager")
local UserInputService = game:GetService('UserInputService')
local TeleportService = game:GetService('TeleportService')
local TweenService = game:GetService('TweenService')
local HttpService = game:GetService('HttpService')
local RunService = game:GetService('RunService')
local Lighting = game:GetService('Lighting')
local Players = game:GetService('Players')

local PlaceId = game.PlaceId
local JobId = game.JobId

local Heartbeat = RunService.Heartbeat
local Stepped = RunService.Stepped
local Player = Players.LocalPlayer

Bundles:NewBundle("ScriptLoader", function()
    return [[ loadstring(game:HttpGet("https://xynapse.lol/codex"))() ]]
end)

Bundles:NewBundle("Connections", function()
    local Connections = _ENV.Connections or {} do
        _ENV.Connections = Connections

        for i = 1, #Connections do
            Connections[i]:Disconnect()
        end

        table.clear(Connections)
    end

    function Connections:Connect(Signal, Callback)
        local Connected = Signal:Connect(Callback)
        local NextIndex = #Connections + 1
        
        Connections[ NextIndex ] = Connected
        return Connections[ NextIndex ]
    end

    return Connections
end)

Bundles:NewBundle("Notebooks", function()
    local Notebooks = {
        Path = `{Repository}/Notebooks`,
    }

    function Notebooks:MakeDirectory()
        if not _ENV.isfolder(Repository) then
            _ENV.makefolder(Repository)
        end

        if not _ENV.isfolder(self.Path) then
            _ENV.makefolder(self.Path)
        end
    end

    function Notebooks:WriteJson(Name, Data)
        self:MakeDirectory()

        local Success, Encoded = pcall(function()
            return HttpService:JSONEncode(Data)
        end)

        if not Success or type(Encoded) ~= "string" then
            return nil, warn("WriteJson Failed, Invalid data.")
        end

        local Written = pcall(function()
            _ENV.writefile(`{self.Path}/{Name}.json`, Encoded)
        end)

        if not Written then
            return nil, warn("WriteJson Failed, Unable to write file.")
        end
    end

    function Notebooks:ReadJson(Name)
        self:MakeDirectory()

        local Direct = `{self.Path}/{Name}.json`
        local Success, Result = pcall(function()
            return _ENV.readfile(Direct)
        end)

        if not Success or type(Result) ~= "string" then
            return nil, warn("ReadJson Failed, invalid path.")
        end

        local Validated, Decoded = pcall(function()
            return HttpService:JSONDecode(Result)
        end)

        if Validated and type(Decoded) == "table" then
            return Decoded
        end

        return nil, warn("Decode Failed, Not json table.")
    end

    return Notebooks
end)

Bundles:NewBundle("Configures", function()
    local Configures = {
        Reference = {},
        Path = `{Repository}/Settings`,
        Ended = `{Repository}/Settings/{PlaceId}.json`,
    }

    function Configures:MakeDirectory()
        if not _ENV.isfolder(Repository) then
            _ENV.makefolder(Repository)
        end

        if not _ENV.isfolder(self.Path) then
            _ENV.makefolder(self.Path)
        end

        if not _ENV.isfile(self.Ended) then
            _ENV.writefile(self.Ended, "{}")
        end
    end

    function Configures:Commits()
        self:MakeDirectory()

        local Success, Result = pcall(function()
            return HttpService:JSONEncode(self.Reference)
        end)

        if not Success or type(Result) ~= "string" then
            return false
        end

        local Written = pcall(function()
            _ENV.writefile(self.Ended, Result)
        end)

        return Written
    end

    function Configures:SetValue(Index, Value)
        if self.Reference[ Index ] ~= Value then
            self.Reference[ Index ] = Value
            return self:Commits()
        end
    end

    function Configures:Default(Index, Value)
        if self.Reference[ Index ] == nil then
            return self:SetValue(Index, Value)
        end
    end
    
    function Configures:Unload()
        if _ENV.isfile(Repository) then
            _ENV.delfile(Repository)
        end
    end

    function Configures:Load()
        self:MakeDirectory()

        local Success, Result = pcall(function()
            return _ENV.readfile(self.Ended)
        end)

        if not Success or type(Result) ~= "string" then
            return false
        end

        local Validated, Decoded = pcall(function()
            return HttpService:JSONDecode(Result)
        end)

        if not Validated or type(Decoded) ~= "table" then
            return false
        end

        self.Reference = Decoded
        Bundles.Settings = setmetatable({}, {
            __index = function(_, Index)
                return self.Reference[ Index ]
            end,
            __newindex = function(_, Index, Value)
                self:SetValue(Index, Value)
            end,
        })

        return true
    end

    return Configures, Configures:Load()
end)

Bundles:NewBundle('GoodQueue', function()
    local Errors = _ENV.Errors or {}
    local Session = os.clock()

    local GoodQueue = {} do
        Bundles.Session = Session
        
        GoodQueue.Cloneables = {}
        GoodQueue.NewValues = {}

        GoodQueue.Indexable = {}
        GoodQueue.Threads = {}

        GoodQueue.FarmFunctions = _ENV.FarmFunctions or {}
        GoodQueue.Functions = _ENV.Functions or {}

        GoodQueue.Enableds = _ENV.Enableds or setmetatable({}, {
            __index = GoodQueue.Cloneables,
            __newindex = function(_, Index, Value)
                GoodQueue.NewValues[ Index ] = Value or false
                GoodQueue:UpdateOptions()
            end
        })
        
        _ENV.Session = Session 
        _ENV.Errors = Errors

        _ENV.FarmFunctions = GoodQueue.FarmFunctions
        _ENV.Functions = GoodQueue.Functions
        _ENV.Enableds = GoodQueue.Enableds

        table.clear(GoodQueue.Functions)
    end
    
    function GoodQueue:Error(Message)
        _ENV.OnFarm = false

        local Option = _ENV.RunningOption or "Unknown"
        local Text = (`[ {Option} ]: {Message}`)

        Errors[ Option ] = Errors[ Option ] or {}
        table.insert(Errors[ Option ], Message)

        local Error = _ENV.Error

        if Error and Error.Parent then
            Error.Text ..= `\n\n{Text}`
        else Error = Instance.new("Message")
            Error.Parent = workspace
            Error.Text = Text 
            _ENV.Error = Error 
        end
    end
    
    function GoodQueue:Refresh()
        local Error, Option = _ENV.Error, _ENV.Option
        local Toggles = Bundles.Toggles

        if Error and Error.Parent and Option then
            local Toggle = Toggles[ Option ]

            if Toggle then
                Toggle:SetValue(false)
                Error.Text = `[ {Option} ] has been Disabled.`
                task.wait(2)
            end

            if Error.Parent then
                Error:Destroy()
            end

            if _ENV.Error == Error then
                _ENV.Error = nil
            end
            
            if _ENV.Session == Session then
                self:RunQueue()
            end
        end
    end
    
    function GoodQueue:CallQueue(Flag, ...)
        if self.Indexable[ Flag ] then
            self.Indexable[ Flag ]( ... )
        end
    end

    function GoodQueue:GetQueue()
        for _, Option in self.FarmFunctions do
            local Success, Result = pcall(Option.Function) do
                _ENV.Option = Option.Name or "Unknown" 
            end

            if not Success then error(Result, 0) end
            if Result then return Result end
        end
    end
    
    function GoodQueue:RunQueue()
        task.spawn(function()
            local Success, Error = xpcall(function()
                while _ENV.Session == Session do
                    task.wait(Bundles.Settings.Smoothing and 0.25 or 0)
                    _ENV.OnFarm = self:GetQueue() ~= nil
                end

                _ENV.Option = nil
                _ENV.OnFarm = false
            end, debug.traceback)

            if not Success and _ENV.Session == Session then
                self:Error(Error) task.delay(3, function()
                    if _ENV.Session == Session then
                        self:ResetQueue()
                    end
                end)
            end
        end)
    end
    
    function GoodQueue:UpdateOptions()
        table.clear(self.FarmFunctions)

        for Index, Value in self.NewValues do
            self.Cloneables[ Index ] = Value or nil
            self.NewValues[ Index ] = nil
        end

        for _, Function in self.Functions do
            if self.Cloneables[ Function.Name ] then
                table.insert(self.FarmFunctions, Function)
            end
        end
    end
    
    function GoodQueue:While(Value, Interval, Callback)
        Interval = Interval or 0.1

        while Value and _ENV.Session == Session do
            local Start = os.clock()

            if Callback then
                local Success, Error = pcall(Callback)
                if not Success then error(Error, 0) end
            end

            repeat Heartbeat:Wait()
            until os.clock() - Start >= Interval or _ENV.Session ~= Session
        end
    end
    
    function GoodQueue:NewOption(Flag, Function, Interval)
        if type(Flag) ~= "string" or type(Function) ~= "function" then
            return false, warn('Invalid type Flag or Function.')
        end
        
        self.Indexable[ Flag ] = Function
        if type(Interval) ~= 'number' then
            return table.insert(self.Functions, {
                Name = Flag,
                Function = Function
            })
        end

        self.Threads[ Flag ] = function(Value)
            self:While(Value, Interval, Function, function()
                return not Value or _ENV.Session ~= Session
            end)
        end
    end
    
    return GoodQueue
end)

Bundles:NewBundle("Helpers", function()
    local Helpers = {}

    function Helpers:Join(JobId)
        return TeleportService['TeleportToPlaceInstance'](
            TeleportService, PlaceId, JobId, Player
        )
    end

    function Helpers:Reversed(Cursor)
        local Url = `https://games.roblox.com/v1/games/{PlaceId}/servers/Public?sortOrder=Asc&limit=100`
        if Cursor then Url ..= `&cursor={Cursor}` end

        local Result = game:HttpGet(Url)
        return HttpService:JSONDecode(Result)
    end

    function Helpers:Rejoin()
        if _ENV.XYN_CUSTOM_REJOIN then
            return _ENV.XYN_CUSTOM_REJOIN()
        end

        if #Players:GetPlayers() <= 1 then
            Player:Kick("\nRejoining");wait()
            return TeleportService:Teleport(PlaceId, Player)
        end

        return self:Join(JobId)
    end

    function Helpers:Change()
        local Server, Next

        repeat
            local Servers = self:Reversed(Next)

            Server = Servers and Servers.data and Servers.data[1]
            Next = Servers and Servers.nextPageCursor
        until Server

        if not Server or not Server.id then return end
        return self:Join(Server.id)
    end

    function Helpers:Set3d(Value)
        RunService:Set3dRenderingEnabled(not Value)
        pcall(_ENV.setfpscap, Value and 30 or 999)
    end

    function Helpers:Low()
        local Terrain = workspace:FindFirstChildOfClass('Terrain') do
            Terrain.WaterWaveSize = 0
            Terrain.WaterWaveSpeed = 0
            Terrain.WaterReflectance = 0
            Terrain.WaterTransparency = 0

            Lighting.GlobalShadows = false
            Lighting.FogEnd = 9e9

            settings().Rendering.QualityLevel = 1
        end
        
        if _ENV.XYN_CUSTOM_FASTMODE then
            _ENV.XYN_CUSTOM_FASTMODE()
        end
    end
    
    function Helpers:AntiAfk()
        if _ENV.getconnections then
            local Signals = _ENV.getconnections(Player.Idled)
            
            if type(Signals) == 'table' then
                for _, Signal in Signals do
                    pcall(Signal.Disconnect, Signal)
                    pcall(Signal.Disable, Signal)
                end
                
                return true
            end
        end
        
        Bundles.Connections:Connect(Player.Idled, function()
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
        end)
    end

    return Helpers, Helpers:AntiAfk()
end)

Bundles:NewBundle("Visualize", function()
    local Visualize = {
        Created = {},
        TextSize = 15,
    }

    local DefaultColor = Color3.fromRGB(255, 255, 255)
    local BaseESP = "%s<font color='rgb(160, 160, 160)'> [ %im ]</font>"
    local HumanHealth = "%s<font color='rgb(160, 160, 160)'> [ %im ]</font>\n" .. "<font color='rgb(25, 240, 25)'>[%i/%i]</font>"

    local EspFolder = _ENV.XYN_ESP_FOLDER
    if not EspFolder or not EspFolder.Parent then
        EspFolder = Instance.new("Folder")
        EspFolder.Parent = game.CoreGui
        EspFolder.Name = ".esp"

        _ENV.XYN_ESP_FOLDER = EspFolder
    end
    
    EspFolder:ClearAllChildren()
    local Template = Instance.new("BillboardGui") do
        Template.Name = ".init"
        Template.StudsOffset = Vector3.new(0, 2, 0)
        Template.Size = UDim2.fromOffset(300, 60)
        Template.AlwaysOnTop = true

        local Text = Instance.new("TextLabel") do
            Text.Name = "TextLabel"
            Text.Size = UDim2.new(1, 0, 1, 0)
            Text.BackgroundTransparency = 1
            Text.TextStrokeTransparency = 0

            Text.TextSize = Visualize.TextSize
            Text.FontFace = Font.new(
                "rbxasset://fonts/families/GothamSSm.json",
                Enum.FontWeight.SemiBold, Enum.FontStyle.Normal
            )
            
            Text.Parent = Template
            Text.RichText = true
            Text.Text = "..."
            Text.ZIndex = 15
        end

        local UIGradient = Instance.new("UIGradient") do
            UIGradient.Parent = Text
            UIGradient.Rotation = 90
            UIGradient.Offset = Vector2.new(0, 0.1)

            UIGradient.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 0)),
            })
        end
    end

    function Visualize:GetBasePart(Object)
        if Object:IsA("BasePart") then
            return Object
        elseif Object:IsA("Model") then
            return Object.PrimaryPart or Object:FindFirstChildWhichIsA("BasePart")
        elseif Object.Parent and Object.Parent:IsA("Model") then
            return Object.Parent.PrimaryPart or Object.Parent:FindFirstChildWhichIsA("BasePart")
        end
    end

    function Visualize:GetTargets(Function)
        if type(Function) ~= "function" then return end

        local Success, Targets = pcall(Function)
        if not Success then return end

        if typeof(Targets) == "Instance" then
            return { Targets }
        end

        if type(Targets) == "table" then
            return Targets
        end
    end

    function Visualize:Create(Flag, Color, Function, Display)
        if self.Created[ Flag ] then
            self:Remove(Flag)
        end

        local Environment = `XYN_ESP_{Flag}`

        if _ENV[ Environment ] == nil then
            _ENV[ Environment ] = false
        end

        local Created = Template:Clone()
        local Folder = Instance.new("Folder") do
            Folder.Parent = EspFolder
            Folder.Name = Flag
        end
        
        local TextLabel = Created.TextLabel do
            TextLabel.TextColor3 = Color or DefaultColor 
        end

        local Data = {
            Objects = {},
            Flag = Flag,
            Created = Created,
            Folder = Folder,
        }

        self.Created[ Flag ] = Data

        task.spawn(function()
            while _ENV.Session == Bundles.Session do task.wait(0.25)
                if self.Created[ Flag ] ~= Data then break end

                if not _ENV[ Environment ] then
                    Folder:ClearAllChildren()
                    table.clear(Data.Objects)
                    continue
                end

                local Targets = self:GetTargets(Function)
                if not Targets then continue end

                local ValidTargets = {}

                for _, Target in Targets do
                    if typeof(Target) == "Instance" then
                        ValidTargets[ Target ] = true
                    end
                end

                for Target, Billboard in Data.Objects do
                    if not ValidTargets[ Target ] or not Target:IsDescendantOf(workspace) then
                        Billboard.Adornee = nil
                        Billboard:Destroy()
                        Data.Objects[ Target ] = nil
                    end
                end

                for Target in ValidTargets do
                    local BasePart = self:GetBasePart(Target)
                    if not BasePart then continue end

                    local Billboard = Data.Objects[ Target ]

                    if not Billboard then
                        Billboard = Created:Clone()
                        Billboard.Parent = Folder
                        Billboard.Adornee = BasePart
                        Data.Objects[ Target ] = Billboard
                    else
                        Billboard.Adornee = BasePart
                    end
                    
                    local Label = Billboard:FindFirstChild('TextLabel')
                    if not Label then continue end

                    local Distance = math.floor(Player:DistanceFromCharacter(BasePart.Position) / 5)
                    local Humanoider = Target:IsA("Model") and Target:FindFirstChildOfClass("Humanoid")
                    
                    local Name = Target.Name
                    
                    if Display then
                        Label.Text = Display(Name, Distance)
                    elseif Humanoider then
                        Label.Text = HumanHealth:format(Name, Distance, math.floor(Humanoider.Health), math.floor(Humanoider.MaxHealth))
                    else
                        Label.Text = BaseESP:format(Name, Distance)
                    end
                end
            end
        end)

        return Folder
    end

    function Visualize:Remove(Flag)
        local Data = self.Created[ Flag ]
        if not Data then return end

        _ENV[`XYN_ESP_{Flag}`] = false

        if Data.Folder then Data.Folder:Destroy() end
        if Data.Created then Data.Created:Destroy() end

        table.clear(Data.Objects)
        self.Created[ Flag ] = nil
    end

    function Visualize:SetValue(Flag, Value)
        local Data = self.Created[ Flag ]
        if not Data then return end

        _ENV[`XYN_ESP_{Flag}`] = Value == true

        if not Value then
            Data.Folder:ClearAllChildren()
            table.clear(Data.Objects)
        end
    end
    
    function Visualize:SetAllValues(Value)
        for Flag, Data in self.Created do
            Visualize:SetValue(Flag, Value)
        end
    end
    
    function Visualize:Toggle(Section, Args, Flag)
        local Environment = `XYN_ESP_{Flag}`

        Bundles.Toggles[ Environment ] = Section:Toggle({
            Title = Args[1], Footer = Args[2],
            Value = Bundles.Settings[ Environment ],
            Callback = function(Value)
                Bundles.Settings[ Environment ] = Value
                Visualize:SetValue(Flag, Value)
            end
        })

        return Bundles.Toggles[ Environment ]
    end

    return Visualize
end)

Bundles:NewBundle("Utilities", function()
    local Utilities = {
        Units = {
            { Name = "year",   Seconds = 31536000 },
            { Name = "month",  Seconds = 2592000 },
            { Name = "day",    Seconds = 86400 },
            { Name = "hour",   Seconds = 3600 },
            { Name = "min",    Seconds = 60 },
            { Name = "second", Seconds = 1 },
        }
    }
    
    function Utilities:FormatTime(TimeStamp)
        local Now = os.time()
        local Diff = math.max(0, os.difftime(Now, TimeStamp))

        for _, Unit in Utilities.Units do
            local Amount = math.floor(Diff / Unit.Seconds)

            if Amount >= 1 then
                return `{Amount} {Unit.Name}{Amount > 1 and "s" or ""} ago.`
            end
        end

        return "Just Now."
    end

    function Utilities:TableToString(Value, Indent, Seen)
        Indent = Indent or 0
        Seen = Seen or {}

        local ValueType = typeof(Value)

        if ValueType == "Instance" then
            return Value:GetFullName()
        end

        if type(Value) == "string" then
            return string.format("%q", Value)
        end

        if type(Value) ~= "table" then
            return tostring(Value)
        end

        if Seen[ Value ] then
            return "<recursive>"
        end

        Seen[ Value ] = true

        local Space = string.rep("    ", Indent)
        local Result = { "{\n" }

        for Key, Object in next, Value do
            local KeyString = self:TableToString(Key, 0, Seen)
            local ValueString = self:TableToString(Object, Indent + 1, Seen)
            
            Result[ #Result + 1 ] = ("%s    [%s] = %s,\n"):format(
                Space, KeyString, ValueString
            )
        end

        Result[ #Result + 1 ] = Space .. "}"
        Seen[ Value ] = nil

        return table.concat(Result)
    end

    function Utilities:IsInModel(Model, Position)
        if not Model or not Model:IsA("Model") then
            return false
        end

        local CFrame, Size = Model:GetBoundingBox()
        local LocalPosition = CFrame:PointToObjectSpace(Position)
        local HalfSize = Size / 2

        return math.abs(LocalPosition.X) <= HalfSize.X and math.abs(LocalPosition.Y) <= HalfSize.Y and math.abs(LocalPosition.Z) <= HalfSize.Z
    end

    function Utilities:IsInBasePart(Part, Position)
        if not Part or not Part:IsA("BasePart") then
            return false
        end

        local LocalPosition = Part.CFrame:PointToObjectSpace(Position)
        local HalfSize = Part.Size / 2

        return math.abs(LocalPosition.X) <= HalfSize.X and math.abs(LocalPosition.Y) <= HalfSize.Y and math.abs(LocalPosition.Z) <= HalfSize.Z
    end
    
    return Utilities
end)

Bundles:NewBundle("Plugins", function()
    local Plugins = {}
    
    local Library = Bundles:Import("Utils/Library")()
    local Configures = Bundles.Configures
    local Utilities = Bundles.Utilities
    local GoodQueue = Bundles.GoodQueue
    local Helpers = Bundles.Helpers
    
    function Plugins:Window()
        Plugins.Library = Library:Window({
            Title = "Xynapse", Footer = "Made by vita8it",
        }) return Plugins.Library
    end
    
    function Plugins:MakeTab(Title, Icon)
        return Plugins.Library:MakeTab({
            Title = Title, Icon = Icon,
        })
    end
    
    function Plugins:TextLabel(Section, Args, Extens)
        return Section:TextLabel({
            Title = Args[1], Footer = Args[2], Text = Extens
        })
    end

    function Plugins:Button(Section, Args, Callback)
        return Section:Button({
            Title = Args[1], Footer = Args[2], Callback = Callback,
        })
    end
    
    function Plugins:Toggle(Section, Args, Flag, Callback)
        local Thread; Bundles.Toggles[ Flag ] = Section:Toggle({
            Title = Args[1], Footer = Args[2],
            Value = Bundles.Settings[ Flag ],
            Callback = function(Value)
                Bundles.Settings[ Flag ] = Value
                GoodQueue.Enableds[ Flag ] = Value

                if Value and GoodQueue.Threads[ Flag ] ~= nil then
                    Thread = task.spawn(GoodQueue.Threads[ Flag ], Value)
                else
                    if Thread then task.cancel(Thread) end
                end

                if Callback then Callback(Value) end
            end
        }) return Bundles.Toggles[ Flag ]
    end

    function Plugins:Slider(Section, Args, Values, Flag, Callback)
        return Section:Slider({
            Title = Args[1], Footer = Args[2],
            Min = Values[1], Max = Values[2],
            Value = Bundles.Settings[ Flag ],
            Rounding = Values[3],
            Callback = function(Value)
                Bundles.Settings[ Flag ] = Value
                if Callback then Callback(Value) end
            end
        })
    end

    function Plugins:Dropdown(Section, Args, List, Flag, Callback)
        return Section:Dropdown({
            Title = Args[1], Value = Bundles.Settings[ Flag ],
            List = List, Callback = function(Value)
                Bundles.Settings[ Flag ] = Value
                if Callback then Callback(Value) end
            end
        })
    end

    function Plugins:Textbox(Section, Args, Flag, Callback)
        return Section:Textbox({
            Title = Args[1], Footer = Args[2],
            Value = Bundles.Settings[ Flag ],
            Callback = function(Value)
                Bundles.Settings[ Flag ] = Value
                if Callback then Callback(Value) end
            end,
        })
    end
    
    function Plugins:Community()
        local Community = Plugins:MakeTab("Community", 86131768436965) do
            Community:Banner(122876530040133)
            Community:Section("Community")

            Plugins:TextLabel(Community, {
                "Last Update",
                "When the latest changes."
            }, Plugins.LastUpdate or "12/12/2026")

            Plugins:Button(Community, {
                "Discord", "Join our discord to get news and updates."
            }, function()
                pcall(_ENV.setclipboard, 'https://discord.gg/TbvXHhDFa4')
            end)
        end Community.__Select()
    end
    
    function Plugins:Managers()
        local Managers = Plugins:MakeTab("Managers", 127866486547434) do
            Managers:Section("Developing") do
                Plugins:Button(Managers, {
                    "Copy Errors", "Copy all errors that have occurred."
                }, function()
                    pcall(_ENV.setclipboard, Utilities:TableToString(_ENV.Errors))
                end)

                Plugins:Button(Managers, {
                    "Remove Workspace", "Reset save setting file to default value."
                }, function() Configures:Unload() end)
            end

            Managers:Section("Miscellaneous") do
                Plugins:Toggle(Managers, {
                    "Smooth Mode", "Run sequencable queue loop with 0.25 delay.",
                }, "Smoothing")
                
                Plugins:Toggle(Managers, {
                    "White Screen", "Disabled 3D Rendering to improve performance.",
                }, "White Screen", function(Value) Helpers:Set3d(Value) end)

                Plugins:Toggle(Managers, {
                    "Rexecute", "Auto execute script when you hopping or rejoin server."
                }, "Rexecute", function(Value)
                    if Value then
                        pcall(_ENV.queue_on_teleport, Bundles.ScriptLoader)
                    else
                        pcall(_ENV.clear_teleport_queue)
                    end
                end)

                Plugins:Button(Managers, { 
                    "Fast Mode", "Set graphics quality to low.",
                }, function() Helpers:Low() end)
            end

            Managers:Section("Server") do
                Configures:Default("JobId", JobId)

                Plugins:Textbox(Managers, { 
                    "JobId", "Put the job id."
                }, 'JobId')

                Plugins:Button(Managers, {
                    "Join", "Connect to the server using the provided JobId."
                }, function() Helpers:Join(Bundles.Settings.JobId) end)

                Plugins:Button(Managers, {
                    "Change", "Teleport to a different public server instance."
                }, function() Helpers:Change() end)

                Plugins:Button(Managers, {
                    "Rejoin", "Reconnect to the current server instance."
                }, function() Helpers:Rejoin() end)

                Plugins:Button(Managers, {
                    "Copy JobId", "Copy the current server JobId.",
                }, function() pcall(_ENV.setclipboard, JobId) end)

                Plugins:Button(Managers, {
                    "Copy Joiner", "Copy the script and run it to join this server."
                }, function()
                    pcall(_ENV.setclipboard, `game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, "{tostring(JobId)}", game.Players.LocalPlayer)`)
                end)
            end
        end return Plugins.Library:Load()
    end return Plugins
end) return Bundles, Bundles.Settings
