#!/usr/bin/env python3
import fcntl
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time
from urllib.parse import urlsplit

runtime = Path(os.environ.get("XDG_RUNTIME_DIR", f"/tmp/waybar-player-{os.getuid()}"))
runtime.mkdir(mode=0o700, exist_ok=True)
state = runtime / "waybar-selected-player"
order = ("yandex", "vk", "telegram")


def ctl(*args):
    return subprocess.run(["playerctl", *args], capture_output=True, text=True,
                          errors="replace").stdout.strip()


def kind(player):
    name = player.lower().split(".")[0]
    if name in ("telegramdesktop", "telegram", "tdesktop"):
        return "telegram"
    if name in ("yandexmusic", "yandex-music"):
        return "yandex"
    if name in ("vk", "vkmusic", "vk-music"):
        return "vk"
    match = re.match(r"chromium\.instance(\d+)", player)
    if match:
        try:
            if Path(f"/proc/{match[1]}/exe").resolve().name in ("yandexmusic", "yandex-music"):
                return "yandex"
        except OSError:
            pass
    if name in ("firefox", "chromium", "chrome"):
        url = ctl("--player=" + player, "metadata", "xesam:url")
        try:
            host = urlsplit(url).hostname or ""
        except ValueError:
            return
        for domain in ("vk.com", "vk.ru", "vkvideo.ru", "userapi.com"):
            if host == domain or host.endswith("." + domain):
                return "vk"


def available():
    players = {}
    for player in sorted(ctl("--list-all").splitlines()):
        service = kind(player)
        if service:
            players[player] = service
    return dict(sorted(players.items(), key=lambda item: order.index(item[1])))


def select(players, advance=False):
    with (runtime / "waybar-player.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        try:
            current = state.read_text().strip()
        except FileNotFoundError:
            current = ""
        if not players:
            state.unlink(missing_ok=True)
            return ""
        if current not in players:
            current = next((p for p in players if ctl("--player=" + p, "status") == "Playing"),
                           next(iter(players)))
        if advance:
            names = list(players)
            current = names[(names.index(current) + 1) % len(names)]
        if not state.exists() or state.read_text().strip() != current:
            state.write_text(current)
        return current


def display(player, service):
    status = ctl("--player=" + player, "status")
    fields = [ctl("--player=" + player, "metadata", key) for key in ("artist", "title")]
    artist, title = (" ".join(value.split()) for value in fields)
    track = " - ".join(filter(None, (artist, title))) if artist not in title else title
    if len(track) > 45:
        track = track[:42] + "..."
    icon = {"Playing": "", "Paused": ""}.get(status, "")
    return {"text": " " + " ".join(filter(None, (track, icon))), "class": service}


def watch():
    previous = {}
    active = resume = ""
    while True:
        players = available()
        statuses = {p: ctl("--player=" + p, "status") for p in players}
        started = [p for p in players if statuses[p] == "Playing" and previous.get(p) != "Playing"]
        if started:
            target = started[-1]
            interrupted = [p for p in players if p != target and statuses[p] == "Playing"]
            resume = ""
            if players[target] == "telegram":
                resume = active if active in interrupted else next(iter(interrupted), "")
            for p in interrupted:
                ctl("--player=" + p, "pause")
            active = target
            with (runtime / "waybar-player.lock").open("a") as lock:
                fcntl.flock(lock, fcntl.LOCK_EX)
                state.write_text(active)
        elif resume and statuses.get(active) != "Playing":
            if statuses.get(resume) == "Paused":
                ctl("--player=" + resume, "play")
            resume = ""
        previous = statuses
        time.sleep(0.5)


if __name__ == "__main__":
    mode, *args = sys.argv[1:]
    if mode == "watch":
        watch()
    players = available()
    advance = (mode == "display" and args == ["next"]) or (mode == "control" and args == ["next-player"])
    player = select(players, advance)
    if mode == "display":
        print(json.dumps(display(player, players[player]) if player else {"text": ""}, ensure_ascii=False))
    elif advance:
        subprocess.run(["pkill", "-RTMIN+5", "-x", "waybar"])
    elif player:
        os.execvp("playerctl", ["playerctl", "--player=" + player, *args])
