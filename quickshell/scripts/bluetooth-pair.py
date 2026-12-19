#!/usr/bin/env python3
# Pair, trust and connect a Bluetooth device through bluetoothctl, which
# registers its own BlueZ agent so devices that need a PIN or a passkey
# confirmation can pair.
#
# Adapted from noctalia-shell's Scripts/python/src/network/bluetooth-pair.py
# (MIT, Copyright (c) 2025 noctalia-dev). AQUA's change: it never answers a
# passkey prompt itself. It reports to the shell on stdout and waits for
# the user's answer on stdin:
#   PASSKEY_CONFIRM <code>   does the device show this code?  stdin: yes | no
#   PIN_REQUIRED             type the PIN / passkey           stdin: <pin>
#   PASSKEY_DISPLAY <code>   type this code on the device (keyboards)
#   RESULT paired|connected|failed
#
# usage: bluetooth-pair.py <addr> <pairWaitSeconds> <attempts> <intervalSec>
import errno
import os
import pty
import re
import select
import subprocess
import sys
import time


def log(msg) -> None:
    sys.stdout.write(f"{msg}\n")
    sys.stdout.flush()


def main() -> None:
    if len(sys.argv) < 5:
        log("usage: bluetooth-pair.py <addr> <pairWaitSeconds> <attempts> <intervalSec>")
        sys.exit(2)
    addr = sys.argv[1]
    if not re.fullmatch(r"[0-9A-Fa-f]{2}(:[0-9A-Fa-f]{2}){5}", addr):
        log(f"invalid address: {addr!r}")
        sys.exit(2)
    pair_wait = max(45.0, float(sys.argv[2]))
    attempts = max(1, int(sys.argv[3]))
    interval = max(1.0, float(sys.argv[4]))

    mfd, sfd = pty.openpty()
    proc = subprocess.Popen(["bluetoothctl"], stdin=sfd, stdout=sfd, stderr=sfd, close_fds=True)
    os.close(sfd)

    def send(cmd: str) -> None:
        os.write(mfd, (cmd + "\n").encode())

    def read(timeout: float = 1.0) -> str:
        out = b""
        end = time.time() + timeout
        while time.time() < end:
            r, _, _ = select.select([mfd], [], [], 0.1)
            if mfd in r:
                try:
                    data = os.read(mfd, 1024)
                except OSError as e:
                    if e.errno == errno.EIO:
                        break
                    raise
                if not data:
                    break
                out += data
        # strip colour codes and prompt redraws
        return re.sub(r"\x1b\[[0-9;?]*[A-Za-z]|\r", "", out.decode("utf-8", errors="replace"))

    def ask() -> str:
        line = sys.stdin.readline()
        return line.strip() if line else ""

    def finish(code: int, result: str) -> None:
        log(f"RESULT {result}")
        send("quit")
        time.sleep(0.3)
        proc.kill()
        sys.exit(code)

    time.sleep(1)
    send("agent KeyboardDisplay")
    send("default-agent")
    time.sleep(0.5)
    log(f"pairing {addr}")
    send(f"pair {addr}")

    start = time.time()
    paired = False
    while time.time() - start < pair_wait:
        out = read(0.5)
        if not out:
            continue
        if f"Device {addr} not available" in out:
            pair_wait += 30   # still being discovered
        m = re.search(r"Confirm passkey (\d+)", out) or re.search(r"Request confirmation.*?(\d{6})", out, re.S)
        if m:
            log(f"PASSKEY_CONFIRM {m.group(1)}")
            answer = ask().lower()
            send("yes" if answer == "yes" else "no")
            if answer != "yes":
                finish(1, "failed")
            continue
        if "Authorize service" in out or "Request authorization" in out:
            send("yes")   # the pairing the user just started asking to use a profile
            continue
        if "Enter passkey" in out or "Enter PIN code" in out:
            log("PIN_REQUIRED")
            pin = ask()
            if not pin:
                finish(1, "failed")
            send(pin)
            continue
        m = re.search(r"Passkey: (\d+)", out)
        if m:
            log(f"PASSKEY_DISPLAY {m.group(1)}")
        if any(s in out for s in ("Pairing successful", "Paired: yes", "Bonded: yes", "Already joined", "Already exists")):
            paired = True
            break
        if "Failed to pair" in out:
            break

    if not paired:
        send(f"info {addr}")
        time.sleep(1)
        paired = "Paired: yes" in read(1)
    if not paired:
        finish(1, "failed")

    log("RESULT paired")
    send(f"trust {addr}")
    time.sleep(1)
    for i in range(attempts):
        send(f"connect {addr}")
        time.sleep(interval)
        send(f"info {addr}")
        time.sleep(1)
        if "Connected: yes" in read(1):
            finish(0, "connected")
        log(f"connect attempt {i + 1}/{attempts} failed")
    finish(1, "paired")


if __name__ == "__main__":
    main()
