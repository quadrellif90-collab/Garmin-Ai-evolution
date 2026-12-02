#!/usr/bin/env bash
# Build the data field for the Edge family.
#
#   CONNECTIQ_SDK_DIR=~/connectiq-sdk ./scripts/build.sh
#   DEVICES="edge1030plus edge1050" ./scripts/build.sh
#
# Requires monkeyc on the PATH or an SDK directory, and a developer key (never committed).
set -euo pipefail

SDK_DIR="${CONNECTIQ_SDK_DIR:-$HOME/connectiq-sdk}"
KEY="${CIQ_DEVELOPER_KEY:-developer_key.der}"
OUT_DIR="${OUT_DIR:-out}"
DEVICES="${DEVICES:-edge1030 edge1030plus edge1040 edge1050 edge840 edge830 edge540 edge550 edge850 edge530 edgeexplore2}"
TYPECHECK="${TYPECHECK:-1}"

if [[ ! -f "$KEY" ]]; then
    echo "developer key not found: $KEY" >&2
    echo "generate it with:" >&2
    echo "  openssl genrsa -out developer_key.pem 4096" >&2
    echo "  openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt" >&2
    exit 1
fi

if [[ -d "$SDK_DIR/bin" ]]; then
    export PATH="$SDK_DIR/bin:$PATH"
fi

mkdir -p "$OUT_DIR"

for device in $DEVICES; do
    echo "==> building $device"
    if [[ ! -d "$HOME/.Garmin/ConnectIQ/Devices/$device" ]]; then
        echo "ERROR: device definitions for $device are not installed." >&2
        echo "Add a device to the manifest only when the SDK provides its definitions." >&2
        exit 1
    fi
    monkeyc -l "$TYPECHECK" -d "$device" \
            -f datafield/monkey.jungle \
            -o "$OUT_DIR/$device.prg" \
            -y "$KEY"
done

echo "done: $OUT_DIR"
