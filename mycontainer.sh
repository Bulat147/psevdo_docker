#!/bin/bash

set -euo pipefail

if [ $# -eq 0 ]; then
    echo "Command required"
    exit 1
fi

CGROUP_NAME="mycontainer_$$"
CGROUP_PATH="/sys/fs/cgroup/${CGROUP_NAME}"

cleanup() {
    echo "[*] Cleaning..."

    if [ -d "$CGROUP_PATH" ]; then
        if [ -f "$CGROUP_PATH/cgroup.procs" ]; then
            while read -r pid; do
                kill -9 "$pid" 2>/dev/null || true
            done < "$CGROUP_PATH/cgroup.procs"
        fi
        rmdir "$CGROUP_PATH" 2>/dev/null || true
    fi
}

trap cleanup EXIT INT TERM

echo "[*] Creating cgroup: $CGROUP_NAME"

mkdir "$CGROUP_PATH"
echo $((100*1024*1024)) > "$CGROUP_PATH/cpu.max"

unshare \
    --fork \
    --pid \
    --uts \
    --net \
    --mount \
    --mount-proc \
    bash -c "
        hostname container
        echo \$\$ > '$CGROUP_PATH/cgroup.procs'
        exec $*
    "

EXIT_CODE=$?

echo "[*] Process exited with code $EXIT_CODE"

exit "$EXIT_CODE"
