#!/usr/bin/env python3
"""Checks that the board is drawn before the computer starts thinking.

Runs tests/slowbrain.icn (a brain that takes three seconds) on a
pseudo-terminal, as a person would see it, and notes when output arrives:

  * human plays White: after e2e4 is typed, the board with the pawn on e4
    and the "1. e2e4" line must appear at once, not with the reply;
  * while the computer thinks, a dot is added to that line each second,
    and the reply follows the dots: "1. e2e4 ... a7a6";
  * computer plays White (-b): the starting board must appear at once,
    and its move line gets the dots too.

Prints PASS or FAIL lines; the exit status is 1 if anything failed.
"""
import os
import pty
import re
import select
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROMPT_WAIT = 1.5   # seconds: "at once"
THINKING = 3.0      # what slowbrain.icn waits


def watch(args, move=None, seconds=6.0):
    """Runs the slow program; returns [(seconds since start or since the move, text)]."""
    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(ROOT)
        os.execvp("gcon", ["gcon", "run", "tests/slowbrain.icn"] + args)
    start = time.time()
    origin = start if move is None else None
    seen = ""
    events = []
    while time.time() - start < seconds + 5:
        ready, _, _ = select.select([fd], [], [], 0.1)
        if origin is not None and time.time() - origin > seconds:
            break
        if not ready:
            continue
        try:
            data = os.read(fd, 4096)
        except OSError:
            break
        if not data:
            break
        text = data.decode(errors="replace").replace("\r", "")
        seen += text
        if origin is None:
            if seen.rstrip().endswith("1."):
                os.write(fd, (move + "\n").encode())
                origin = time.time()
                seen = ""
        else:
            events.append((time.time() - origin, text))
    os.kill(pid, 9)
    os.waitpid(pid, 0)
    os.close(fd)
    return events


def shown_by(events, limit):
    return "".join(text for when, text in events if when <= limit)


def after_move_line(text, line):
    """What follows the move line (the dots, if any), or None if it is not there yet."""
    return text.split(line)[-1] if line in text else None


MOVE = r"[a-h][1-8][a-h][1-8]"


failed = 0


def check(name, ok):
    global failed
    ok = bool(ok)
    print(("PASS  " if ok else "FAIL  ") + name)
    if not ok:
        failed += 1


events = watch([], move="e2e4")
early = shown_by(events, PROMPT_WAIT)
everything = shown_by(events, 99)
check("board with the human's move is drawn before the computer thinks",
      "4 ....P..." in early)
check("the move line '1. e2e4' is shown while the computer thinks",
      "1. e2e4 " in early)
check("the computer's reply arrives only after it has thought",
      everything.count("abcdefgh") >= 2 and early.count("abcdefgh") == 1)

check("no dot in the first half second of thinking",
      after_move_line(shown_by(events, 0.5), "1. e2e4 ") == "")
check("a dot a second appears while the computer thinks",
      re.fullmatch(r"\.{1,2}", after_move_line(shown_by(events, 2.6), "1. e2e4 ") or ""))
check("the reply follows the dots on the same line: 1. e2e4 ... a7a6",
      re.search(r"1\. e2e4 \.{2,3} " + MOVE + r"\n", everything))

events = watch(["-b"])
early = shown_by(events, PROMPT_WAIT)
everything = shown_by(events, 99)
check("with the computer playing White, the starting board is drawn at once",
      "2 PPPPPPPP" in early and "1. " in early)
check("the computer's own move line gets the dots: 1. ... a2a3",
      re.search(r"1\. \.{2,3} " + MOVE + r"\n", everything))

print()
print("render test:", "all passed" if not failed else f"{failed} failed")
sys.exit(1 if failed else 0)
