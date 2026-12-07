"""Running binaries from docker image tarballs without a container runtime.

The `snellius/build_*.sh` scripts export docker images to tar.gz files. We
extract such a tarball into a directory and invoke its binaries through the
image's own dynamic linker and libraries, so they do not depend on the host's
glibc. Commands are lists of arguments meant to be spread into a
`subprocess.run` call, or written to a wrapper script with `write_wrapper`.

Can also be used from the command line to create wrapper scripts:

    python3 -m util.image umbra.tar.gz $TMPDIR/umbra umbra-sql umbra-server
"""

import argparse
import shlex
import socket
import subprocess
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SNELLIUS = ROOT / 'snellius'


def extract_tar(tar_path, dest):
    """Extract a docker image tar.gz into dest (created if missing)."""
    dest = Path(dest)
    dest.mkdir(parents=True, exist_ok=True)
    subprocess.run(['tar', 'xf', Path(tar_path).resolve()], cwd=dest,
                   check=True)


def image_command(root, binary):
    """Command prefix that runs `binary` (a path inside the image, e.g.
    'usr/local/bin/umbra-sql') with the image's linker and libraries."""
    root = Path(root).resolve()
    lib_dir = root / 'lib/x86_64-linux-gnu'
    usr_lib_dir = root / 'usr/lib/x86_64-linux-gnu'
    usr_local_lib_dir = root / 'usr/local/lib'
    return [lib_dir / 'ld-linux-x86-64.so.2',
            '--library-path', f'{lib_dir}:{usr_lib_dir}:{usr_local_lib_dir}',
            root / binary]


def find_binary(root, name):
    """Locate an executable by name in the usual bin directories of an image.

    Also accepts the name with dashes replaced by underscores, since some
    Umbra images ship e.g. `umbra_sql` instead of `umbra-sql`."""
    for candidate in dict.fromkeys([name, name.replace('-', '_')]):
        for d in ['usr/local/bin', 'usr/bin', 'bin']:
            if (Path(root) / d / candidate).is_file():
                return f'{d}/{candidate}'
    raise FileNotFoundError(f'{name} not found in image at {root}')


def write_wrapper(path, command):
    """Write an executable shell script that runs `command` with the
    script's arguments appended."""
    path = Path(path)
    path.write_text(
        '#!/bin/sh\n'
        f'exec {shlex.join(str(c) for c in command)} "$@"\n')
    path.chmod(0o755)
    return path


def setup_image(tar_path, root, binaries):
    """Extract an image and create a wrapper script per binary.

    Returns a dict mapping binary name to wrapper path. Wrappers are written to
    `root/wrappers`.
    """
    root = Path(root)
    extract_tar(tar_path, root)
    wrappers_dir = root / 'wrappers'
    wrappers_dir.mkdir(parents=True, exist_ok=True)
    return {
        name: write_wrapper(wrappers_dir / name,
                            image_command(root, find_binary(root, name)))
        for name in binaries
    }


# ---------------------------------------------------------------------------
# Servers
# ---------------------------------------------------------------------------

def pick_port():
    with socket.socket() as s:
        s.bind(('', 0))
        return s.getsockname()[1]


def wait_for_port(port, timeout=60):
    """Wait until a server accepts TCP connections on localhost:port."""
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        try:
            socket.create_connection(('localhost', port), timeout=1).close()
            print("server ready!")
            return
        except OSError:
            time.sleep(0.1)
    raise RuntimeError("Server did not start in time")


def shutdown_server(server):
    """Gracefully terminate a server process, killing it if it hangs."""
    server.terminate()
    try:
        server.wait(timeout=10)
    except subprocess.TimeoutExpired:
        server.kill()
        server.wait()


def main():
    parser = argparse.ArgumentParser(
        description='Extract a docker image tarball and write wrapper scripts '
                    'for the given binaries to <root>/wrappers/.')
    parser.add_argument('tar', type=Path)
    parser.add_argument('root', type=Path)
    parser.add_argument('binaries', nargs='+')
    args = parser.parse_args()
    for name, wrapper in setup_image(args.tar, args.root,
                                     args.binaries).items():
        print(wrapper)


if __name__ == '__main__':
    main()
