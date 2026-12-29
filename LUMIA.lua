--[[
  LUMIA Hub · base connection
  repo   : https://github.com/jaygoswami7014/Lumia-Hub
  loader : LUMIAHub
  usage  : loadstring(game:HttpGet("https://raw.githubusercontent.com/jaygoswami7014/Lumia-Hub/main/LUMIAHub"))()

  Base only — no modules yet. Modules get added on operator spec.
--]]

local HUB_VERSION = "0.1.0"

local genv = (type(getgenv) == "function" and getgenv()) or _G

local function identify()
    local ok, name = pcall(function()
        if type(identifyexecutor) == "function" then return identifyexecutor() end
        return "unknown"
    end)
    if ok and type(name) == "string" and #name > 0 then return name end
    return "unknown"
end

genv.LUMIA = {
    version  = HUB_VERSION,
    executor = identify(),
    userId   = game:GetService("Players").LocalPlayer.UserId,
    placeId  = game.PlaceId,
    gameId   = game.GameId,
    jobId    = game.JobId,
    loadedAt = os.time(),
}

print(("[LUMIA] connected · v%s · executor: %s · place: %d"):format(HUB_VERSION, genv.LUMIA.executor, game.PlaceId))
