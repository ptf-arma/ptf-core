/*
	Is this object at a casualty collection point? One is:
	- within 15 m of a "Casualty Collection Point" (PTF_Lives_CCP, in Eden and
	  Zeus), or of anything a mission made into one, from its init:
	  this setVariable ["PTF_Lives_ccp", true, true];
	- anywhere aboard Peral's LHA, flight deck or hangar.

	Params: [object]. Runs on any machine; the server decides (fn_turnIn).
*/
params ["_object"];
if ((_object nearObjects 15) findIf {_x getVariable ["PTF_Lives_ccp", getNumber (configOf _x >> "PTF_Lives_ccp") > 0]} >= 0) exitWith {true};

// the ship's origin is amidships at the waterline; the flight deck, elevators
// included, is about 257 x 50 m
private _height = (getPosASL _object) select 2;
(nearestObjects [_object, ["Peral_LHA"], 200]) findIf {
	(_x worldToModel ASLToAGL getPosASL _object) params ["_across", "_along"];
	abs _across < 26 && {abs _along < 135} && {_height - ((getPosASL _x) select 2) > 2}
} >= 0
