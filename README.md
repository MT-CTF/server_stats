# server_stats

Writes basic server data (current map/match, players online, etc) as JSON to `<world>/tmp/ctf_stats.json` whenever it changes. The `tmp` folder must already exist.

CTF's website app polls that file. It is replaced atomically, so it can be read at any time.
