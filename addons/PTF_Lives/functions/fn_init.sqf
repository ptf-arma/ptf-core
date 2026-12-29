/*
	CBA postInit (Extended_PostInit_EventHandlers), everywhere. The server keeps the lives; players watch their own.
*/
if (isServer) then {call PTF_Lives_fnc_serverInit};
if (hasInterface) then {
	call PTF_Lives_fnc_clientInit;
	// for everyone: Billet's admins aren't Arma's, so the server decides (fn_admin)
	["lives", {_this call PTF_Lives_fnc_chat}, "all"] call CBA_fnc_registerChatCommand;
	call PTF_Lives_fnc_initZeus;
	if (!isNil "ace_interact_menu_fnc_createAction") then {call PTF_Lives_fnc_initBags};
};
