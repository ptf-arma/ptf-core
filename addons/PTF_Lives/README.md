# PTF_Lives

Every player gets a set number of lives for the mission. Run out, and you spectate until an
admin gives you one back.

## The rules

- Each player starts with the **starting lives** value the first time they join the mission.
  Leaving and rejoining keeps the count (it is kept by SteamID).
- A life is used when the player:
  - dies, including the pause menu's **Respawn** (which kills the unit), or
  - leaves the game while unconscious, by any means (quitting, a crash, a dropped connection).
- Leaving while conscious costs nothing.
- Using the last life puts the player in ACE's spectator instead of respawning. Through TFAR
  they hear the people around the spectator camera, and living players can't hear them
  (other spectators can). As soon as they have a life again, they respawn on their own, through
  the mission's normal respawn (its positions, menu and loadouts).
- While they spectate, a panel at the top of the screen follows their body: **In the field,
  Bagged, On its way, Turn in**, with its grid, who or what is carrying it, and the nearest
  living player. A button takes the camera to it, and it is marked "Your body" in the world.
  If nothing is left to bring back (the body was deleted, buried, or lost in a restart), it says
  an admin has to give them a life.
- A player who comes back after running out is put straight back into the spectator.
- While Lives is **off**, dying is free, and anyone spectating for lack of lives respawns.
- While Lives is **on**, the vanilla side ticket pool (the Respawn Tickets module) is kept
  full, so it can never block a respawn. Lives replaces it.

## After a crash or restart

If the same mission starts again on the same server within 6 hours, it carries on with everyone's
lives, returned bodies, the death log, the starting value and whether Lives was on. Players are told, and an
admin can start fresh with `#lives reset`. Lives are saved in the server's profile every 5 s.

## Bringing a body back

A player who died can get that life back if their body is brought in:

1. Put the body in an ACE body bag, as usual. The bag remembers whose it is (**Check tag** on
   it says).
2. Carry it, drag it, or load it in a helicopter with ACE cargo, fly it back and unload it.
3. At a **casualty collection point**, ACE interact with the bag: **Turn in <name>** (5 s).

The player gets one life back, and respawns on their own if they were out of lives. Each death
can earn back only the life it cost, once: a death while Lives was off earns none, though the
body still counts as returned. Bodies buried in ACE graves can't be turned in.

A collection point is:

- anywhere aboard Peral's LHA, flight deck or hangar,
- within 15 m of a **Casualty Collection Point** (a medical cabinet; in Eden and Zeus, category
  Paramarine Task Force, PTF - Utility), or
- within 15 m of anything a mission makes into one, from its init:
  `this setVariable ["PTF_Lives_ccp", true, true];`

A mission away from the LHA needs one of the last two at its base.

Whoever turns a body in gets the credit. The tablet shows each player's returned bodies for the
mission, and `#lives bodies` also gives their total over all missions, which the server keeps in
its profile.

## Where players see it

On the Billet tablet or Rugged Phone (the `@billet_link_tablet` client mod), the **Home**
screen shows a Lives panel: your own lives, and everyone's, with who is down, respawning,
spectating or gone. It is hidden while Lives is off. Players without the tablet mod get a
notice in the corner when they use a life and when an admin changes theirs.

## Admins

Admins get a **Lives** tab on the tablet's left rail:

- switch Lives on or off,
- set the starting lives for players joining for the first time from now on,
- give (+) or take (-) a life from any player, including players who have left,
- see every death that used a life, and **Refund** the unfair ones.

### The death log

The **Deaths** list on the tab has the latest 50, newest first: who, the in-game time, the
grid, and what killed them, such as `killed, by Rifleman, 212 m`, `died of wounds, by ...`, or
`killed, no attacker, in MH-60M`. No attacker means a fall, a crash, the pause menu's Respawn
or a glitch. A player's name is shown if it was friendly fire. The search box filters it too.

**Refund** gives that life back, once. Each death pays out only once in all: a refunded death's
body earns nothing when it is turned in (it still counts as returned), and a death whose body
came back can't be refunded. Only admins' games are sent the log. `#lives reset` clears it.
Deaths while Lives is off aren't listed, as they cost nothing.

### While dead or spectating

The tablet can't be opened then, so admins can also type in chat:

| command | does |
| --- | --- |
| `#lives` | your own lives, and a reminder of these commands (for everyone) |
| `#lives list` | everyone's lives (for everyone) |
| `#lives bodies` | who has returned bodies, this mission and in all (for everyone) |
| `#lives add <who> [number]` | give lives, one if no number |
| `#lives take <who> [number]` | take lives |
| `#lives set <who> <number>` | set lives |
| `#lives deaths` | the last six deaths, and what killed them |
| `#lives refund <who>` | give back the life their latest death used |
| `#lives start <number>` | starting lives for new players |
| `#lives reset` | everyone back to the starting lives, returned bodies to 0, the death log cleared |
| `#lives on`, `#lives off` | switch Lives on or off |

