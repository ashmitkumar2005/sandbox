#!/bin/bash
# Sandbox Clipboard Sync - Part of the Sandbox Project
# Syncs text from sandbox selection to host.

# Defaults if not provided in environment
XEPHYR_DISPLAY="${XEPHYR_DISPLAY:-:99}"
HOST_DISPLAY="${HOST_DISPLAY:-:0}"
HOST_WAYLAND="${HOST_WAYLAND:-$WAYLAND_DISPLAY}"

XCLIP=$(command -v xclip)
WLCOPY=$(command -v wl-copy)

if [ -z "$XCLIP" ]; then
    echo "Error: xclip is not installed."
    exit 1
fi

get_selection() {
    local disp="$1"
    local sel="$2"
    timeout 2 $XCLIP -display "$disp" -selection "$sel" -o 2>/dev/null
}

echo "Syncing from Sandbox ($XEPHYR_DISPLAY) to Host..."

# 1. Try sandbox PRIMARY
text=$(get_selection "$XEPHYR_DISPLAY" "primary")

# 2. Try sandbox CLIPBOARD
if [ -z "$text" ]; then
    echo "Primary empty, trying clipboard..."
    text=$(get_selection "$XEPHYR_DISPLAY" "clipboard")
fi

if [ -z "$text" ]; then
    echo "No text found to sync."
    exit 0
fi

# 3. Sync to host
if [ -n "$HOST_WAYLAND" ] && [ -n "$WLCOPY" ]; then
    echo -n "$text" | WAYLAND_DISPLAY="$HOST_WAYLAND" $WLCOPY --primary
    echo -n "$text" | WAYLAND_DISPLAY="$HOST_WAYLAND" $WLCOPY
else
    echo -n "$text" | DISPLAY="${HOST_DISPLAY}" $XCLIP -i -selection primary
    echo -n "$text" | DISPLAY="${HOST_DISPLAY}" $XCLIP -i -selection clipboard
fi

echo "Sync completed."
