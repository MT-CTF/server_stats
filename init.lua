local OUTDIR = core.get_worldpath() .. "/tmp"
local OUTFILE = OUTDIR .. "/ctf_stats.json"
local TMPFILE = OUTFILE .. ".tmp"

if not core.path_exists(OUTDIR) then
	core.log("error", "[server_stats] Can't find path " .. OUTDIR)
end

local cache = {}

local function get_player_list()
	local player_names = {}
	for _, player in ipairs(minetest.get_connected_players()) do
		if not core.check_player_privs(player, {spectate = true}) then
			table.insert(player_names, player:get_player_name())
		end
	end
	return player_names, #player_names
end

-- A regular file, not a FIFO: the server must never wait on the website.
-- The rename swaps the file in one go, so readers never see partial JSON.
local function update(data)
	if not core.path_exists(OUTDIR) then return end

	local json = core.write_json(data)
	core.log("action", "[server_stats] Writing data: " .. json)

	local file, err = io.open(TMPFILE, "w")
	local ok = file
	if ok then ok, err = file:write(json) end
	if ok then ok, err = file:close() end
	if ok then ok, err = os.rename(TMPFILE, OUTFILE) end

	if not ok then
		core.log("error", "[server_stats] Writing " .. OUTFILE .. " failed: " .. tostring(err))
	end
end

ctf_api.register_on_new_match(function()
	cache.current_map = {
		name = ctf_map.current_map.name,
		technical_name = ctf_map.current_map.dirname,
		start_time = os.time(), -- Can be converted to local date here https://www.unixtimestamp.com/
	}
	cache.current_mode = {
		name = ctf_modebase.current_mode,
		matches = ctf_modebase.current_mode_matches,
		matches_played = ctf_modebase.current_mode_matches_played,
	}
	update(cache)
end)

minetest.register_on_joinplayer(function()
	local player_names, player_count = get_player_list()
	cache.player_info = {
		players = player_names,
		count = player_count
	}
	update(cache)
end)

minetest.register_on_leaveplayer(function()
	minetest.after(0, function()
		local player_names, player_count = get_player_list()
		cache.player_info = {
			players = player_names,
			count = player_count
		}
		update(cache)
	end)
end)

minetest.register_on_shutdown(function()
	cache = {
		error = 1,
		error_message = "Server has shut down (or is restarting). Try again later",
	}

	update(cache)
end)
