-- Loads the unmodified upstream thumbfast.lua and puts YouTube storyboards
-- (storyboard.lua) in front of it. Never edit thumbfast.lua: updating it means
-- overwriting that one file (see the mpv README).
--
-- uosc only talks to a script named "thumbfast", so both providers must live
-- in this one script. Upstream gets a private `mp` whose message functions are
-- intercepted here; when no storyboard is active everything passes through.

local msg = require "mp.msg"
local utils = require "mp.utils"
local storyboard = require "storyboard"

local upstream = {}      -- upstream's "thumb" and "clear" handlers
local upstream_info      -- last thumbfast-info JSON sent by upstream
local compatible = false -- upstream still talks to mpv the way we expect

local function send_info(json)
    mp.command_native_async({"script-message", "thumbfast-info", json}, function() end)
end

-- Tell the UI about whichever provider is active now.
local function publish()
    if storyboard.active() then
        send_info(utils.format_json(storyboard.info()))
    elseif upstream_info then
        send_info(upstream_info)
    end
end

-- Returns true if the command was a thumbfast-info message, now handled here.
local function intercept(args)
    if type(args) ~= "table" or args[1] ~= "script-message" or args[2] ~= "thumbfast-info" then
        return false
    end
    upstream_info = args[3]
    publish()
    return true
end

local proxy = setmetatable({}, {__index = mp})

function proxy.register_script_message(name, fn)
    if name == "thumb" or name == "clear" then
        upstream[name] = fn
    else
        mp.register_script_message(name, fn)
    end
end

function proxy.command_native_async(args, callback)
    if intercept(args) then return end
    return mp.command_native_async(args, callback)
end

function proxy.command_native(args, default)
    if intercept(args) then return end
    return mp.command_native(args, default)
end

function proxy.commandv(...)
    if intercept({...}) then return true end
    return mp.commandv(...)
end

-- Registered before upstream loads, so these run before upstream's handlers.
mp.register_event("file-loaded", function()
    if compatible then storyboard.load(publish) end
    mp.add_timeout(1, function()
        if compatible and not upstream_info then
            compatible = false
            storyboard.reset()
            send_info('{"width":0,"height":0,"disabled":true}')
            msg.error("thumbfast-info not intercepted; thumbfast.lua changed? Storyboards are off.")
        end
    end)
end)
mp.register_event("end-file", storyboard.reset)
mp.register_event("shutdown", storyboard.shutdown)

local env = setmetatable({mp = proxy}, {__index = _G})
local chunk = assert(loadfile(mp.get_script_directory() .. "/thumbfast.lua", "t", env))
if setfenv then setfenv(chunk, env) end -- Lua 5.1 / LuaJIT ignore loadfile's env
chunk()

compatible = upstream.thumb ~= nil and upstream.clear ~= nil
if not compatible then
    msg.error("thumb/clear handlers not found; thumbfast.lua changed? Storyboards are off.")
end

mp.register_script_message("thumb", function(...)
    if storyboard.active() then
        storyboard.thumb(...)
    elseif upstream.thumb then
        upstream.thumb(...)
    end
end)
mp.register_script_message("clear", function(...)
    storyboard.clear()
    if upstream.clear then upstream.clear(...) end
end)

mp.observe_property("display-hidpi-scale", "native", function()
    if storyboard.active() then publish() end
end)
