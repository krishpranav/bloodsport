#!/usr/bin/env python3
"""Measures Bloodsport through a real 200x50 terminal, in a throwaway repository with two quiet agents:
first in the ring, then with the agents' full terminals.

Usage: scripts/speed.py PATH_TO_BLOODSPORT. Takes about 40 seconds. Close other programs first.
"""
import fcntl
import os
import pty
import select
import statistics
import struct
import subprocess
import sys
import tempfile
import termios
import time

COLS, ROWS = 200, 50
SAMPLES = 60
IDLE_SECONDS = 8
# Characters that never appear in the control sequences around them.
TYPED = "~@#%&"


def make_repo(folder):
    agent = os.path.join(folder, "agent.sh")
    with open(agent, "w") as f:
        f.write("#!/bin/sh\necho agent-ready\nexec cat\n")
    os.chmod(agent, 0o755)
    repo = os.path.join(folder, "repo")
    os.mkdir(repo)
    git = ["git", "-C", repo, "-c", "user.name=speed", "-c", "user.email=speed@localhost", "-c", "commit.gpgsign=false"]
    subprocess.run([*git, "init", "-q"], check=True)
    subprocess.run([*git, "commit", "-q", "--allow-empty", "-m", "start"], check=True)
    return repo, agent


def start(program, repo, agent, data):
    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(repo)
        os.environ.update(TERM="xterm-256color", COLORTERM="truecolor", XDG_DATA_HOME=data)
        time.sleep(0.2)  # Lets the parent set the size first.
        os.execv(program, [program, "measure the speed", "--yes", "--agents", f"a={agent},b={agent}"])
    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", ROWS, COLS, 0, 0))
    return pid, fd


def read_until(fd, seconds, wanted=None):
    """Reads for up to `seconds`, stopping early once `wanted` arrives. Returns whether it did."""
    end, seen = time.perf_counter() + seconds, b""
    while (left := end - time.perf_counter()) > 0:
        if not select.select([fd], [], [], left)[0]:
            return False
        try:
            seen += os.read(fd, 1 << 20)
        except OSError:
            return False
        if wanted and wanted in seen:
            return True
    return False


def usage(pid):
    fields = subprocess.run(["ps", "-o", "time=,rss=", "-p", str(pid)], capture_output=True, text=True, check=True).stdout.split()
    minutes, seconds = fields[0].split(":")[-2:]
    return int(minutes) * 60 + float(seconds), int(fields[1])


def time_keys(fd, keys, wanted_of, after):
    times = []
    for i in range(SAMPLES):
        # Spread over the drawing cycle, so luck with its timing averages out.
        read_until(fd, 0.05 + 0.0037 * (i % 9))
        key = keys[i % len(keys)]
        began = time.perf_counter()
        os.write(fd, key.encode())
        if not read_until(fd, 2, wanted_of(key).encode()):
            sys.exit(f"no answer to key {key!r}")
        times.append((time.perf_counter() - began) * 1000)
        if after:
            os.write(fd, after)
    times.sort()
    return f"median {statistics.median(times):.1f} ms, worst {times[-1]:.1f} ms of {SAMPLES}"


def measure_view(name, pid, fd):
    cpu, _ = usage(pid)
    read_until(fd, IDLE_SECONDS)
    # `ps` is the referee here, so its own rounding of 10 ms is included.
    cpu_after, memory = usage(pid)
    print(f"{name + ', quiet agents:':<28}{100 * (cpu_after - cpu) / IDLE_SECONDS:.1f}% of a core, {memory / 1024:.0f} MB of memory")
    print(f"{name + ', key to its result:':<28}{time_keys(fd, 'q', lambda _: 'Stop the race', b'n')}")
    os.write(fd, b"\r")
    read_until(fd, 0.5)
    print(f"{name + ', letter to its echo:':<28}{time_keys(fd, TYPED, lambda key: key, None)}")
    os.write(fd, b"\x1d")
    read_until(fd, 0.2)


def main():
    program = os.path.abspath(sys.argv[1])
    with tempfile.TemporaryDirectory() as folder:
        repo, agent = make_repo(folder)
        pid, fd = start(program, repo, agent, os.path.join(folder, "data"))
        if not read_until(fd, 10, b"agent-ready"):
            sys.exit("the race never started")
        # Past the intro, which any key ends.
        os.write(fd, b" ")
        read_until(fd, 2)
        measure_view("ring", pid, fd)
        os.write(fd, b"t")
        read_until(fd, 1)
        measure_view("terminals", pid, fd)
        os.write(fd, b"q")
        read_until(fd, 1, b"Stop the race")
        os.write(fd, b"y")
        read_until(fd, 5, b"No winner")
        read_until(fd, 1)
        os.waitpid(pid, 0)
    print(f"{'program size:':<28}{os.path.getsize(program) / 1e6:.1f} MB")


main()
