"""Shared acquisition flow: arg -> kdialog/zenity picker -> terminal prompt."""

import os
import subprocess


def pick_with_gui(caption) -> str:
    """Open a file-picker dialog and return the chosen path (or '')."""
    if not (os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY")):
        return ""
    home = os.path.expanduser("~")
    tools = [
        ["kdialog", "--getopenfilename", home, caption, "800"],
        ["zenity", "--file-selection", "--filename="],
    ]
    for cmd in tools:
        if not _which(cmd[0]):
            continue
        try:
            out = subprocess.run(cmd, capture_output=True, text=True, check=False)
        except OSError:
            continue
        path = out.stdout.strip()
        if path:
            return path
    return ""


def _which(name) -> bool:
    return any(
        os.access(os.path.join(d, name), os.X_OK)
        for d in os.environ.get("PATH", "").split(os.pathsep)
    )


def stdin_is_tty() -> bool:
    return os.isatty(0)
