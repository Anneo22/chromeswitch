#!/bin/sh
# Behaviour check: the built app registers its hotkey and keeps running.
# It exits with status 1 if the hotkey cannot be registered.
set -eu
make build
build/ChromeSwitch.app/Contents/MacOS/ChromeSwitch &
pid=$!
sleep 3
if kill -0 "$pid" 2>/dev/null; then
    kill "$pid"
    echo "ok: ChromeSwitch registered Option+C and is running"
else
    wait "$pid" || true
    echo "fail: ChromeSwitch exited at startup" >&2
    exit 1
fi
