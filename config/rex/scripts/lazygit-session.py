import fcntl
import os
import socket
import sys
from pathlib import Path


def main():
    path = Path(sys.argv[1])
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    lock = os.open(path.parent, os.O_RDONLY | os.O_DIRECTORY)
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        sys.exit("LazyGit is already running for this Rex session")

    if path.is_symlink() or (path.exists() and not path.is_socket()):
        sys.exit(f"Unexpected file at {path}")
    if path.is_socket():
        with socket.socket(socket.AF_UNIX) as probe:
            probe.settimeout(0.5)
            try:
                probe.connect(str(path))
            except ConnectionRefusedError:
                path.unlink()
            else:
                sys.exit("LazyGit socket is already in use")

    os.set_inheritable(lock, True)
    os.execvp("lazygit", ["lazygit", "--listen", str(path), *sys.argv[2:]])


if __name__ == "__main__":
    main()
