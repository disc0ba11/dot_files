#!/usr/bin/env python3
"""Переключатель и индикатор одного профиля OpenVPN для Waybar."""
import contextlib
import errno
import fcntl
import json
import os
from pathlib import Path
import pwd
import select
import shutil
import socket
import subprocess
import sys
import tempfile
import time

LABEL = "ТЫ ПОД ВПНОМ, БРАТ"
PROFILE = Path(subprocess.check_output(["xdg-user-dir", "DOWNLOAD"], text=True).rstrip("\n")) / "wize-split-linux.ovpn"
# /run is root-owned. OpenVPN creates its own socket and checks connecting users using SO_PEERCRED.
SOCKET = Path("/run") / f"waybar-wize-{os.getuid()}.sock"
MARKER = "# waybar-wize-vpn"
QUICK_GROUP = "waybar-wize-vpn"
OFFLINE = {errno.ENOENT, errno.ECONNREFUSED}


class Problem(Exception):
    pass


def options_block(newline):
    account = pwd.getpwuid(os.getuid()).pw_name
    quoted = account.replace("\\", "\\\\").replace('"', '\\"')
    lines = ["", MARKER + " begin", f'management "{SOCKET}" unix',
             f'management-client-user "{quoted}"', MARKER + " end", ""]
    return newline.join(os.fsencode(line) for line in lines)


def state_name(line):
    if line.startswith(">STATE:"):
        line = line[7:]
    fields = line.split(",", 2)
    if len(fields) >= 2 and fields[0].isdigit() and fields[1].isidentifier():
        return fields[1]
    return None


def stop_openvpn(timeout=1.4):
    deadline = time.monotonic() + timeout
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
        connection.settimeout(timeout)
        try:
            connection.connect(str(SOCKET))
        except OSError as exc:
            if exc.errno in OFFLINE:
                return False
            raise
        connection.sendall(b"signal SIGTERM\n")
        with connection.makefile("rb") as stream:
            for _ in range(64):
                remaining = deadline - time.monotonic()
                if remaining <= 0:
                    raise TimeoutError("OpenVPN занят")
                connection.settimeout(remaining)
                line = stream.readline(4096)
                if not line:
                    break
                line = line.decode("utf-8", "replace").strip()
                if line.startswith("ERROR:") or line.startswith("ENTER PASSWORD"):
                    raise Problem("OpenVPN отклонил команду управления.")
                if line.startswith("SUCCESS:"):
                    return True
        raise Problem("OpenVPN закрыл канал управления без ответа.")


def notice(text):
    print(text, file=sys.stderr)
    if shutil.which("notify-send"):
        subprocess.run(["notify-send", "Рабочий VPN", text], check=False)
    elif shutil.which("hyprctl"):
        subprocess.run(["hyprctl", "notify", "-1", "6000", "rgb(88c0d0)", text],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)


def refresh():
    if shutil.which("pkill"):
        subprocess.run(["pkill", "-RTMIN+9", "-u", str(os.getuid()), "-x", "waybar"],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)


def existing_openvpn():
    """Identify the manual foreground command for this particular file, including a pre-install session."""
    wanted = PROFILE.resolve()
    for proc in Path("/proc").iterdir():
        if not proc.name.isdecimal():
            continue
        try:
            if (proc / "comm").read_text().strip() != "openvpn":
                continue
            args = [os.fsdecode(arg) for arg in (proc / "cmdline").read_bytes().split(b"\0") if arg]
            candidates = [args[1]] if len(args) == 2 and not args[1].startswith("-") else []
            for index, value in enumerate(args):
                if value == "--config" and index + 1 < len(args):
                    candidates.append(args[index + 1])
                elif value.startswith("--config="):
                    candidates.append(value.partition("=")[2])
            for candidate in candidates:
                path = Path(candidate)
                if not path.is_absolute():
                    path = (proc / "cwd").readlink() / path
                if path.resolve() == wanted:
                    return True
        except (OSError, UnicodeError, RuntimeError):
            continue
    return False


def runtime_dir():
    runtime = Path(os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}")
    directory = runtime / "waybar-wize-vpn"
    directory.mkdir(mode=0o700, exist_ok=True)
    return directory


@contextlib.contextmanager
def file_lock(name, *, shared=False, timeout=0):
    deadline = time.monotonic() + timeout
    kind = fcntl.LOCK_SH if shared else fcntl.LOCK_EX
    with (runtime_dir() / name).open("a") as lock:
        while True:
            try:
                fcntl.flock(lock, kind | fcntl.LOCK_NB)
                break
            except BlockingIOError:
                if time.monotonic() >= deadline:
                    yield None
                    return
                time.sleep(0.03)
        yield lock


