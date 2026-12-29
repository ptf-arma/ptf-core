/*
	Server: a player's body has been turned in. Its player gets the life back that
	this death cost them, once: the bag is taken away. If they were out of lives,
	they respawn on their own. Whoever turned it in gets the credit, counted for
	this mission and, kept in the server's profile, for all missions.

	Params: [bag, SteamID of who turned it in]
*/
params ["_bag", "_by"];
private _body = _bag getVariable ["PTF_Lives_body", []];
if (_body isEqualTo []) exitWith {};
_body params ["_uid", "_name", "_cost"];
// at once, so two people finishing together can't both hand in the same bag
_bag setVariable ["PTF_Lives_body", nil, true];
deleteVehicle _bag;

private _credit = PTF_Lives_book getOrDefault [_by, []];
private _byName = _credit param [0, "Someone"];
if (_credit isNotEqualTo []) then {_credit set [3, (_credit param [3, 0]) + 1]};
PTF_Lives_ever set [_by, [_byName, ((PTF_Lives_ever getOrDefault [_by, ["", 0]]) select 1) + 1]];
profileNamespace setVariable ["PTF_Lives_returnedEver", (keys PTF_Lives_ever) apply {[_x] + (PTF_Lives_ever get _x)}];
saveProfileNamespace;

private _entry = PTF_Lives_book getOrDefault [_uid, []];
private _back = _cost && {_entry isNotEqualTo []};
if (_back) then {_entry set [1, ((_entry select 1) + 1) min 99]};
diag_log format ["[PTF_Lives] %1 returned %2's body%3", _byName, _name, ["", format [": %1 lives", _entry param [1, 0]]] select _back];

private _users = call PTF_Lives_fnc_users;
private _tell = {
	params ["_who", "_message"];
	private _i = _users findIf {(_x select 0) isEqualTo _who};
	if (_i >= 0) then {_message remoteExecCall ["PTF_Lives_fnc_notify", (_users select _i) select 1]};
};
if (_back) then {[_uid, ["returned", _entry select 1, _byName]] call _tell};
if (_by isNotEqualTo _uid) then {
	[_by, ["done", 0, format ["You returned %1's body.%2", _name, ["", " They get a life back."] select _back]]] call _tell;
};
call PTF_Lives_fnc_publish;
