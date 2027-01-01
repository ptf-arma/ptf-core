/*
	Client: the #lives chat command (CBA), the way to manage lives while dead or
	spectating, when the tablet can't be opened. Everyone may type it; the server
	decides who may change anything (fn_admin). Names are matched here, against
	the list everyone already has.

	#lives                     your lives, and help
	#lives list                everyone's lives
	#lives bodies              who has returned bodies, this mission and in all
	#lives add <who> [n]       give lives (one if no number)
	#lives take <who> [n]      take lives
	#lives set <who> <n>       set lives
	#lives deaths              the last deaths, and what killed them
	#lives refund <who>        give back the life their latest death used
	#lives start <n>           lives new players start with
	#lives reset               everyone back to the starting lives
	#lives on / off
	<who>: a name or part of one, "me", or "all" (everyone connected)

	Params: [text after the command]
*/
params [["_text", "", [""]]];
private _say = {systemChat format ["Lives: %1", _this]};
private _words = _text splitString " ";
private _cmd = toLower (_words param [0, ""]);
private _table = missionNamespace getVariable ["PTF_Lives_table", []];
private _send = {_this remoteExecCall ["PTF_Lives_fnc_admin", 2]};

switch (_cmd) do {
	case "on": {["on", "", "1", true] call _send};
	case "off": {["on", "", "0", true] call _send};
	case "reset": {["reset", "", "", true] call _send};
	case "deaths": {["deaths", "", "", true] call _send};
	case "start": {["start", "", _words param [1, ""], true] call _send};
	case "list": {
		private _names = _table apply {format ["%1 %2", _x select 1, _x select 2]};
		(["nobody yet", _names joinString ", "] select (_names isNotEqualTo [])) call _say;
	};
	case "bodies": {
		private _by = _table select {(_x param [6, 0]) > 0};
		_by = _by apply {format ["%1 %2 (%3 in all missions)", _x select 1, _x select 5, _x select 6]};
		(["no bodies returned yet", "bodies returned: " + (_by joinString ", ")] select (_by isNotEqualTo [])) call _say;
	};
	case "add";
	case "give";
	case "take";
	case "sub";
	case "refund";
	case "set": {
		private _action = switch (_cmd) do {case "take"; case "sub": {"sub"}; case "set": {"set"}; case "refund": {"refund"}; default {"add"}};
		private _who = _words select [1];
		// a last word that is only digits is the number of lives
		private _n = "";
		private _last = _who param [(count _who - 1) max 0, ""];
		if (_last isNotEqualTo "" && {(_last splitString "0123456789") isEqualTo []} && {count _who > 1}) then {
			_n = _last;
			_who deleteAt (count _who - 1);
		};
		private _name = toLower (_who joinString " ");
		if (_action isEqualTo "refund" && {_name in ["", "all"]}) exitWith {"type #lives refund <name or me>" call _say};
		if (_name isEqualTo "" || {_action isEqualTo "set" && {_n isEqualTo ""}}) exitWith {
			(["type #lives add <name, me or all>", "type #lives set <name, me or all> <number>"] select (_action isEqualTo "set")) call _say;
		};
		if (_name isEqualTo "all") exitWith {[_action, "all", _n, true] call _send};
		if (_name isEqualTo "me") exitWith {[_action, getPlayerUID player, _n, true] call _send};
		private _found = _table select {(toLower (_x select 1)) isEqualTo _name};
		if (_found isEqualTo []) then {_found = _table select {((toLower (_x select 1)) find _name) >= 0}};
		switch (count _found) do {
			case 0: {(format ["no player called %1", _who joinString " "]) call _say};
			case 1: {[_action, (_found select 0) select 0, _n, true] call _send};
			default {(format ["which one? %1", (_found apply {_x select 1}) joinString ", "]) call _say};
		};
	};
	default {
		private _mine = call PTF_Lives_fnc_mine;
		if !(missionNamespace getVariable ["PTF_Lives_on", false]) then {
			"off, respawn is free" call _say;
		} else {
			(format ["you have %1", _mine param [2, "none listed yet"]]) call _say;
		};
		"#lives list, #lives bodies. Admins: #lives add, take or set <name, me or all> <number>, refund <name>, deaths, start <number>, reset, on, off" call _say;
	};
};
