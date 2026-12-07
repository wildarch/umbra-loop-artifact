#!/bin/bash
# Run scripts/init.sh for every Graphalytics platform.
# Arguments (e.g. the graphs directory) are passed on to each init.sh.
set -eo pipefail

rootdir="$( cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd )"

for platform in ag duckdb umbra; do
    echo "=== Initializing ${platform}"
    "${rootdir}/${platform}/scripts/init.sh" "$@"
done
