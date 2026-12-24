"""Stop the whole 32-bit NetBSD build group before unmounting /work."""

import os
from pathlib import Path
import signal
import subprocess
import sys
import time


def build(command, deadline):
    print(f"Building until {time.ctime(deadline)} at the latest.", flush=True)
    make = subprocess.Popen(command, start_new_session=True)
    try:
        return make.wait(timeout=max(0, deadline - time.time()))
    except subprocess.TimeoutExpired:
        print("Stage deadline reached. Stopping gmake for the next job.", flush=True)
        # Give make a chance to remove unfinished targets before killing any
        # surviving wrappers, assemblers or compiler children holding /work.
        make.terminate()
        try:
            make.wait(timeout=120)
        except subprocess.TimeoutExpired:
            pass
        try:
            os.killpg(make.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        make.wait()
        Path(".stage-partial").touch()
        return 0


if __name__ == "__main__":
    sys.exit(build(sys.argv[1:], int(os.environ["STAGE_DEADLINE"])))
