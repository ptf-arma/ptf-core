/*
	Server: make a change an admin asked for. Only fn_admin calls this, once it
	has checked them (or Billet has answered for them).

	Params: [action, key, value, say, network owner, SteamID], strings but the
	last three:
	  ["add", <SteamID or "all">, <n, default 1>]  more lives (a player out of
	                           lives then respawns on their own)
	  ["sub", <SteamID or "all">, <n, default 1>]  fewer
	  ["set", <SteamID or "all">, <n>]             exactly that many (0-99)
	  ["start", "", <n>]       lives for players joining from now on (1-50)
	  ["reset", "", ""]        everyone back to the starting lives, returned bodies to 0
	  ["refund", <"d" and a death's number, or a SteamID for their latest>, ""]
	                           give back the life a death used, once
	  ["deaths", "", ""]       tell the admin the last deaths, in chat
	  ["on", "", "1" or "0"]   switch Lives on or off. Off, dying is free and
	                           anyone spectating for lack of lives respawns.
	say: tell the admin what was done (chat and Zeus; the tablet shows it)
*/
if (!isServer) exitWith {};
params ["_action", "_key", "_value", "_say", "_owner", "_uid"];
if !([_owner, _uid] call PTF_Lives_fnc_isAdmin) exitWith {};
private _admin = (PTF_Lives_book getOrDefault [_uid, ["An admin"]]) select 0;
private _done = "";

switch (_action) do {
	case "add";
	case "sub";
	case "set": {
		private _n = round parseNumber _value;
		if (_action isEqualTo "set" && {_value isEqualTo ""}) exitWith {};
		if (_action isNotEqualTo "set") then {_n = (_n max 1) * ([-1, 1] select (_action isEqualTo "add"))};
		private _users = call PTF_Lives_fnc_users;
		private _uids = if (_key isEqualTo "all") then {_users apply {_x select 0}} else {[_key]};
		{
			private _entry = PTF_Lives_book getOrDefault [_x, []];
			if (_entry isEqualTo []) then {continue};
			private _was = _entry select 1;
			private _now = ([_was + _n, _n] select (_action isEqualTo "set")) max 0 min 99;
			_done = [format ["%1 now has %2.", _entry select 0, [format ["%1 lives", _now], "1 life"] select (_now isEqualTo 1)], format ["Changed for everyone here (%1).", count _uids]] select (_key isEqualTo "all");
			if (_now isEqualTo _was) then {continue};
			_entry set [1, _now];
			diag_log format ["[PTF_Lives] %1 set %2 to %3 lives", _admin, _entry select 0, _now];
			// tell that player, if they're here
			private _who = _x;
			private _i = _users findIf {(_x select 0) isEqualTo _who};
			if (_i >= 0) then {
				[if (abs (_now - _was) isEqualTo 1) then {["sub", "add"] select (_now > _was)} else {"changed"}, _now, _admin] remoteExecCall ["PTF_Lives_fnc_notify", (_users select _i) select 1];
			};
		} forEach _uids;
	};
	case "refund": {
		private _i = -1;
		{
			if ((_key isEqualTo format ["d%1", _x select 0]) || {(_x select 1) isEqualTo _key && {(_x select 6) isEqualTo 0}}) then {_i = _forEachIndex};
		} forEach PTF_Lives_log;
		if (_i < 0) exitWith {_done = "No death of theirs to refund."};
		private _death = PTF_Lives_log select _i;
		_death params ["", "_who", "_name", "_at", "", "", "_state"];
		private _entry = PTF_Lives_book getOrDefault [_who, []];
		if (_state isNotEqualTo 0 || {_entry isEqualTo []}) exitWith {_done = "That life was already given back."};
		_death set [6, 1];
		_death set [7, _admin];
		PTF_Lives_logVersion = PTF_Lives_logVersion + 1;
		// the body earns nothing now (fn_returnBody), so nobody has to wait for it
		PTF_Lives_bodies deleteAt (_death select 0);
		_entry set [1, ((_entry select 1) + 1) min 99];
		_done = format ["Refunded %1's death at %2. They have %3.", _name, _at, [format ["%1 lives", _entry select 1], "1 life"] select ((_entry select 1) isEqualTo 1)];
		diag_log format ["[PTF_Lives] %1 refunded %2's death at %3: %4 lives", _admin, _name, _at, _entry select 1];
		private _users = call PTF_Lives_fnc_users;
		private _u = _users findIf {(_x select 0) isEqualTo _who};
		if (_u >= 0) then {["refund", _entry select 1, _admin] remoteExecCall ["PTF_Lives_fnc_notify", (_users select _u) select 1]};
	};
	case "deaths": {
		private _last = PTF_Lives_log select [(count PTF_Lives_log - 6) max 0, 6];
		{
			_x params ["", "", "_name", "_at", "_grid", "_text", "_state"];
			["text", 0, format ["%1 %2, grid %3: %4%5", _at, _name, _grid, _text, ["", " (refunded)", " (body returned)"] select _state]] remoteExecCall ["PTF_Lives_fnc_notify", _owner];
		} forEach _last;
		if (_last isEqualTo []) then {_done = "No deaths yet."};
	};
	case "reset": {
		// lives used stays: players' games watch it to notice a death (fn_clientInit)
		{_y set [1, PTF_Lives_start]; _y set [3, 0]} forEach PTF_Lives_book;
		// those deaths are settled: a refund on top would be a life too many
		PTF_Lives_log = [];
		PTF_Lives_bodies = createHashMap;
		PTF_Lives_logVersion = PTF_Lives_logVersion + 1;
		_done = format ["Everyone is back to %1 lives.", PTF_Lives_start];
		diag_log format ["[PTF_Lives] %1 reset everyone to %2 lives", _admin, PTF_Lives_start];
	};
	case "start": {
		private _n = round parseNumber _value;
		if (_n < 1 || {_n > 50}) exitWith {_done = "Starting lives must be 1 to 50."};
		PTF_Lives_start = _n;
		_done = format ["New players start with %1 lives.", _n];
		diag_log format ["[PTF_Lives] %1 set starting lives to %2", _admin, _n];
	};
	case "on": {
		private _on = _value isEqualTo "1";
		if (_on isEqualTo PTF_Lives_on) exitWith {_done = format ["Lives are already %1.", ["off", "on"] select _on]};
		PTF_Lives_on = _on;
		diag_log format ["[PTF_Lives] %1 switched Lives %2", _admin, ["off", "on"] select _on];
		["switched", [0, 1] select _on, _admin] remoteExecCall ["PTF_Lives_fnc_notify", 0];
	};
};
if (_say && {_done isNotEqualTo ""}) then {["done", 0, _done] remoteExecCall ["PTF_Lives_fnc_notify", _owner]};
call PTF_Lives_fnc_publish;
