#!/usr/bin/env python3
"""Test PTF_Lives in multiplayer: a dedicated server and a real player, in the background.

Your own Arma joins a local server and plays mission_mp by itself: deaths with Lives off and
on, running out and spectating, a dead admin giving themselves a life in chat, respawning, the
other #lives commands, a body bagged, flown and turned in, the
death log and refunds, the spectator's body panel, then going unconscious. The game is killed there (leaving while
unconscious, by crash) and started again with the server, which must have kept everyone's lives. About 3 minutes.

billet-link is a stand-in inside the mission. Needs CBA, ACE, TFAR and Zeus Enhanced from Steam.
Results, both logs and a picture of the spectator land in .hemttout/mp-test/lives.

The game is started without -client: that switch is for headless clients, and with it Steam
refuses the player ("Invalid ticket").

Usage:  python tools/lives-test/run.py [--no-build] [--pbo PTF_Lives.pbo] [--no-rejoin]
"""
import argparse
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
sys.path.insert(0, str(REPO / "tools" / "mp-test"))
import common  # noqa: E402

WORKSHOP = common.STEAM / "workshop" / "content" / "107410"
MODS = ["450814997", "463939057", "894678801", "1779063631"]  # CBA_A3, ACE3, TFAR, ZEN

ap = argparse.ArgumentParser()
ap.add_argument("--no-build", action="store_true")
ap.add_argument("--pbo", help="test this PTF_Lives.pbo instead of building one")
ap.add_argument("--no-rejoin", action="store_true", help="stop after the crash")
args = ap.parse_args()

if "arma3" in subprocess.run(["tasklist"], capture_output=True, text=True).stdout.lower():
    sys.exit("Arma 3 is running (maybe another test). Wait for it to close.")
if not args.no_build and not args.pbo:
    subprocess.run(["hemtt", "build"], cwd=REPO, check=True, capture_output=True)
    subprocess.run(["git", "checkout", "--", "addons/PTF_Main/script_version.hpp"], cwd=REPO, check=False)
pbo = Path(args.pbo) if args.pbo else REPO / ".hemttout" / "build" / "addons" / "PTF_Lives.pbo"

out = common.output_dir("lives")
mod = out / "@ptf_lives_test"
(mod / "addons").mkdir(parents=True)
shutil.copy2(pbo, mod / "addons" / "PTF_Lives.pbo")
shutil.copy2(REPO / ".hemttout" / "build" / "addons" / "PTF_Main.pbo", mod / "addons")
mission = common.server_dir() / "mpmissions" / "ptf_lives_test.VR"
shutil.rmtree(mission, ignore_errors=True)
shutil.copytree(HERE / "mission_mp", mission)
config = out / "server.cfg"
config.write_text('hostname = "ptf lives test"; password = ""; maxPlayers = 2; persistent = 1; verifySignatures = 0;\n'
                  'BattlEye = 0; disconnectTimeout = 5;\n'
                  'class Missions { class M1 { template = "ptf_lives_test.VR"; difficulty = "Regular"; }; };\n')
server_logs, game_logs = out / "server", out / "game"
server_logs.mkdir()
game_logs.mkdir()
mods = "-mod=" + ";".join([str(WORKSHOP / m) for m in MODS] + [str(mod)])


def text(logs):
    rpt = common.newest_rpt(logs)
    return rpt.read_text(encoding="utf-8", errors="replace") if rpt else ""


def start_game():
    return common.launch_in_background(
        [str(common.game_dir() / "arma3_x64.exe"), "-connect=127.0.0.1", "-port=2302", f"-profiles={game_logs}",
         "-name=ptflivestest", mods, "-skipIntro", "-noSplash", "-world=empty", "-window", "-noPause", "-noPauseAudio",
         "-noSound"], cwd=common.game_dir())


def stop(process):
    if process.poll() is None:
        subprocess.run(["taskkill", "/PID", str(process.pid), "/F"], capture_output=True)


def picture(target):
    sys.path.insert(0, str(REPO / "tools" / "gator" / "test"))
    try:
        from capture import capture_arma
        capture_arma(target)
    except Exception as error:  # a picture is a bonus, never a failure
        print("no picture:", error)


def play(process, end, seconds):
    """Until the mission logs `end`. False if the game is refused, stops or runs out of time."""
    deadline, taken = time.time() + seconds, set()
    while time.time() < deadline:
        time.sleep(0.5)
        log = text(game_logs)
        for name in re.findall(r"LIVESTEST SNAP (\w+)", log):
            if name not in taken:
                taken.add(name)
                picture(out / f"{name}.png")
        if end in log:
            return True
        if process.poll() is not None or "Couldn't connect" in log or "Client kicked" in log:
            return False
    return False


def start_server():
    return common.launch_in_background(
        [str(common.server_dir() / "arma3server_x64.exe"), "-port=2302", f"-config={config}", f"-profiles={server_logs}",
         "-name=ptflives", "-autoInit", mods, "-noSound"], cwd=common.server_dir())


started = time.time()
server = start_server()
game = start_game()
ok = False
try:
    if play(game, "LIVESTEST DROP", 210):
        stop(game)
        shutil.copy2(common.newest_rpt(game_logs), out / "game1.rpt")
        deadline = time.time() + 30
        while time.time() < deadline and "left while unconscious" not in text(server_logs):
            time.sleep(0.5)
        ok = "left while unconscious" in text(server_logs)
        print(f"CHECK a crash while unconscious uses a life {str(ok).lower()}")
        if ok and not args.no_rejoin:
            # the server goes down too, once it has saved, and starts the mission again
            time.sleep(7)
            stop(server)
            time.sleep(1)
            shutil.copy2(common.newest_rpt(server_logs), out / "server1.rpt")
            server = start_server()
            game = start_game()
            ok = play(game, "LIVESTEST DONE", 70)
finally:
    stop(game)
    stop(server)
    time.sleep(1)
    common.keep_rpt(server_logs, out / "server.rpt")
    common.keep_rpt(game_logs, out / "game_last.rpt")
    shutil.rmtree(mission, ignore_errors=True)

failed = 0
for name in ("server1.rpt", "server.rpt", "game1.rpt") + (() if args.no_rejoin else ("game_last.rpt",)):
    if (out / name).exists():
        for line in (out / name).read_text(encoding="utf-8", errors="replace").splitlines():
            if re.search(r"LIVESTEST|\[PTF_Lives\]|PTF_Lives\\functions|rror in expression|rror Undefined", line) and ".pbo" not in line:
                print(f"  {name}: {line[:300]}")
                failed += "CHECK" in line and line.rstrip().endswith("false")
print(f"{'PASS' if ok and not failed else 'FAIL'}: {failed} failed check(s), {int(time.time() - started)} s, results in {out}")
sys.exit(0 if ok and not failed else 1)
