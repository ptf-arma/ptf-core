/*
	PTF_Lives on the tablet and phone, in single player (tools/lives-test/ui.py).
	Every line the runner reads starts "LIVESTEST". Multiplayer is mission_mp.
*/
if (isServer) then {
	createMarker ["respawn_west", [4000, 4010, 0]];
	// the vanilla side pool: Lives keeps it full
	[west, 3] call BIS_fnc_respawnTickets;
	[] spawn {
		waitUntil {sleep 1; !isNil "PTF_Lives_table"};
		diag_log format ["LIVESTEST SERVER READY on %1 start %2", PTF_Lives_on, PTF_Lives_start];
		private _last = [];
		while {true} do {
			sleep 1;
			private _now = [PTF_Lives_on, PTF_Lives_start, PTF_Lives_table, PTF_Lives_admins, [west, 0] call BIS_fnc_respawnTickets];
			if (_now isNotEqualTo _last) then {
				diag_log format ["LIVESTEST SERVER state on %1 start %2 pool %5 table %3 admins %4", _now select 0, _now select 1, _now select 2, _now select 3, _now select 4];
				_last = _now;
			};
		};
	};
};

if (!hasInterface) exitWith {};

[] spawn {
	private _say = {diag_log text format ["LIVESTEST %1", _this]};
	private _mine = {
		private _m = call PTF_Lives_fnc_mine;
		format ["lives %1 status %2 charges %3", _m param [2, "?"], _m param [3, "?"], _m param [4, "?"]]
	};
	// what the page shows, through its own log channel
	private _probe = {
		params ["_tag"];
		[format ["send('log:LIVESPROBE %1 view=' + state.view + ' rail=' + [...document.querySelectorAll('#apprail .label')].map(function (e) { return e.textContent; }).join(',') + ' text=' + document.getElementById('view').innerText.split(String.fromCharCode(10)).join(' | '))", _tag]] call blk_fnc_tabletExec;
	};
	private _js = {[_this] call blk_fnc_tabletExec};
	private _waitAlive = {
		private _t = time + _this;
		waitUntil {sleep 0.5; alive player || {time > _t}};
		alive player
	};
	waitUntil {sleep 0.5; !isNull player && {time > 3}};
	waitUntil {sleep 0.5; (call PTF_Lives_fnc_mine) isNotEqualTo []};
	private _uid = getPlayerUID player;

	// Single player (tools/lives-test/ui.py): the tablet and phone only. This
	// machine is the host, so it is an admin, and no Billet answers, so Home is
	// the "no answer" page with the Lives panel beside it. Some made-up players
	// fill the list.
	if (!isMultiplayer) exitWith {
		{
			PTF_Lives_book set [_x select 0, [_x select 1, _x select 2, 0]];
		} forEach [["76561198000000011", "Cpl. A. Reyes", 3], ["76561198000000012", "LCpl. J. Okafor", 1], ["76561198000000013", "Pvt. M. Lindqvist", 0], ["76561198000000014", "Sgt. D. Kowalski", 2]];
		PTF_Lives_log = [
			[1, "76561198000000013", "Pvt. M. Lindqvist", "14:02", "043128", "killed, by Rifleman, 212 m", 0, ""],
			[2, "76561198000000012", "LCpl. J. Okafor", "14:09", "044131", "died of wounds, by Autorifleman, 96 m", 2, "Sgt. D. Kowalski"],
			[3, "76561198000000012", "LCpl. J. Okafor", "14:31", "051120", "killed, no attacker, in MH-60M Black Hawk", 0, ""]
		];
		PTF_Lives_logVersion = 1;
		call PTF_Lives_fnc_publish;
		sleep 1;
		(format ["UI start: %1, admins %2", call _mine, PTF_Lives_admins]) call _say;
		player addItem "blk_tabletItem";
		player addItem "blk_phoneItem";
		sleep 1;
		call blk_fnc_tabletToggle;
		sleep 3;
		"window.addEventListener('error', function (e) { send('log:LIVESPROBE page error ' + e.message + ' @' + e.lineno); })" call _js;
		sleep 13; // the server never answers here: wait out the page's own timeout
		["home"] call _probe;
		sleep 1;
		(format ["snap %1", "lives_home"]) call _say;
		sleep 1.5;
		"billet.go('app:ptf_lives')" call _js;
		sleep 2;
		["tab"] call _probe;
		sleep 1;
		(format ["snap %1", "lives_tab"]) call _say;
		sleep 1.5;
		(format ["document.querySelector('[data-appact=""add""][data-key=""%1""]').click()", _uid]) call _js;
		sleep 2;
		(format ["UI after +: %1", call _mine]) call _say;
		(format ["document.querySelector('[data-appact=""sub""][data-key=""%1""]').click()", _uid]) call _js;
		sleep 2;
		(format ["UI after -: %1", call _mine]) call _say;
		"document.querySelector('[data-appact=""add""][data-key=""76561198000000013""]').click()" call _js;
		sleep 2;
		(format ["UI Lindqvist after +: %1", (PTF_Lives_table select {(_x select 0) isEqualTo "76561198000000013"}) apply {_x select 2}]) call _say;
		"document.querySelectorAll('[data-appstep=""start""]')[1].click()" call _js;
		sleep 2;
		(format ["UI after starting +: start %1", PTF_Lives_start]) call _say;
		"document.querySelectorAll('[data-appstep=""start""]')[0].click()" call _js;
		sleep 2;
		(format ["UI after starting -: start %1", PTF_Lives_start]) call _say;
		"document.querySelector('[data-appact=""refund""][data-key=""d3""]').click()" call _js;
		sleep 2;
		(format ["UI refund: log %1, Okafor %2", (PTF_Lives_log select 2) select 6, (PTF_Lives_table select {(_x select 0) isEqualTo "76561198000000012"}) apply {_x select 2}]) call _say;
		"[...document.querySelectorAll('[data-applist]')].pop().closest('.panel').scrollIntoView()" call _js;
		sleep 1;
		(format ["snap %1", "lives_deaths"]) call _say;
		sleep 1.5;
		// the search box filters, and keeps its text through a refresh
		"var q = document.querySelector('[data-appq]'); q.value = 'oka'; q.dispatchEvent(new Event('input', {bubbles: true}))" call _js;
		sleep 2;
		["search"] call _probe;
		sleep 1;
		(format ["snap %1", "lives_search"]) call _say;
		sleep 1.5;
		"var q = document.querySelector('[data-appq]'); q.value = ''; q.dispatchEvent(new Event('input', {bubbles: true}))" call _js;
		"document.querySelector('[data-apptoggle=""on""][data-v=""0""]').click()" call _js;
		sleep 2;
		(format ["UI after Off: on %1", PTF_Lives_on]) call _say;
		["tab_off"] call _probe;
		sleep 1;
		(format ["snap %1", "lives_tab_off"]) call _say;
		sleep 1.5;
		"billet.go('home')" call _js;
		sleep 2;
		["home_off"] call _probe;
		"document.querySelector('[data-view=""app:ptf_lives""]').click()" call _js;
		sleep 1;
		"document.querySelector('[data-apptoggle=""on""][data-v=""1""]').click()" call _js;
		sleep 2;
		(format ["UI after On: on %1", PTF_Lives_on]) call _say;
		call blk_fnc_tabletToggle;
		sleep 2;
		// the Rugged Phone: the same app
		["phone"] call blk_fnc_tabletToggle;
		sleep 16;
		["phone"] call _probe;
		sleep 1;
		(format ["snap %1", "lives_phone"]) call _say;
		sleep 1.5;
		"billet.go('app:ptf_lives')" call _js;
		sleep 2;
		(format ["snap %1", "lives_phone_tab"]) call _say;
		sleep 1.5;
		["phone"] call blk_fnc_tabletToggle;
		sleep 2;
		"UI DONE" call _say;
	};
};
