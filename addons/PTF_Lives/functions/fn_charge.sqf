/*
	Server: a player used a life (died, or left while unconscious).

	Once per body per player: the unit remembers whose life it already cost, so
	a body that dies after its player left unconscious, or one retired by
	fn_retire, isn't charged twice. A different player who later takes the same
	slot is charged for their own deaths.

	The mark names the body as well as the player: Arma copies a unit's variables
	to the new body at respawn, so a mark with only the player in it came along
	and no death after the first was ever counted.

	Params: [unit, SteamID, reason for the log]
*/
params ["_unit", "_uid", "_why"];
if ((_unit getVariable ["PTF_Lives_charged", []]) isEqualTo [_uid, _unit]) exitWith {};
_unit setVariable ["PTF_Lives_charged", [_uid, _unit]];
// off: dying is free
if (!PTF_Lives_on) exitWith {};

private _entry = PTF_Lives_book getOrDefault [_uid, []];
if (_entry isEqualTo []) then {
	_entry = [name _unit, PTF_Lives_start, 0];
	PTF_Lives_book set [_uid, _entry];
};
_entry set [1, ((_entry select 1) - 1) max 0];
_entry set [2, (_entry select 2) + 1];
// this body can earn the life back, if someone brings it in (fn_bagged). Names the
// body, like the mark above.
_unit setVariable ["PTF_Lives_cost", _unit];
private _bag = _unit getVariable ["PTF_Lives_bag", objNull];
if (!isNull _bag) then {_bag setVariable ["PTF_Lives_body", [_uid, _entry select 0, true], true]};
diag_log format ["[PTF_Lives] %1 %2: %3 lives left", _entry select 0, _why, _entry select 1];
call PTF_Lives_fnc_publish;
