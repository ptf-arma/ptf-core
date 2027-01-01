/*
	Server, every five seconds: keep the lives in the server's profile, so a crash
	or a restart of the same mission doesn't hand everyone a full set (fn_restore).
	Only written when something changed, and only once Lives has been used.
*/
if (!isMultiplayer) exitWith {};
private _book = (keys PTF_Lives_book) apply {[_x] + (PTF_Lives_book get _x)};
if (!PTF_Lives_on && {_book findIf {(_x select 3) > 0} < 0}) exitWith {};
_book sort true;
private _state = [PTF_Lives_on, PTF_Lives_start, _book, PTF_Lives_log];
if (_state isEqualTo PTF_Lives_saved) exitWith {};
PTF_Lives_saved = +_state;
profileNamespace setVariable ["PTF_Lives_saved", [missionName, worldName, systemTimeUTC] + PTF_Lives_saved];
saveProfileNamespace;