`<who>` is a name or part of one, `me`, or `all` (everyone connected). When everyone connected
is out of lives, everyone gets a notice that an admin can type `#lives add all`.

### In Zeus

With Zeus Enhanced: the modules **PTF Lives > Change lives** (any player from a list, or
everyone) and **Lives settings**, and right click on players > **Lives**. Being Zeus isn't
enough on its own: the server still only lets admins change anything.

An admin is:

- the server's logged-in admin (`#login`), or the host of a player-hosted game, or
- anyone holding Billet's **Manage lives** permission (billet.gg, Settings, Roles). The server
  asks Billet when that player opens their tablet, or the first time they use a command or
  Zeus, so someone who died before ever opening it isn't locked out, and again every five
  minutes, so taking the permission away works during a mission. This needs
  billet-link on the server with `blk_fnc_role` (the release after 0.14.0).

Every change is checked again on the server and written to the server RPT
(`[PTF_Lives] <admin> set <player> to 2 lives`).

## Settings

Addon Options, Server, Paramarine Task Force, Lives. These only set the start of a mission:

| setting | default |
| --- | --- |
| Lives on at mission start | off |
| Starting lives | 3 |

A mission can force them in its `cba_settings.sqf`:

```sqf
force PTF_Lives_onSetting = true;
force PTF_Lives_startSetting = 2;
```

## Missions that whitelist remote execution

Missions with `CfgRemoteExec` mode 1 must allow these, or nothing reaches the server:

```cpp
class CfgRemoteExec {
    class Functions {
        class PTF_Lives_fnc_hello { allowedTargets = 2; };
        class PTF_Lives_fnc_died { allowedTargets = 2; };
        class PTF_Lives_fnc_askAdmin { allowedTargets = 2; };
        class PTF_Lives_fnc_admin { allowedTargets = 2; };
        class PTF_Lives_fnc_turnIn { allowedTargets = 2; };
        class PTF_Lives_fnc_notify { allowedTargets = 1; };
    };
};
```

## How it works

| what | where | file |
| --- | --- | --- |
| The book of lives (SteamID: name, lives, lives used), deaths, unconscious disconnects, the side pool | server | `fn_serverInit`, `fn_charge`, `fn_died` |
| Everyone's lives, status and the admin list, sent when they change | server, public | `fn_publish` |
| Admin check: `#login`, host, or Billet's answer to `lives_role` | server | `fn_isAdmin`, `fn_askAdmin` |
| A fresh body with no lives behind it is hidden and killed, at no cost | server | `fn_hello`, `fn_retire` |
| Holding a player dead (the respawn timer set out of reach, as the vanilla Tickets template does) and the spectator | client | `fn_clientInit`, `fn_spectate` |
| Body bags: whose it is (`fn_bagged`), turning it in (`fn_turnIn`, `fn_returnBody`), the interactions and the collection points | server, client | `fn_initBags`, `fn_atCcp` |
| The death log: what killed them (`fn_cause`), the entry (`fn_charge`), sent to admins only (`fn_track`) | server | `fn_cause`, `fn_charge`, `fn_track` |
| How close a body is to being back, sent to its player only (`fn_track`), and the spectator panel | server, client | `fn_track`, `fn_panel` |
| Changing lives: who may (`fn_admin`), then the change (`fn_apply`) | server | `fn_admin`, `fn_apply` |
| The `#lives` chat command and Zeus | client | `fn_chat`, `fn_initZeus` |
| The tablet's Home panel and Lives tab | client | `fn_tablet` (through Billet's add-on slot, `class blk_tabletApps` in `config.cpp`) |

A death is counted from two sides, once: the server tags each player's living body with their
SteamID, and the player's own game reports its death. The mark that keeps it to one names the
body as well as the player, because Arma copies a unit's variables to the new body at respawn:
a mark with only the player in it came along, and no death after the first was ever counted.

The mission's respawn menu (MenuPosition) is a full-screen map that would cover the spectator,
so it is put away while a player is out of lives. When they get one back it opens again with its
own auto-respawn on: 10 seconds to pick a position, then they are back without a click.

A client holds itself the instant it dies on its last life, before the server's count arrives,
so a short respawn delay can't slip past. If a respawn ever does, the server retires the new
body.

## Testing

```bash
python tools/lives-test/ui.py --billet <Billet repo or worktree>
```

Single player, in the background: the Home panel, the admin's Lives tab clicked through the
page (give and take, starting lives, search, off and on) and the Rugged Phone. Pictures of the
game window land in `.hemttout/mp-test/lives-ui`.

```bash
python tools/lives-test/run.py
```

Multiplayer, in the background, about 4 minutes: a dedicated server and your own game. Deaths
with Lives off and on, running out, a dead admin giving themselves a life in chat, respawning,
the other commands, a body bagged, flown and turned in, the death log and refunds, the spectator's
body panel, a crash while unconscious and the rejoin. Results land in
`.hemttout/mp-test/lives`.
