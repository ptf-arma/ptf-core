/*
	Server: put what killed a player into words, for the admins' death log. Kept
	on the body until the death is counted (fn_charge), and written into the log
	if it already was: the reports of one death arrive in any order.

	"no attacker" is what an unfair death looks like (a glitch, a fall, a crash).

	Params: [unit, ACE's cause of death ("" without it), killer, instigator]
*/
params ["_unit", "_cause", ["_killer", objNull], ["_instigator", objNull]];
private _by = if (isNull _instigator) then {_killer} else {_instigator};
private _vehicle = objectParent _unit;
// not every report names the attacker: keep one that did
(_unit getVariable ["PTF_Lives_why", []]) params [["_before", objNull], "", ["_named", objNull]];
if (_before isEqualTo _unit && {!isNull _named} && {isNull _by || {_by in [_unit, _vehicle]}}) then {_by = _named};
private _how = switch (true) do {
	case ((_cause select [0, 13]) isEqualTo "CardiacArrest"): {"died of wounds"};
	case (_cause isEqualTo "buried_alive"): {"put in a body bag alive"};
	case (_cause isEqualTo "respawn_button"): {"used Respawn"};
	case (_cause isEqualTo "Hunger/Thirst empty"): {"hunger or thirst"};
	default {"killed"};
};
private _who = switch (true) do {
	case (_cause in ["buried_alive", "respawn_button", "Hunger/Thirst empty"]): {""};
	case (isNull _by || {_by isEqualTo _unit} || {_by isEqualTo _vehicle}): {"no attacker"};
	default {
		private _name = if (isPlayer _by) then {name _by} else {getText (configOf _by >> "displayName")};
		format ["by %1, %2 m", _name, round (_by distance _unit)]
	};
};
private _in = if (isNull _vehicle) then {""} else {"in " + getText (configOf _vehicle >> "displayName")};
private _text = ([_how, _who, _in] select {_x isNotEqualTo ""}) joinString ", ";

// names the body: Arma copies a unit's variables to the next one (fn_charge)
_unit setVariable ["PTF_Lives_why", [_unit, _text, [_by, objNull] select (_by in [_unit, _vehicle])]];
(_unit getVariable ["PTF_Lives_deathId", []]) params [["_body", objNull], ["_id", 0]];
if (_body isNotEqualTo _unit) exitWith {};
private _i = PTF_Lives_log findIf {(_x select 0) isEqualTo _id};
if (_i < 0) exitWith {};
(PTF_Lives_log select _i) set [5, _text];
PTF_Lives_logVersion = PTF_Lives_logVersion + 1;
