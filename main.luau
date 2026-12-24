repeat task.wait(0.1)
until game:GetService('Players') and game:GetService('Players').LocalPlayer and game:GetService('Players').LocalPlayer:FindFirstChildOfClass('PlayerGui')

local _ENV = (getgenv or getrenv or getfenv)()

local Owner = "vita8it"
local Repository = "Xynapse"

local Github = "https://raw.githubusercontent.com"

local Games = {
    [ 994732206 ] = "3166eef178bf3396c23170ea7595ad93"
}

local Importer = {} do
    Importer.IsDowned = true
end

local WorkSpace = game:GetService('Workspace')
local Players = game:GetService('Players')

local Player = Players.LocalPlayer
local GameId = game.GameId

function Importer:LoadScript(Signature)
    if type(Signature) ~= "string" then
        return nil
    end

    local Url = string.format(
        "%s/%s/%s/main/Obfuscated/%s",
        Github, Owner,
        Repository, Signature
    )

    local Success, Result = pcall(function()
        return game:HttpGet(Url)
    end)

    if not Success or type(Result) ~= "string" then
        return nil, Player:Kick("Failed to fetch script.")
    end

    return loadstring(Result)
end

local Signature = Games[ GameId ]

if Signature then 
    if Importer.IsDowned then
        return Player:Kick("Xynapse was downed for now.")
    end
    return Importer:LoadScript(Signature)() 
end

Player:Kick("Game not support.")
