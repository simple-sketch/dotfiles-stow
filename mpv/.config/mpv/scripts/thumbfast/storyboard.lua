-- Seekbar thumbnails from YouTube storyboards: sprite sheets holding one small
-- frame every few seconds. Sheets are downloaded when the file loads and
-- decoded to raw BGRA on hover. An image for a different time is never shown.

local msg = require "mp.msg"
local utils = require "mp.utils"

local M = {}

local OVERLAY_ID = 42     -- same as thumbfast's default, only one is ever shown
local MAX_DECODED = 8     -- decoded sheets kept in /tmp (about 2MB each)
local MAX_SHEETS = 240    -- very long videos use a lower resolution instead

local dir                 -- private temp directory, created on first use
local board               -- storyboard of the current file, nil if inactive
local want                -- {tile, x, y} under the cursor, nil if not hovering
local shown               -- what the overlay currently displays
local notify = function() end

local function round(n) return math.floor(n + 0.5) end

local function run(args, callback)
    return mp.command_native_async({
        name = "subprocess", playback_only = true, args = args,
        capture_stdout = true, capture_stderr = true,
    }, callback)
end

local function hide()
    if not shown then return end
    shown = nil
    mp.command_native_async({"overlay-remove", OVERLAY_ID}, function() end)
end

local function remove_files()
    for _, name in ipairs(dir and utils.readdir(dir, "files") or {}) do
        os.remove(dir .. "/" .. name)
    end
end

local function make_dir()
    if dir then return true end
    local res = mp.command_native({
        name = "subprocess", playback_only = false, capture_stdout = true,
        args = {"mktemp", "-d", "/tmp/thumbfast-sb.XXXXXX"},
    })
    if res and res.status == 0 then dir = res.stdout:gsub("%s+$", "") end
    return dir ~= nil
end

local function is_num(n) return type(n) == "number" and n > 0 end

-- Seconds between tiles. YouTube uses round steps, while duration/count is
-- slightly off and would drift by a whole tile towards the end.
local function tile_interval(count, duration)
    local best, best_diff
    for _, step in ipairs({1, 2, 5, 10}) do
        local diff = math.abs(count - duration / step)
        if diff <= 2 and (not best or diff < best_diff) then
            best, best_diff = step, diff
        end
    end
    return best or duration / count
end

