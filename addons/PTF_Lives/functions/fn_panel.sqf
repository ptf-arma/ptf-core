/*
	Client: the panel at the top of the spectator screen while out of lives: how
	close this player's body is to being brought back (PTF_Lives_myBody, from
	fn_track), and a button that takes the camera to it. Their body is also marked
	in the world.

	Params: [what]
	  "show"  draw or update it (fn_spectate, twice a second). The screen may have
	          been closed and opened again, which takes the panel with it.
	  "look"  move the camera to the body
	  "hide"  stop marking the body; the panel goes with the screen
*/
params ["_what"];

if (_what isEqualTo "hide") exitWith {
	if (!isNil "PTF_Lives_marker") then {removeMissionEventHandler ["Draw3D", PTF_Lives_marker]; PTF_Lives_marker = nil};
};

(missionNamespace getVariable ["PTF_Lives_myBody", []]) params [["_stage", -1], ["_object", objNull], ["_mover", ""]];

if (_what isEqualTo "look") exitWith {
	if (isNull _object || {isNil "ace_spectator_fnc_setCameraAttributes"}) exitWith {};
	// on the move: follow whoever has it
	private _person = if (_object isKindOf "CAManBase") then {_object} else {(crew _object) param [0, objNull]};
	if (_mover isNotEqualTo "" && {alive _person}) exitWith {[2, _person] call ace_spectator_fnc_setCameraAttributes};
	private _back = 6 max ((0 boundingBoxReal _object) select 2); // clear of a helicopter
	private _from = (getPosASL _object) vectorAdd [0, -_back, _back / 3];
	[0, objNull, nil, ASLToATL _from, 0] call ace_spectator_fnc_setCameraAttributes;
};

private _display = findDisplay 60000;
private _ace = !isNull _display;
if (!_ace) then {_display = findDisplay 60492}; // the vanilla spectator
if (isNull _display) exitWith {};

if (isNil "PTF_Lives_marker") then {
	PTF_Lives_marker = addMissionEventHandler ["Draw3D", {
		private _object = (missionNamespace getVariable ["PTF_Lives_myBody", []]) param [1, objNull];
		if (isNull _object || {!(missionNamespace getVariable ["ace_spectator_uiVisible", true])}) exitWith {};
		drawIcon3D ["\A3\ui_f\data\map\markers\military\dot_CA.paa", [0.95, 0.75, 0.3, 1], (ASLToAGL getPosASLVisual _object) vectorAdd [0, 0, 0.8], 0.8, 0.8, 0, "Your body", 2, 0.032, "RobotoCondensed", "center", true];
	}];
};

// ACE's own screen units: 40 x 25 in the middle of the screen
private _w = ((safeZoneW / safeZoneH) min 1.2) / 40;
private _h = (((safeZoneW / safeZoneH) min 1.2) / 1.2) / 25;
private _controls = _display getVariable ["PTF_Lives_panel", []];
if (_controls isEqualTo []) then {
	// below ACE's compass
	private _x = safeZoneX + safeZoneW / 2 - 6 * _w;
	private _text = _display ctrlCreate ["RscStructuredText", -1];
	_text ctrlSetPosition [_x, safeZoneY + 2.3 * _h, 16 * _w, 3.8 * _h];
	_text ctrlSetBackgroundColor [0, 0, 0, 0.75];
	_text ctrlCommit 0;
	private _button = _display ctrlCreate ["RscButton", -1];
	_button ctrlSetPosition [_x, safeZoneY + 6.2 * _h, 16 * _w, 1.3 * _h];
	_button ctrlSetFontHeight (0.9 * _h);
	_button ctrlSetBackgroundColor [0, 0, 0, 0.75];
	_button ctrlCommit 0;
	_button ctrlAddEventHandler ["ButtonClick", {
		params ["_button"];
		["look"] call PTF_Lives_fnc_panel;
		// let go of the keyboard, or the camera's keys press it again
		_button ctrlEnable false;
		_button ctrlEnable true;
	}];
	_controls = [_text, _button];
	_display setVariable ["PTF_Lives_panel", _controls];
};
_controls params ["_text", "_button"];

// out of the way with the rest of ACE's screen (Backspace), and of its map
private _seen = !_ace || {(missionNamespace getVariable ["ace_spectator_uiVisible", true]) && {!(missionNamespace getVariable ["ace_spectator_uiMapVisible", false])}};
_text ctrlShow _seen;
_button ctrlShow (_seen && _ace && {!isNull _object});
_button ctrlSetText (["Go to your body", "Follow your body"] select (_mover isNotEqualTo ""));

private _near = {
	private _others = allPlayers select {alive _x && {_x isNotEqualTo player} && {side group _x isEqualTo playerSide} && {!(_x isKindOf "HeadlessClient_F")}};
	if (_others isEqualTo []) exitWith {"Nobody is up to get it."};
	private _list = _others apply {[_x distance _object, name _x]};
	_list sort true;
	format ["Nearest: %1, %2 m.", (_list select 0) select 1, round ((_list select 0) select 0)]
};
private _place = {mapGridPosition _object};
private _line = switch (_stage) do {
	case 0: {
		if (getPlayerUID player in (missionNamespace getVariable ["PTF_Lives_admins", []])) then {
			"Your body can't be brought back. You're an admin: type #lives add me in chat."
		} else {
			"Your body can't be brought back. An admin has to give you a life."
		}
	};
	case 1: {
		if (_mover isNotEqualTo "") then {format ["Being moved by %1, grid %2. It still needs a body bag.", _mover, call _place]} else {format ["In the field at grid %1. %2", call _place, call _near]}
	};
	case 2: {format ["Bagged at grid %1. %2", call _place, call _near]};
	case 3: {format ["On its way with %1, grid %2.", _mover, call _place]};
	case 4: {"At the collection point. Someone has to turn it in."};
	default {"Finding your body..."};
};
// the way back, with where it is now picked out
private _steps = ["In the field", "Bagged", "On its way", "Turn in"];
{
	private _color = switch (true) do {
		case (_forEachIndex + 1 isEqualTo _stage): {"#f2c14e"};
		case (_forEachIndex + 1 < _stage): {"#9fd18b"};
		default {"#8a8a8a"};
	};
	_steps set [_forEachIndex, format ["<t color='%1'>%2</t>", _color, _x]];
} forEach +_steps;
// the names in it are players' own, so they go in as plain text
private _plain = {((_this splitString "&") joinString "&amp;") splitString "<" joinString "&lt;"};
_text ctrlSetStructuredText parseText format ["<t align='center' size='%4'>%1<br/>%2<br/>%3</t>",
	["Out of lives.", "Out of lives. You're back if your body is turned in."] select (_stage isNotEqualTo 0), _steps joinString "  >  ", _line call _plain, 0.9];
