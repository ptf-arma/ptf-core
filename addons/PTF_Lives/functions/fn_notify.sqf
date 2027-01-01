/*
	Client: a short notice about this player's lives (CBA's notification, top
	right). Remote-executed by the server for admin changes.

	Params: [kind, number, admin's name]
	  "left"     lives left after using one
	  "out"      none left: spectating
	  "add"      an admin gave one ("sub": took one)
	  "refund"   an admin gave back the life a death used
	  "text"     a line for the chat only (the text is in place of the name)
	  "switched" Lives switched on (1) or off (0)
	  "changed"  an admin set them to something else
	  "returned" someone turned this player's body in
	  "restored" the last session's lives were carried on
	  "allOut"   everyone connected is out of lives
	  "done"     what an admin's own command did (the text is in place of the name)
	  "refused"  not an admin
*/
if (!hasInterface) exitWith {};
if (isRemoteExecuted && {remoteExecutedOwner != 2}) exitWith {};
params [["_kind", "", [""]], ["_n", 0, [0]], ["_by", "", [""]]];
private _lives = [format ["%1 lives", _n], "1 life"] select (_n isEqualTo 1);
private _text = switch (_kind) do {
	case "left": {[format ["%1 left", _lives], "No lives left"] select (_n <= 0)};
	case "out": {
		if (getPlayerUID player in (missionNamespace getVariable ["PTF_Lives_admins", []])) then {
			"No lives left. You're an admin: type #lives add me in chat."
		} else {
			"No lives left. You'll be back if someone returns your body or an admin gives you a life."
		}
	};
	case "add": {format ["%1 gave you a life. %2 left.", _by, _lives]};
	case "sub": {format ["%1 took a life. %2 left.", _by, _lives]};
	case "changed": {format ["%1 changed your lives. %2 left.", _by, _lives]};
	case "returned": {format ["%1 brought your body back. %2 left.", _by, _lives]};
	case "refund": {format ["%1 refunded your death. %2 left.", _by, _lives]};
	case "text": {_by};
	case "restored": {"Carried on from before the restart. An admin can type #lives reset to start fresh."};
	case "done": {_by};
	case "allOut": {"Everyone is out of lives. An admin can type #lives add all in chat."};
	case "switched": {["Lives are off: respawn is free.", "Lives are on."] select (_n isEqualTo 1)};
	case "refused": {"Only admins can change lives."};
	default {""};
};
if (_text isEqualTo "") exitWith {};
systemChat format ["Lives: %1", _text];
if (_kind isNotEqualTo "text" && {!isNil "CBA_fnc_notify"}) then {[["Lives", 1.2], [_text]] call CBA_fnc_notify};
