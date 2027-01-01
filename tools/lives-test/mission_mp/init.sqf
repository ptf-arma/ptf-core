/*
	PTF_Lives in multiplayer (tools/lives-test/run.py): a dedicated server and a real
	player. "LIVESTEST CHECK <name> true/false" lines are the results. Run 1 ends
	unconscious, where the runner kills the game; run 2 is the same player back.
*/
if (isServer) then {
	createMarker ["respawn_west", [4000, 4010, 0]];
	// a stand-in for billet-link: says yes a second later, like the real one
	LIVESTEST_asked = 0;
	LIVESTEST_answer = true;
	blk_fnc_role = {
		LIVESTEST_asked = LIVESTEST_asked + 1;
		_this spawn {
			params ["_uid", "_kind"];
			sleep 1;
			[missionNamespace, "blk_role", [_uid, _kind, LIVESTEST_answer, ""]] call BIS_fnc_callScriptedEventHandler;
		};
		true
	};
	LIVESTEST_logged = {
		LIVESTEST_log = PTF_Lives_log;
		publicVariable "LIVESTEST_log";
	};
	LIVESTEST_state = {
		diag_log text format ["LIVESTEST server: on %1 table %2 admins %3 all out %4 billet asked %5", PTF_Lives_on, PTF_Lives_table, PTF_Lives_admins, PTF_Lives_allOut, LIVESTEST_asked];
	};
};
if (!hasInterface) exitWith {};

