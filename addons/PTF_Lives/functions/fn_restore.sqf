/*
	Server, at mission start: if this same mission was running on this server in
	the last 6 hours, carry on with its lives (fn_save), including whether Lives
	was on. An admin can start fresh with #lives reset.
*/
if (!isMultiplayer) exitWith {};
private _saved = profileNamespace getVariable ["PTF_Lives_saved", []];
if !(_saved isEqualTypeParams ["", "", [], true, 0, []]) exitWith {};
_saved params ["_mission", "_world", "_then", "_on", "_start", "_book"];
if (_mission isNotEqualTo missionName || {_world isNotEqualTo worldName}) exitWith {};
private _now = systemTimeUTC;
private _hours = ((_now select 0) - (_then select 0) + dateToNumber (_now select [0, 5]) - dateToNumber (_then select [0, 5])) * 8766;
if (_hours < -0.1 || {_hours > 6}) exitWith {};
PTF_Lives_on = _on;
PTF_Lives_start = _start;
{
	if (_x isEqualTypeArray ["", "", 0, 0] || {_x isEqualTypeArray ["", "", 0, 0, 0]}) then {PTF_Lives_book set [_x select 0, _x select [1]]};
} forEach _book;
missionNamespace setVariable ["PTF_Lives_restored", true, true]; // players are told (fn_clientInit)
diag_log format ["[PTF_Lives] carried on from %1 h ago: %2 players", _hours toFixed 1, count _book];
