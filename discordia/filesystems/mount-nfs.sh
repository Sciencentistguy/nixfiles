#!/usr/bin/env bash
# mount-nfs.sh: Mount or unmount NFS shares (ingest, photos, media)

set -euo pipefail

is_mounted() {
  mount | grep "on /Volumes/$1 " >/dev/null
}

if [ "${1:-}" = "--unmount" ]; then
  echo "Unmounting NFS shares..."
  for name in ingest photos media; do
    if is_mounted "$name"; then
      sudo diskutil unmount "/Volumes/$name"
      echo "Unmounted /Volumes/$name"
    else
      echo "/Volumes/$name was not mounted."
    fi
  done
  exit 0
fi

MODE="local"
if [ "${1:-}" = "--remote" ]; then
  MODE="remote"
fi

if [ "$MODE" = "local" ]; then
  NFS_SERVER_IP="10.0.253.1"
else
  NFS_SERVER_IP=$(tailscale ip -1 shiva)
  if [ -z "$NFS_SERVER_IP" ]; then
    echo "Could not get Tailscale IP for shiva." >&2
    exit 1
  fi
fi

echo "Using NFS server IP: '$NFS_SERVER_IP'"

failed=0
for name in ingest photos media; do
  if is_mounted "$name"; then
    echo "/Volumes/$name is already mounted."
    continue
  fi
  sudo mkdir -p "/Volumes/$name"
  sleep 0.2
  if sudo mount -o resvport,rw,noowners -t nfs "$NFS_SERVER_IP:/storage/$name" "/Volumes/$name"; then
    echo "Mounted /Volumes/$name"
  else
    echo "Failed to mount /Volumes/$name" >&2
    failed=1
  fi
  sleep 0.2
done
exit "$failed"
