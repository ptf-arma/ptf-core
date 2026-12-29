/*
	Server, remote-executed by the player who turned a body bag in (fn_initBags).
	Who that was comes from the network connection. They must be alive and beside
	the bag, and the bag at a casualty collection point.

	Params: [bag]
*/
if (!isServer) exitWith {};
params [["_bag", objNull, [objNull]]];
([] call PTF_Lives_fnc_callerUid) params ["", "_uid", "_unit"];
if (_uid isEqualTo "" || {isNull _bag} || {!alive _unit} || {_unit distance _bag > 10}) exitWith {};
if !([_bag] call PTF_Lives_fnc_atCcp) exitWith {};
[_bag, _uid] call PTF_Lives_fnc_returnBody;
