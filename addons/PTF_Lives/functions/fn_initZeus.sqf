/*
	Client: lives in Zeus, for admins who run the mission from there, dead or
	alive. Needs Zeus Enhanced; without it nothing is registered.
	- Modules, under "PTF Lives": change lives (any player from a list, or
	  everyone, so a dead player's body needn't be found) and Lives settings.
	- Right click on players: Lives > Give a life / Take a life.
	Being Zeus isn't enough on its own: the server lets only admins change
	anything (fn_isAdmin).
*/
if (!hasInterface) exitWith {};

if (isClass (configFile >> "CfgPatches" >> "zen_custom_modules")) then {
	["PTF Lives", "Change lives", {
		private _table = missionNamespace getVariable ["PTF_Lives_table", []];
		private _uids = ["all"] + (_table apply {_x select 0});
		private _names = ["Everyone here"] + (_table apply {format ["%1 (%2)", _x select 1, _x select 2]});
		["Change lives", [
			["COMBO", "Player", [_uids, _names, 0]],
			["COMBO", "Do", [["add", "sub", "set"], ["Give", "Take", "Set to"], 0]],
			["SLIDER", "Lives", [0, 20, 1, 0]]
		], {
			params ["_values"];
			_values params ["_who", "_action", "_n"];
			[_action, _who, (round _n) toFixed 0, true] remoteExecCall ["PTF_Lives_fnc_admin", 2];
		}] call zen_dialog_fnc_create;
	}] call zen_custom_modules_fnc_register;

	["PTF Lives", "Lives settings", {
		["Lives settings", [
			["CHECKBOX", ["Use lives", "Off: everyone respawns freely"], missionNamespace getVariable ["PTF_Lives_on", false]],
			["SLIDER", ["Starting lives", "For players joining for the first time"], [1, 50, missionNamespace getVariable ["PTF_Lives_start", 3], 0]]
		], {
			params ["_values"];
			_values params ["_on", "_start"];
			if (_on isNotEqualTo (missionNamespace getVariable ["PTF_Lives_on", false])) then {
				["on", "", ["0", "1"] select _on, true] remoteExecCall ["PTF_Lives_fnc_admin", 2];
			};
			_start = round _start;
			if (_start isNotEqualTo (missionNamespace getVariable ["PTF_Lives_start", 3])) then {
				["start", "", _start toFixed 0, true] remoteExecCall ["PTF_Lives_fnc_admin", 2];
			};
		}] call zen_dialog_fnc_create;
	}] call zen_custom_modules_fnc_register;
};

if (isClass (configFile >> "CfgPatches" >> "zen_context_menu")) then {
	private _any = {
		params ["", "_objects"];
		_objects findIf {isPlayer _x} >= 0
	};
	private _do = {
		params ["", "_objects", "", "", "", "", "_action"];
		{
			[_action, getPlayerUID _x, "", true] remoteExecCall ["PTF_Lives_fnc_admin", 2];
		} forEach (_objects select {isPlayer _x});
	};
	[["PTF_Lives", "Lives", "", {}, _any] call zen_context_menu_fnc_createAction, [], 0] call zen_context_menu_fnc_addAction;
	[["PTF_Lives_give", "Give a life", "", _do, _any, "add"] call zen_context_menu_fnc_createAction, ["PTF_Lives"], 1] call zen_context_menu_fnc_addAction;
	[["PTF_Lives_take", "Take a life", "", _do, _any, "sub"] call zen_context_menu_fnc_createAction, ["PTF_Lives"], 0] call zen_context_menu_fnc_addAction;
};