-- Storyboard description from the JSON ytdl_hook already fetched, or nil.
local function find_board()
    local path = mp.get_property("path", "")
    local res = mp.get_property_native("user-data/mpv/ytdl/json-subprocess-result")
    if type(res) ~= "table" or res.status ~= 0 or type(res.stdout) ~= "string" then return end
    local json = utils.parse_json(res.stdout)
    if type(json) ~= "table" or type(json.formats) ~= "table" then return end
    -- The property survives file changes, so check that it is about this file.
    if json.extractor ~= "youtube" or type(json.id) ~= "string"
        or not path:find(json.id, 1, true) or not is_num(json.duration) then return end

    local boards = {}
    for _, f in ipairs(json.formats) do
        if type(f.format_id) == "string" and f.format_id:find("^sb%d")
            and is_num(f.width) and is_num(f.height) and is_num(f.fps)
            and is_num(f.rows) and is_num(f.columns)
            and type(f.fragments) == "table" and #f.fragments > 0 then
            boards[#boards + 1] = f
        end
    end
    if #boards == 0 then return end
    table.sort(boards, function(a, b) return a.width > b.width end)

    local pick = boards[#boards]
    for _, f in ipairs(boards) do
        if #f.fragments <= MAX_SHEETS then pick = f break end
    end

    local count = math.max(1, round(pick.fps * json.duration))
    local urls = {}
    for i, fragment in ipairs(pick.fragments) do urls[i] = fragment.url end
    return {
        id = json.id, format = pick.format_id, urls = urls,
        w = pick.width, h = pick.height, cols = pick.columns, rows = pick.rows,
        show_w = boards[1].width, show_h = boards[1].height,
        count = count, interval = tile_interval(count, json.duration),
        sheets = {},   -- index -> "ready" (downloaded), "decoded" or "failed"
        recent = {},   -- decoded sheet indexes, oldest first
        jobs = {},     -- running async commands
    }
end

local function sheet_of(b, tile) return math.floor(tile / (b.cols * b.rows)) end

local function display_size(b)
    local scale = mp.get_property_number("display-hidpi-scale", 1)
    return round(b.show_w * scale), round(b.show_h * scale)
end

local function touch(b, sheet)
    for i, s in ipairs(b.recent) do
        if s == sheet then table.remove(b.recent, i) break end
    end
    b.recent[#b.recent + 1] = sheet
end

local function draw()
    local b = board
    local sheet = sheet_of(b, want.tile)
    if b.sheets[sheet] ~= "decoded" then return hide() end
    touch(b, sheet)
    if shown and shown.tile == want.tile and shown.x == want.x and shown.y == want.y then return end

    local cell = want.tile % (b.cols * b.rows)
    local stride = 4 * b.cols * b.w
    local offset = math.floor(cell / b.cols) * b.h * stride + (cell % b.cols) * b.w * 4
    local dw, dh = display_size(b)
    shown = {tile = want.tile, x = want.x, y = want.y}
    mp.command_native_async({
        "overlay-add", OVERLAY_ID, want.x, want.y, dir .. "/" .. sheet .. ".bgra",
        offset, "bgra", b.w, b.h, stride, dw, dh,
    }, function() end)
end

local function evict(b)
    while #b.recent > MAX_DECODED do
        local old = table.remove(b.recent, 1)
        b.sheets[old] = "ready"
        os.remove(dir .. "/" .. old .. ".bgra")
    end
end

local decode_next

local function decode(b, sheet)
    local src = dir .. "/" .. sheet .. ".img"
    local tmp, out = dir .. "/" .. sheet .. ".tmp", dir .. "/" .. sheet .. ".bgra"
    local w, h = b.cols * b.w, b.rows * b.h
    -- The last sheet can be smaller, so pad to the full grid. The extra row
    -- keeps mpv's mapping of the bottom tiles inside the file.
    local vf = ("format=bgra,crop='min(iw,%d)':'min(ih,%d)':0:0,pad=%d:%d:0:0"):format(w, h, w, h + 1)
    b.decoding = true
    b.jobs.decode = run({
        "ffmpeg", "-nostdin", "-v", "error", "-y", "-i", src,
        "-vf", vf, "-frames:v", "1", "-f", "rawvideo", tmp,
    }, function(ok, res)
        if b ~= board then return end
        b.decoding = false
        local stat = utils.file_info(tmp)
        if ok and res.status == 0 and stat and stat.size == w * (h + 1) * 4 and os.rename(tmp, out) then
            b.sheets[sheet] = "decoded"
            -- Keep the hovered sheet newest, so prefetching never evicts it.
            touch(b, sheet)
            if want then draw() end
            evict(b)
        else
            os.remove(tmp)
            b.sheets[sheet] = "failed"
            msg.warn("could not decode storyboard sheet " .. sheet .. ": " .. (res and res.stderr or "?"))
        end
        decode_next()
    end)
end

-- One decode at a time, always chosen from the latest cursor position, so a
-- fast sweep never builds up a queue of outdated work.
function decode_next()
    local b = board
    if not b or b.decoding or not want then return end
    local sheet = sheet_of(b, want.tile)
    for _, s in ipairs({sheet, sheet + 1, sheet - 1}) do
        if b.sheets[s] == "ready" then return decode(b, s) end
    end
end

local function download(b)
    local args = {
        "curl", "--parallel", "--parallel-max", "8", "--fail", "--silent", "--show-error",
        "--location", "--globoff", "--proto", "=https", "--connect-timeout", "5",
        "--max-time", "30", "--remove-on-error",
    }
    for i, url in ipairs(b.urls) do
        args[#args + 1] = "-o"
        args[#args + 1] = dir .. "/" .. (i - 1) .. ".img"
        args[#args + 1] = url
    end
    b.jobs.download = run(args, function(_, res)
        if b ~= board then return end
        local got = 0
        for i = 0, #b.urls - 1 do
            local stat = utils.file_info(dir .. "/" .. i .. ".img")
            if stat and stat.size > 0 then
                b.sheets[i] = "ready"
                got = got + 1
            end
        end
        msg.verbose(("downloaded %d/%d storyboard sheets"):format(got, #b.urls))
        if got == 0 then
            msg.warn("storyboard download failed: " .. (res and res.stderr or "?"))
            M.reset()
            notify()
            return
        end
        decode_next()
    end)
end

function M.active() return board ~= nil end

-- Payload for thumbfast-info.
function M.info()
    local w, h = display_size(board)
    return {
        width = w, height = h, scale_factor = 1, available = true,
        disabled = not mp.get_property_number("vid"), overlay_id = OVERLAY_ID,
    }
end

-- on_change is called when the storyboard starts or stops being usable.
function M.load(on_change)
    M.reset()
    notify = on_change
    local b = find_board()
    if not b then return msg.verbose("no storyboard for this file") end
    if not make_dir() then return msg.warn("could not create a temp directory") end
    board = b
    msg.verbose(("storyboard %s %s: %dx%d, grid %dx%d, %d tiles every %gs, %d sheets"):format(
        b.id, b.format, b.w, b.h, b.cols, b.rows, b.count, b.interval, #b.urls))
    notify()
    download(b)
end

function M.thumb(time, x, y)
    time, x, y = tonumber(time), tonumber(x), tonumber(y)
    if not (board and time and x and y) then return end
    local tile = math.max(0, math.min(board.count - 1, round(time / board.interval)))
    want = {tile = tile, x = round(x), y = round(y)}
    draw()
    decode_next()
end

function M.clear()
    want = nil
    hide()
end

function M.reset()
    M.clear()
    local old = board
    board = nil
    if not old then return end
    for _, job in pairs(old.jobs) do mp.abort_async_command(job) end
    remove_files()
end

function M.shutdown()
    M.reset()
    if not dir then return end
    remove_files()
    os.remove(dir)
    dir = nil
end

return M
