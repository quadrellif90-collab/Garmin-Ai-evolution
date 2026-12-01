#!/usr/bin/env bash
# Install the Connect IQ device definitions that the SDK zip does not contain.
#
#   ./scripts/fetch-devices.sh
#   CONNECT_IQ_DEVICES_HOME=/opt/ciq/Devices ./scripts/fetch-devices.sh
#
# The SDK Manager downloads these files from an authenticated endpoint after a developer
# login. For headless machines this script uses a pinned public archive instead, verifies
# its sha256 and extracts it to ~/.Garmin/ConnectIQ/Devices, where monkeyc looks for it.
set -euo pipefail

URL="${CIQ_DEVICES_ARCHIVE_URL:-https://raw.githubusercontent.com/DuckSoft/setup-connectiq-actions/main/devices.tar.gz}"
SHA256="${CIQ_DEVICES_ARCHIVE_SHA256:-329ebb68bf55a07d86cda993a1381b20f7fc786eba059737abbf1d72778d2feb}"
DEST="${CONNECT_IQ_DEVICES_HOME:-${HOME:?HOME must be set}/.Garmin/ConnectIQ/Devices}"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "==> downloading $URL"
curl -fsSL -o "$tmp/devices.tar.gz" "$URL"

echo "==> verifying sha256"
echo "$SHA256  $tmp/devices.tar.gz" | sha256sum -c -

mkdir -p "$DEST"
tar -xzf "$tmp/devices.tar.gz" -C "$DEST"

echo "==> device definitions installed in $DEST"
ls "$DEST" | grep -c . | xargs echo "    devices:"
