/*
	Server, every half minute: ask Billet again about anyone it said yes for five
	minutes ago or more, so taking "Manage lives" away works during a mission.
	The answer comes back through fn_serverInit's blk_role handler.
*/
if (isNil "blk_fnc_role") exitWith {};
private _here = (call PTF_Lives_fnc_users) apply {_x select 0};
{
	_y params ["_allowed", "_at"];
	if (_allowed && {_x in _here} && {diag_tickTime - _at > 300}) then {
		_y set [1, diag_tickTime]; // whatever comes back, not again for five minutes
		[_x, "lives_role"] call blk_fnc_role;
	};
} forEach PTF_Lives_billet;
