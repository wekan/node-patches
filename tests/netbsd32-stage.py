"""Exercise the stage deadline with a descendant that ignores SIGTERM."""

import fcntl
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

stage = Path(__file__).resolve().parents[1] / "releases/netbsd32-stage.py"


def run(script, seconds):
    return subprocess.run(
        [sys.executable, stage, sys.executable, "-c", script],
        cwd=work,
        env=dict(os.environ, STAGE_DEADLINE=str(int(time.time()) + seconds)),
        timeout=10,
    ).returncode


with tempfile.TemporaryDirectory() as work:
    marker = Path(work) / ".stage-partial"
    for status in (0, 7):
        assert run(f"raise SystemExit({status})", 30) == status
        assert not marker.exists()
    assert run("""
import fcntl, os, signal, time
from pathlib import Path
if not os.fork():
    signal.signal(signal.SIGTERM, signal.SIG_IGN)
    worker = Path('worker').open('w')
    fcntl.flock(worker, fcntl.LOCK_EX)
time.sleep(15)
""", 3) == 0
    assert marker.exists()
    # An unreaped zombie can still have a PID, but cannot hold a file lock.
    with (Path(work) / "worker").open() as worker:
        for _ in range(50):
            try:
                fcntl.flock(worker, fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except BlockingIOError:
                time.sleep(0.1)
        else:
            raise AssertionError("a worker survived the checkpoint")
print("NetBSD stage status and descendant cleanup passed.")
