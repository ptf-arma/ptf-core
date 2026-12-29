/*
	Client: ACE interactions on a player's body bag.
	- Check tag: whose body it is, and whether this is a place to turn it in.
	- Turn in <name>: at a casualty collection point (fn_atCcp), 5 seconds.
*/
private _isTagged = {!isNil {(_this select 0) getVariable "PTF_Lives_body"}};

private _check = ["PTF_Lives_check", "Check tag", "", {
	params ["_bag"];
	private _name = (_bag getVariable "PTF_Lives_body") select 1;
	private _where = ["Take it to a casualty collection point.", "It can be turned in here."] select ([_bag] call PTF_Lives_fnc_atCcp);
	[[_name, 1.2], [_where]] call CBA_fnc_notify;
}, _isTagged] call ace_interact_menu_fnc_createAction;

private _turnIn = ["PTF_Lives_turnIn", "Turn in body", "", {
	params ["_bag", "_player"];
	[5, [_bag, _player], {
		(_this select 0) params ["_bag"];
		[_bag] remoteExecCall ["PTF_Lives_fnc_turnIn", 2];
	}, {}, "Turning in the body", {
		(_this select 0) params ["_bag", "_player"];
		!isNull _bag && {_player distance _bag < 6}
	}] call ace_common_fnc_progressBar;
}, {
	(_this call {!isNil {(_this select 0) getVariable "PTF_Lives_body"}}) && {[_this select 0] call PTF_Lives_fnc_atCcp}
}, {}, [], [0, 0, 0], 5, [false, false, false, false, false], {
	params ["_bag", "", "", "_action"];
	_action set [1, format ["Turn in %1", (_bag getVariable ["PTF_Lives_body", ["", "body"]]) select 1]];
}] call ace_interact_menu_fnc_createAction;

{
	["ACE_bodyBagObject", 0, ["ACE_MainActions"], _x, true] call ace_interact_menu_fnc_addActionToClass;
} forEach [_check, _turnIn];
