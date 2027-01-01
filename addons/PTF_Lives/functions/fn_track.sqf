/*
	Server, from fn_publish: send the parts of the state only some players get.

	PTF_Lives_deaths, to admins: the latest 50 deaths that used a life, newest
	first, each [id, SteamID, name, in-game time, grid, what killed them, state,
	who refunded it or turned the body in]. State: 0 life used, 1 refunded, 2 body
	returned.

	PTF_Lives_myBody, to each player out of lives: how close their body is to being
	brought back, for the panel on their spectator screen (fn_panel):
	  [stage, object to look at, who or what is moving it]
	  0 nothing left to bring back   1 in the field   2 bagged
	  3 bagged and on the move       4 at a collection point
	Of several bodies, the one furthest along. The object is networked, so the
	player's game works out the place itself.

	Params: [SteamID -> [network owner, unit], SteamIDs of admins, SteamIDs of players out]
*/
params ["_users", "_admins", "_out"];
private _send = {
	params ["_owner", "_name", "_value"];
	if (_owner isEqualTo clientOwner) then {
		missionNamespace setVariable [_name, _value];
	} else {
		missionNamespace setVariable [_name, _value, _owner];
	};
};

private _deaths = [];
{
	private _mark = [(_users get _x) select 0, PTF_Lives_logVersion];
	if ((PTF_Lives_logSent getOrDefault [_x, []]) isEqualTo _mark) then {continue};
	PTF_Lives_logSent set [_x, _mark];
	if (_deaths isEqualTo []) then {
		_deaths = PTF_Lives_log select [(count PTF_Lives_log - 50) max 0, 50];
		reverse _deaths;
	};
	[_mark select 0, "PTF_Lives_deaths", _deaths] call _send;
} forEach _admins;

if (_out isEqualTo []) exitWith {PTF_Lives_bodySent = createHashMap};

// who has hold of it: ACE moves a stand-in for a corpse, and the bag itself
private _hands = [];
{
	private _person = _x;
	{
		private _held = _person getVariable [_x, objNull];
		if (!isNull _held) then {_hands pushBack [_person, _held, (_held getVariable ["ace_dragging_original", []]) param [0, _held]]};
	} forEach ["ace_dragging_carriedObject", "ace_dragging_draggedObject"];
} forEach (allPlayers select {alive _x});
private _stageOf = {
	params ["_corpse", "_bag"];
	private _thing = if (isNull _bag) then {_corpse} else {_bag};
	if (isNull _thing) exitWith {[0, objNull, ""]};
	private _i = _hands findIf {_thing in _x};
	private _holder = if (_i < 0) then {objNull} else {(_hands select _i) select 0};
	// ACE cargo hangs what is loaded under the vehicle, out of sight
	private _vehicle = [attachedTo _thing, objectParent _thing] select (_thing isEqualTo _corpse);
	if (isNull _holder && {!isNull _vehicle} && {!(_vehicle isKindOf "CAManBase")}) exitWith {
		[[3, 1] select (isNull _bag), _vehicle, getText (configOf _vehicle >> "displayName")]
	};
	if (!isNull _holder) exitWith {[[3, 1] select (isNull _bag), _holder, name _holder]};
	if (isNull _bag) exitWith {[1, _corpse, ""]};
	[[2, 4] select ([_bag] call PTF_Lives_fnc_atCcp), _bag, ""]
};
private _best = createHashMap;
{
	private _id = _x;
	_y params ["_uid", "_corpse", "_bag"];
	// turned in, buried or deleted: nothing will come of it
	if (isNull _corpse && {isNull _bag}) then {PTF_Lives_bodies deleteAt _id; continue};
	if !(_uid in _out) then {continue};
	private _stage = [_corpse, _bag] call _stageOf;
	if ((_stage select 0) >= ((_best getOrDefault [_uid, [0]]) select 0)) then {_best set [_uid, _stage]};
} forEach +PTF_Lives_bodies;

{
	private _owner = (_users get _x) select 0;
	private _stage = _best getOrDefault [_x, [0, objNull, ""]];
	(PTF_Lives_bodySent getOrDefault [_x, [[], -1, 0]]) params ["_was", "_to", "_at"];
	// again every 10 s, for a game that was still loading the first time
	if (_was isEqualTo _stage && {_to isEqualTo _owner} && {diag_tickTime - _at < 10}) then {continue};
	PTF_Lives_bodySent set [_x, [_stage, _owner, diag_tickTime]];
	[_owner, "PTF_Lives_myBody", _stage] call _send;
} forEach _out;