def socket_id():
    try:
        info = SOCKET.stat()
    except FileNotFoundError:
        return None
    return f"{info.st_dev}.{info.st_ino}.{info.st_ctime_ns}"


def monitor(instance):
    """Subscribe once for both bars. The control lock lets the hotkey take over OpenVPN's single socket."""
    directory = runtime_dir()
    state_file = directory / "state"
    temporary = directory / "state.new"
    state = None
    try:
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
            connection.settimeout(0.8)
            connection.connect(str(SOCKET))
            if socket_id() != instance:
                return
            connection.sendall(b"state on 1\n")
            buffered = b""
            while True:
                with file_lock("control.lock", shared=True) as available:
                    if available is None:
                        return
                if not select.select([connection], [], [], 0.25)[0]:
                    continue
                chunk = connection.recv(8192)
                if not chunk:
                    return
                buffered += chunk
                if len(buffered) > 65536:
                    raise Problem("Слишком длинный ответ OpenVPN.")
                lines = buffered.split(b"\n")
                buffered = lines.pop()
                for line in lines:
                    text = line.decode("ascii", "replace").strip()
                    if text.startswith(("ERROR:", "ENTER PASSWORD")):
                        raise Problem("OpenVPN отклонил запрос состояния.")
                    new_state = state_name(text)
                    if new_state is None or state == new_state:
                        continue
                    temporary.write_text(f"{instance} {new_state}\n", encoding="ascii")
                    temporary.replace(state_file)
                    changed = (state == "CONNECTED") != (new_state == "CONNECTED")
                    state = new_state
                    if changed:
                        refresh()
    finally:
        state_file.unlink(missing_ok=True)
        temporary.unlink(missing_ok=True)
        if state == "CONNECTED":
            refresh()


