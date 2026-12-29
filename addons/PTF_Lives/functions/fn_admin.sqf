/*
	Server, remote-executed by an admin: the Lives tab (fn_tablet), the #lives
	chat command (fn_chat) or Zeus (fn_initZeus). Works out who is asking and
	whether they may; fn_apply makes the change.

	Who is asking comes from the network connection, never the arguments. Someone
	Billet hasn't been asked about yet (it is normally asked when they open their
	tablet, which a dead player can't) is asked about now, and their request waits
	for the answer (fn_serverInit's blk_role handler).

	Params: [action, key, value, say what was done (default: false)]; see fn_apply
*/
if (!isServer) exitWith {};
params [["_action", "", [""]], ["_key", "", [""]], ["_value", "", [""]], ["_say", false, [false]]];
([] call PTF_Lives_fnc_callerUid) params ["_owner", "_uid"];
if (_uid isEqualTo "") exitWith {};
private _request = [_action, _key, _value, _say, _owner, _uid];
if ([_owner, _uid] call PTF_Lives_fnc_isAdmin) exitWith {_request call PTF_Lives_fnc_apply};

// already being asked: this one waits too, in order
if (_uid in PTF_Lives_waiting && {count (PTF_Lives_waiting get _uid) < 20}
	&& {diag_tickTime - (PTF_Lives_askedNow getOrDefault [_uid, -1e6]) < 30}) exitWith {
	(PTF_Lives_waiting get _uid) pushBack _request;
};
// ask Billet, at most every 10 s each
if (!isNil "blk_fnc_role" && {diag_tickTime - (PTF_Lives_askedNow getOrDefault [_uid, -1e6]) > 10}
	&& {[_uid, "lives_role"] call blk_fnc_role}) exitWith {
	PTF_Lives_askedNow set [_uid, diag_tickTime];
	PTF_Lives_waiting set [_uid, [_request]];
};
diag_log format ["[PTF_Lives] refused %1 from %2: not an admin", _action, _uid];
["refused"] remoteExecCall ["PTF_Lives_fnc_notify", _owner];
