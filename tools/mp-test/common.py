"""Paths and helpers shared by run_server.py and run_client.py."""
import ctypes
import os
import re
import shutil
import subprocess
import threading
import time
from ctypes import wintypes
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
RPT_DIR = Path.home() / "AppData" / "Local" / "Arma 3"
STEAM = Path(os.environ.get("PTF_STEAM_DIR", r"C:\Program Files (x86)\Steam")) / "steamapps"


def game_dir():
    return STEAM / "common" / "Arma 3"


def server_dir():
    return STEAM / "common" / "Arma 3 Server"


def mod_argument(mod):
    """-mod= for the workshop mods in .hemtt/launch.toml, plus the build under test."""
    if not (Path(mod) / "addons").is_dir():
        raise SystemExit(f"No addons folder in {mod}. Pass the built mod folder.")
    ids = re.findall(r'"(\d{6,})"', (REPO / ".hemtt" / "launch.toml").read_text(encoding="utf-8"))
    workshop = STEAM / "workshop" / "content" / "107410"
    mods = [workshop / i for i in ids]
    missing = [m.name for m in mods if not m.is_dir()]
    if missing:
        print("Not subscribed, so left out:", ", ".join(missing), flush=True)
    return "-mod=" + ";".join([str(m) for m in mods if m.is_dir()] + [str(mod)])


def output_dir(label, clean=True):
    out = REPO / ".hemttout" / "mp-test" / label
    if clean:
        shutil.rmtree(out, ignore_errors=True)
    out.mkdir(parents=True, exist_ok=True)
    return out


def newest_rpt(profile):
    rpts = sorted(profile.glob("*.rpt"), key=lambda f: f.stat().st_mtime)
    return rpts[-1] if rpts else None


def keep_rpt(profile, target):
    rpt = newest_rpt(profile)
    if rpt:
        shutil.copy2(rpt, target)


def launch_in_background(command, cwd, **popen_options):
    """Start the game or server without interrupting whoever is at the keyboard.

    Starts it unactivated, sends each of its windows to the back, and if one takes focus anyway,
    hands focus straight back to the window that had it. Use this for every game launch.
    """
    startup = subprocess.STARTUPINFO()
    startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
    startup.wShowWindow = 4  # SW_SHOWNOACTIVATE
    process = subprocess.Popen(command, cwd=cwd, startupinfo=startup, **popen_options)
    threading.Thread(target=_keep_in_background, args=(process,), daemon=True).start()
    return process


def _keep_in_background(process):
    user32 = ctypes.WinDLL("user32", use_last_error=True)
    kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
    user32.GetForegroundWindow.restype = wintypes.HWND
    user32.GetWindowThreadProcessId.argtypes = [wintypes.HWND, ctypes.POINTER(wintypes.DWORD)]
    user32.SetForegroundWindow.argtypes = [wintypes.HWND]
    user32.SetWindowPos.argtypes = [wintypes.HWND, wintypes.HWND] + [ctypes.c_int] * 4 + [wintypes.UINT]
    user32.IsWindowVisible.argtypes = [wintypes.HWND]
    enum_type = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    user32.EnumWindows.argtypes = [enum_type, wintypes.LPARAM]
    HWND_BOTTOM, NO_MOVE_SIZE_ACTIVATE = wintypes.HWND(1), 0x0013

    def owner(window):
        pid = wintypes.DWORD()
        user32.GetWindowThreadProcessId(window, ctypes.byref(pid))
        return pid.value

    def restore(window, foreground):
        # Windows only lets the foreground's input queue change the foreground.
        theirs = user32.GetWindowThreadProcessId(foreground, None)
        ours = kernel32.GetCurrentThreadId()
        user32.AttachThreadInput(ours, theirs, True)
        user32.SetForegroundWindow(window)
        user32.AttachThreadInput(ours, theirs, False)

    previous = user32.GetForegroundWindow()
    seen = set()
    while process.poll() is None:
        windows = []

        def collect(window, _):
            if owner(window) == process.pid and user32.IsWindowVisible(window):
                windows.append(window)
            return True

        user32.EnumWindows(enum_type(collect), 0)
        for window in windows:
            if window not in seen:
                seen.add(window)
                user32.SetWindowPos(window, HWND_BOTTOM, 0, 0, 0, 0, NO_MOVE_SIZE_ACTIVATE)

        foreground = user32.GetForegroundWindow()
        if foreground:
            if owner(foreground) == process.pid:
                user32.SetWindowPos(foreground, HWND_BOTTOM, 0, 0, 0, 0, NO_MOVE_SIZE_ACTIVATE)
                if previous:
                    restore(previous, foreground)
            else:
                previous = foreground
        time.sleep(0.1)