def start_monitor(lock, instance):
    fd = lock.fileno()
    subprocess.Popen([sys.executable, str(Path(__file__).resolve()), "monitor", str(fd), instance],
                     pass_fds=(fd,), start_new_session=True, stdin=subprocess.DEVNULL,
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def reported_state():
    instance = socket_id()
    if instance is None:
        return None
    state_file = runtime_dir() / "state"
    with file_lock("control.lock", shared=True) as available:
        if available is None:
            return None
        with file_lock("monitor.lock") as owner:
            started = owner is not None
            if started:
                state_file.unlink(missing_ok=True)
                start_monitor(owner, instance)
        # On first invocation allow the subscriber to receive the initial state.
        until = time.monotonic() + (0.65 if started else 0)
        while True:
            try:
                fields = state_file.read_text(encoding="ascii").split()
                if len(fields) == 2 and fields[0] == instance:
                    return fields[1]
            except FileNotFoundError:
                pass
            if time.monotonic() >= until:
                return None
            time.sleep(0.02)


def stop_managed():
    with file_lock("control.lock", timeout=1.0) as control:
        if control is None:
            raise Problem("Переключение VPN уже выполняется.")
        with file_lock("monitor.lock", timeout=1.6) as owner:
            if owner is None:
                raise Problem("Канал управления OpenVPN пока занят. Повтори нажатие.")
            return stop_openvpn()


def enrolled():
    data = PROFILE.read_bytes()
    return any(options_block(nl) in data for nl in (b"\n", b"\r\n"))


def focused_output():
    hyprctl = shutil.which("hyprctl")
    if hyprctl:
        try:
            result = subprocess.run([hyprctl, "-j", "monitors"], capture_output=True,
                                    text=True, timeout=0.8, check=True)
            for monitor_info in json.loads(result.stdout):
                if monitor_info.get("focused") and monitor_info.get("name"):
                    return monitor_info["name"]
        except (OSError, ValueError, AttributeError, subprocess.SubprocessError):
            pass
    return None


def quick_terminal(kitten):
    # This private socket addresses only the VPN window, including when another Kitty is focused.
    with tempfile.TemporaryDirectory(prefix="qa-", dir=runtime_dir()) as folder:
        address = "unix:" + str(Path(folder) / "kitty-{kitty_pid}.sock")
        args = [kitten, "quick-access-terminal", "--config=NONE", "--instance-group", QUICK_GROUP,
                "-o", "edge=center-sized", "-o", "columns=64", "-o", "lines=9",
                "-o", "app_id=" + QUICK_GROUP, "-o", "kitty_override=allow_remote_control=socket-only",
                "-o", "kitty_override=listen_on=" + address]
        output = focused_output()
        if output:
            args.extend(["-o", "output_name=" + output])
        args.extend([sys.executable, str(Path(__file__).resolve()), "foreground", address])
        result = subprocess.run(args, cwd=Path.home(), check=False)
        if result.returncode:
            raise Problem("Kitty не смог открыть или завершить быстрый терминал VPN. Запусти vpn_switch.sh из терминала, чтобы увидеть сообщение.")
        return 0


def panel_visibility(address, action):
    try:
        result = subprocess.run(
            ["kitten", "@", "--to", address, "--use-password=never",
             "resize-os-window", "--action=" + action],
            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            timeout=2.5, check=False)
        return result.returncode == 0
    except (OSError, subprocess.TimeoutExpired):
        return False


def wait_in_panel(client, address):
    # Leave sudo and OpenVPN on the same terminal. Only change the visibility of its OS window.
    hidden = False
    auth_since = None
    next_attempt = 0.0
    while True:
        try:
            return client.wait(timeout=1 if hidden else 0.35)
        except subprocess.TimeoutExpired:
            pass
        try:
            phase = reported_state()
        except (OSError, Problem):
            continue
        now = time.monotonic()
        if phase == "CONNECTED":
            auth_since = None
            action = "hide" if not hidden else None
        elif hidden and phase in ("AUTH", "AUTH_PENDING"):
            if auth_since is None:
                auth_since = now
            # A slow authentication may need input. An ordinary network outage stays in the background.
            action = "show" if now - auth_since >= 8 else None
        else:
            auth_since = None
            action = None
        if action and now >= next_attempt:
            if panel_visibility(address, action):
                hidden = action == "hide"
            next_attempt = now + 2


def foreground(address=None):
    if not enrolled():
        raise Problem("Профиль был заменён. Повтори установку перед подключением.")
    env = dict(os.environ)
    env.pop("NOTIFY_SOCKET", None)
    env.pop("WATCHDOG_PID", None)
    env.pop("WATCHDOG_USEC", None)
    if address:
        address = address.replace("{kitty_pid}", os.environ.get("KITTY_PID") or str(os.getppid()))
        print("Рабочий VPN · Wize", flush=True)
    # These are absolute system binaries on Arch. Authentication remains on the controlling terminal.
    with subprocess.Popen(["/usr/bin/sudo", "--", "/usr/bin/openvpn", "--config", str(PROFILE)],
                          cwd=Path.home(), env=env) as client:
        code = wait_in_panel(client, address) if address else client.wait()
    if code and sys.stdin.isatty():
        if address and not panel_visibility(address, "show"):
            notice(f"OpenVPN или sudo завершился с кодом {code}. Вывод в быстром терминале VPN.")
        print(f"OpenVPN или sudo завершился с кодом {code}. Выше вывод команды.", file=sys.stderr)
        with contextlib.suppress(EOFError, KeyboardInterrupt):
            input("Нажми Enter, чтобы закрыть окно. ")
    return code


def toggle():
    instance = socket_id()
    if instance is not None and stop_managed():
        refresh()
        return 0
    # Keep the launch lock while Kitty owns the foreground client, including the initial sudo prompt.
    with file_lock("launch.lock") as acquired:
        if acquired is None:
            notice("Подключение уже запущено. Пароль вводится в быстром терминале VPN.")
            return 0
        if socket_id() not in (None, instance):
            # A new OpenVPN session came online while the hotkey was being handled.
            return 0
        if existing_openvpn():
            raise Problem("Этот профиль уже запущен без доступного канала управления. Заверши прежний запуск через Ctrl+C в его терминале и подключись заново.")
        if not enrolled():
            raise Problem("Профиль был заменён. Повтори установку, чтобы вернуть поддержку Waybar.")
        kitten = shutil.which("kitten")
        if not kitten:
            raise Problem("В PATH нет kitten из пакета kitty. Рабочий VPN по-прежнему можно запустить командой sudo openvpn.")
        return quick_terminal(kitten)


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "foreground":
        return foreground(sys.argv[2])
    if len(sys.argv) == 4 and sys.argv[1] == "monitor":
        # The launching Waybar script transfers its exclusive monitor lock to this process.
        with os.fdopen(int(sys.argv[2]), "a"):
            try:
                monitor(sys.argv[3])
            except (OSError, Problem):
                pass
        return 0
    command = sys.argv[1] if len(sys.argv) == 2 else ""
    if command == "status":
        try:
            state = reported_state()
        except (OSError, Problem):
            state = None
        print(LABEL if state == "CONNECTED" else "")
        return 0
    if command == "foreground":
        return foreground()
    if command == "toggle":
        return toggle()
    raise Problem("Режимы: status, toggle, foreground.")


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, Problem) as exc:
        notice(str(exc))
        sys.exit(1)
    except KeyboardInterrupt:
        sys.exit(130)
