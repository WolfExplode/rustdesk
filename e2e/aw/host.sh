#!/bin/bash
# Starts the wheel-logging X11 host in a container on this runner: 127.0.0.1:31218 here,
# 10.0.2.2:31218 from the emulator. Usage: host.sh <deb>
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
shared=$RUNNER_TEMP/shared
mkdir -p "$shared"
# Throwaway password: the host listens on this runner's loopback only.
echo e2eAndroidWheel7 > "$shared/hostpw"
cp "$here/host-init.sh" "$here/wheellog.py" "$shared/"
touch "$shared/wheel.log"; chmod 666 "$shared/wheel.log"; chmod 644 "$shared"/*.sh "$shared"/*.py "$shared/hostpw"; chmod 777 "$shared"
cp "$1" "$shared/host.deb"; chmod 644 "$shared/host.deb"
docker build -q -t e2ehost -f "$here/Containerfile" "$here" >/dev/null
docker run -d --name host --shm-size=1g -p 127.0.0.1:31218:31218 -v "$shared:/shared" e2ehost sleep infinity >/dev/null
docker exec host bash -c 'dpkg-deb -x /shared/host.deb / && ln -sf /usr/share/rustdesk/rustdesk /usr/bin/rustdesk'
docker exec -u ubuntu host bash /shared/host-init.sh
sleep 3
ss -ltn | grep ':31218 '