[] spawn {
	private _check = {params ["_name", "_ok"]; diag_log text format ["LIVESTEST CHECK %1 %2", _name, _ok]};
	private _lives = {(call PTF_Lives_fnc_mine) param [2, -1]};
	private _look = {
		diag_log text format ["LIVESTEST %1: lives %2 alive %3 respawn in %4 | spectating %5 ACE screen %6 icons %7 respawn menu %8", _this, call _lives, alive player, round playerRespawnTime, PTF_Lives_spectating,
			!isNull (findDisplay 60000), !isNil "ace_spectator_uiDraw3D", missionNamespace getVariable ["BIS_RscRespawnControlsMap_shown", false]];
	};
	// waits to be alive again. [true] stands in for clicking the menu's Respawn button
	private _back = {
		params ["_click"];
		private _t = time + 25;
		waitUntil {
			sleep 0.2;
			if (_click && {missionNamespace getVariable ["BIS_RscRespawnControlsMap_shown", false]}) then {uiNamespace setVariable ["BIS_RscRespawnControls_autorespawn", true]};
			alive player || {time > _t}
		};
		if (_click) then {uiNamespace setVariable ["BIS_RscRespawnControls_autorespawn", false]};
		sleep 1.5;
		alive player
	};
	private _chat = {["cba_events_chatMessageSent", [_this]] call CBA_fnc_localEvent};

	waitUntil {sleep 0.5; !isNull player && {time > 3} && {!isNil "PTF_Lives_table"} && {(call PTF_Lives_fnc_mine) isNotEqualTo []}};

	if (profileNamespace getVariable ["livestest_rejoin", false]) exitWith {
		sleep 6;
		"back after the crash" call _look;
		["the restarted server kept the lives", PTF_Lives_on && {PTF_Lives_start isEqualTo 4} && {(call _lives) isEqualTo 0} && {((call PTF_Lives_fnc_mine) param [5, 0]) isEqualTo 1}] call _check;
		["rejoined with no lives: spectating", !alive player && PTF_Lives_spectating] call _check;
		[] remoteExec ["LIVESTEST_logged", 2];
		sleep 1;
		["the restarted server kept the death log", count LIVESTEST_log >= 5 && {LIVESTEST_log findIf {(_x select 6) isEqualTo 1} >= 0} && {LIVESTEST_log findIf {(_x select 5) isEqualTo "left while unconscious"} >= 0}] call _check;
		["a body lost in the restart says so", (PTF_Lives_myBody param [0, -1]) isEqualTo 0] call _check;
		diag_log text "LIVESTEST SNAP gone";
		sleep 1.5;
		"#lives reset" call _chat;
		["#lives reset brings them back", ([false] call _back) && {(call _lives) isEqualTo 4}] call _check;
		diag_log text "LIVESTEST DONE";
	};

	player setDamage 1;
	[true] call _back;
	["a death while Lives is off is free", (call _lives) isEqualTo 2] call _check;

	{PTF_Lives_on = true; call PTF_Lives_fnc_publish} remoteExec ["call", 2];
	sleep 1;
	player setDamage 1;
	private _alive = [true] call _back;
	["a death uses one life", _alive && {(call _lives) isEqualTo 1}] call _check;

	player setDamage 1;
	sleep 1.5;
	"out, 1.5 s" call _look;
	sleep 6;
	"out, 7.5 s" call _look;
	diag_log text "LIVESTEST SNAP spectating";
	sleep 1.5;
	["the last death leaves none", (call _lives) isEqualTo 0] call _check;
	["held as a spectator, no respawn menu", !alive player && PTF_Lives_spectating && {!isNull (findDisplay 60000)} && {!(missionNamespace getVariable ["BIS_RscRespawnControlsMap_shown", false])}] call _check;
	[] remoteExec ["LIVESTEST_state", 2];
	["not yet known to be an admin", !((getPlayerUID player) in PTF_Lives_admins)] call _check;

	"#lives add me" call _chat;
	"#lives start 5" call _chat; // before Billet has answered: must wait, not be refused
	private _t = time + 6;
	waitUntil {sleep 0.1; (call _lives) > 0 || {time > _t}};
	["a dead admin gives themselves a life in chat", (call _lives) isEqualTo 1] call _check;
	sleep 2;
	"given a life, 2 s" call _look;
	_alive = [false] call _back;
	"respawned" call _look;
	["they respawn on their own", _alive && {(call _lives) isEqualTo 1}] call _check;
	["auto-respawn is off again", !(uiNamespace getVariable ["BIS_RscRespawnControls_autorespawn", false])] call _check;
	["the spectator is fully gone", isNull (findDisplay 60000) && {isNil "ace_spectator_uiDraw3D"} && {!PTF_Lives_spectating}] call _check;

	"#lives set me 3" call _chat; sleep 1;
	["a second command waits for Billet too", PTF_Lives_start isEqualTo 5] call _check;
	["#lives set", (call _lives) isEqualTo 3] call _check;
	"#lives take all 2" call _chat; sleep 1;
	["#lives take all", (call _lives) isEqualTo 1] call _check;
	"#lives add nobody" call _chat; "#lives list" call _chat; "#lives" call _chat;
	"#lives start 4" call _chat; sleep 1;
	["#lives start", PTF_Lives_start isEqualTo 4] call _check;
	// the death log: two deaths used a life so far
	private _deathState = {(PTF_Lives_deaths param [_this, []]) param [6, -1]};
	diag_log text format ["LIVESTEST deaths %1", PTF_Lives_deaths];
	["an admin gets the death log", count PTF_Lives_deaths isEqualTo 2 && {(0 call _deathState) isEqualTo 0} && {((PTF_Lives_deaths select 0) select 5) find "no attacker" >= 0}] call _check;
	private _tab = (["tab"] call PTF_Lives_fnc_tablet) get "blocks";
	private _rows = (_tab select (count _tab - 1)) get "rows";
	diag_log text format ["LIVESTEST tab %1", _rows];
	["the tablet lists the deaths", count _rows isEqualTo 2 && {count ((_rows select 0) get "actions") isEqualTo 1}] call _check;
	private _key = (_rows select 0) get "key";
	["action", "refund", _key, ""] call PTF_Lives_fnc_tablet;
	["action", "refund", _key, ""] call PTF_Lives_fnc_tablet; // twice: only once counts
	sleep 1;
	["a refund gives one life back, once", (call _lives) isEqualTo 2 && {(0 call _deathState) isEqualTo 1}] call _check;
	"#lives refund me" call _chat; sleep 1;
	["#lives refund takes the next one", (call _lives) isEqualTo 3 && {(1 call _deathState) isEqualTo 1}] call _check;
	"#lives refund me" call _chat; sleep 1;
	["nothing left to refund", (call _lives) isEqualTo 3] call _check;
	"#lives deaths" call _chat;
	["Zeus modules registered", ({(_x select 0) isEqualTo "PTF Lives"} count (missionNamespace getVariable ["zen_custom_modules_list", []])) isEqualTo 2] call _check;

	// the body run: bagged, flown by helicopter in ACE cargo, turned in
	private _bagOf = {
		params ["_corpse"];
		[[player, _corpse], "ACE_bodyBagObject"] call ace_medical_treatment_fnc_placeInBodyBagOrGrave;
		sleep 1.5;
		private _bags = (allMissionObjects "ACE_bodyBagObject") select {!isNil {_x getVariable "PTF_Lives_body"}};
		_bags param [0, objNull]
	};
	"#lives set me 3" call _chat; sleep 1;
	private _corpse = player;
	player setDamage 1;
	[true] call _back;
	private _bag = [_corpse] call _bagOf;
	["a player's body bag knows whose it is", ((_bag getVariable ["PTF_Lives_body", []]) select [0, 3]) isEqualTo [getPlayerUID player, name player, true]] call _check;
	private _heli = createVehicle ["B_Heli_Transport_01_F", player getPos [25, 90], [], 0, "NONE"];
	sleep 1;
	private _loaded = [_bag, _heli, true] call ace_cargo_fnc_loadItem;
	sleep 0.5;
	_heli setPos (player getPos [600, 0]);
	player setPos (_heli getPos [8, 90]);
	sleep 1;
	private _unloaded = [_bag, _heli, player] call ace_cargo_fnc_unloadItem;
	sleep 1;
	["it survives the helicopter ride", _loaded && _unloaded && {!isNull _bag} && {!isNil {_bag getVariable "PTF_Lives_body"}}] call _check;
	player setPosATL (_bag getPos [1.5, 0]);
	sleep 0.5;
	[_bag] remoteExecCall ["PTF_Lives_fnc_turnIn", 2];
	sleep 1;
	["no turning it in away from a collection point", !isNull _bag && {(call _lives) isEqualTo 2} && {!([_bag] call PTF_Lives_fnc_atCcp)}] call _check;
	private _ccp = createVehicle ["PTF_Lives_CCP", _bag getPos [6, 0], [], 0, "CAN_COLLIDE"];
	sleep 0.5;
	["the collection point works", [_bag] call PTF_Lives_fnc_atCcp] call _check;
	[_bag] remoteExecCall ["PTF_Lives_fnc_turnIn", 2];
	[_bag] remoteExecCall ["PTF_Lives_fnc_turnIn", 2]; // twice: only once counts
	sleep 1.5;
	["turned in, the life comes back, once", isNull _bag && {(call _lives) isEqualTo 3}] call _check;
	["the returned body is counted", ((call PTF_Lives_fnc_mine) param [5, 0]) isEqualTo 1 && {((call PTF_Lives_fnc_mine) param [6, 0]) >= 1}] call _check;
	["the log says the body came back", (0 call _deathState) isEqualTo 2] call _check;
	"#lives bodies" call _chat;

	// refunded, then the body comes in as well: no second life
	_corpse = player;
	player setDamage 1;
	[true] call _back;
	_bag = [_corpse] call _bagOf;
	"#lives refund me" call _chat; sleep 1;
	private _refunded = call _lives;
	[_bag, "76561198000000011"] remoteExecCall ["PTF_Lives_fnc_returnBody", 2];
	sleep 1;
	["a refunded death's body earns nothing more", _refunded isEqualTo 3 && {(call _lives) isEqualTo 3} && {isNull _bag}] call _check;
	deleteVehicle _ccp;

	// out of lives, and a teammate brings the body in
	"#lives set me 1" call _chat; sleep 1;
	_corpse = player;
	private _shooter = (createGroup east) createUnit ["O_Soldier_F", player getPos [150, 0], [], 0, "CAN_COLLIDE"];
	_shooter disableAI "ALL";
	sleep 0.5;
	for "_i" from 1 to 5 do {if (alive player) then {[player, 10, "head", "bullet", _shooter] call ace_medical_fnc_addDamageToUnit; sleep 0.3}};
	if (alive player) then {diag_log text "LIVESTEST the bullets did not kill"; player setDamage 1};
	sleep 4;
	["out again", (call _lives) isEqualTo 0 && PTF_Lives_spectating] call _check;
	diag_log text format ["LIVESTEST killed by: %1", PTF_Lives_deaths select 0];
	["the log names who killed them", ((PTF_Lives_deaths select 0) select 5) find getText (configOf _shooter >> "displayName") >= 0] call _check;
	deleteVehicle _shooter;
	private _stage = {PTF_Lives_myBody param [0, -1]};
	private _panel = {ctrlText (((findDisplay 60000) getVariable ["PTF_Lives_panel", []]) param [1, controlNull])};
	["their body: in the field", (call _stage) isEqualTo 1 && {(PTF_Lives_myBody select 1) isEqualTo _corpse} && {(call _panel) isEqualTo "Go to your body"}] call _check;
	["look"] call PTF_Lives_fnc_panel;
	sleep 1;
	["the camera goes to the body", (ace_spectator_camera distance _corpse) < 12] call _check;
	diag_log text "LIVESTEST SNAP field";
	sleep 1.5;
	_bag = [_corpse] call _bagOf;
	sleep 2;
	["their body: bagged", (call _stage) isEqualTo 2 && {(PTF_Lives_myBody select 1) isEqualTo _bag}] call _check;
	diag_log text "LIVESTEST SNAP bagged";
	sleep 1.5;
	[_bag, _heli, true] call ace_cargo_fnc_loadItem;
	sleep 2.5;
	["their body: on its way", (call _stage) isEqualTo 3 && {(PTF_Lives_myBody select 1) isEqualTo _heli} && {(call _panel) isEqualTo "Follow your body"}] call _check;
	["look"] call PTF_Lives_fnc_panel;
	sleep 1;
	diag_log text "LIVESTEST SNAP flying";
	sleep 1.5;
	detach _bag; // unloading needs a living player
	_bag setPosATL (_heli getPos [12, 90]);
	[_bag, false] remoteExec ["hideObjectGlobal", 2];
	_ccp = createVehicle ["PTF_Lives_CCP", _bag getPos [6, 0], [], 0, "CAN_COLLIDE"];
	sleep 2.5;
	["their body: at the collection point", (call _stage) isEqualTo 4] call _check;
	"bagged while spectating" call _look;
	["still spectating once bagged", !isNull _bag && {PTF_Lives_spectating} && {!isNull (findDisplay 60000)}] call _check;
	[_bag, "76561198000000011"] remoteExecCall ["PTF_Lives_fnc_returnBody", 2];
	_alive = [false] call _back;
	["back in when their body is returned", _alive && {(call _lives) isEqualTo 1}] call _check;
	["nothing left of the panel", isNil "PTF_Lives_marker" && {PTF_Lives_myBody isEqualTo []}] call _check;

	// "Manage lives" taken away on Billet during the mission
	{
		LIVESTEST_answer = false;
		{_y set [1, diag_tickTime - 400]} forEach PTF_Lives_billet;
		call PTF_Lives_fnc_recheck;
	} remoteExec ["call", 2];
	sleep 2.5;
	["losing the Billet permission takes effect", !((getPlayerUID player) in PTF_Lives_admins)] call _check;

	[player, true] call ace_medical_fnc_setUnconscious;
	sleep 1.5;
	profileNamespace setVariable ["livestest_rejoin", true];
	saveProfileNamespace;
	sleep 0.5;
	diag_log text format ["LIVESTEST DROP unconscious %1", player getVariable ["ACE_isUnconscious", false]];
};
