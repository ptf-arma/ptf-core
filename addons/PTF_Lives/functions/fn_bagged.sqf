/*
	Server: a body went into an ACE body bag (ACE's ace_placedInBodyBag event).
	If it was a player's, the bag remembers whose, by name and SteamID, wherever it
	is carried, loaded or flown. Turning it in is fn_turnIn.

	PTF_Lives_body on the bag, public: [SteamID, name, it cost them a life, the
	death's number in the log]. The third is false for a death while Lives was off:
	there is no life to give back.

	Params: [body, bag, it went into a grave instead]
*/
params ["_body", "_bag", ["_isGrave", false]];
if (!isServer || {_isGrave} || {isNull _bag} || {_body isKindOf "ACE_bodyBagObject"}) exitWith {};
private _uid = _body getVariable ["PTF_Lives_uid", ""];
if (_uid isEqualTo "") then {_uid = getPlayerUID _body};
if (_uid isEqualTo "") exitWith {}; // not a player
private _name = (PTF_Lives_book getOrDefault [_uid, [name _body]]) select 0;
// someone bagged while unconscious dies of it, and may be charged after this
// (fn_charge then fills in the last one)
_body setVariable ["PTF_Lives_bag", _bag];
(_body getVariable ["PTF_Lives_deathId", []]) params [["_whose", objNull], ["_id", 0]];
private _cost = _whose isEqualTo _body;
if (!_cost) then {_id = 0};
_bag setVariable ["PTF_Lives_body", [_uid, _name, _cost, _id], true];
if (_id in PTF_Lives_bodies) then {(PTF_Lives_bodies get _id) set [2, _bag]};
diag_log format ["[PTF_Lives] %1's body was bagged", _name];
