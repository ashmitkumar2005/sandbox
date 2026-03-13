#!/bin/bash
# Script to sync sandbox selection to host PRIMARY (middle-click) and CLIPBOARD on-demand
exec > /tmp/clipboard_sync.log 2>&1
echo "Clipboard sync triggered at $(date)"

# Export paths and info
XCLIP=$(command -v xclip)
WLCOPY=$(command -v wl-copy)

# Defaults if not provided in environment
HOST_DISPLAY="${HOST_DISPLAY:-:0}"
HOST_WAYLAND="${HOST_WAYLAND:-$WAYLAND_DISPLAY}"

# Function to get selection with fallbacks
get_selection() {
    local disp="$1"
    local sel="$2"
    timeout 1 $XCLIP -display "$disp" -selection "$sel" -o 2>/dev/null
}

# If XEPHYR_DISPLAY is not set or is the old default, try to find an active one with a selection
if [[ -z "$XEPHYR_DISPLAY" || "$XEPHYR_DISPLAY" == ":99" ]]; then
    # Reset it so we search
    XEPHYR_DISPLAY=""
    echo "Searching for active sandbox displays..."
    for i in {100..150}; do
        if [ -e "/tmp/.X${i}-lock" ]; then
            candidate=":${i}"
            text=$(get_selection "$candidate" "primary")
            if [ -n "$text" ]; then
                XEPHYR_DISPLAY="$candidate"
                echo "Found active selection on $XEPHYR_DISPLAY"
                break
            fi
            text=$(get_selection "$candidate" "clipboard")
            if [ -n "$text" ]; then
                XEPHYR_DISPLAY="$candidate"
                echo "Found active clipboard on $XEPHYR_DISPLAY"
                break
            fi
        fi
    done
fi

if [ -z "$XEPHYR_DISPLAY" ]; then
    echo "Error: No active sandbox display found with a selection."
    exit 1
fi

echo "Syncing from Sandbox ($XEPHYR_DISPLAY) to Host..."

# 1. Try to get text from sandbox PRIMARY
text=$(get_selection "$XEPHYR_DISPLAY" "primary")

# 2. If PRIMARY is empty, try sandbox CLIPBOARD
if [ -z "$text" ]; then
    echo "Primary empty, trying clipboard..."
    text=$(get_selection "$XEPHYR_DISPLAY" "clipboard")
fi

if [ -z "$text" ]; then
    echo "Error: No text found in sandbox PRIMARY or CLIPBOARD."
    exit 1
fi

echo "Captured text length: ${#text}"

# 3. Sync to host
if [ -n "$HOST_WAYLAND" ] && [ -n "$WLCOPY" ]; then
    echo "Syncing to Wayland (Primary + Clipboard)..."
    echo -n "$text" | WAYLAND_DISPLAY="$HOST_WAYLAND" $WLCOPY --primary
    echo -n "$text" | WAYLAND_DISPLAY="$HOST_WAYLAND" $WLCOPY
else
    echo "Syncing to X11 ${HOST_DISPLAY:-:0} (Primary + Clipboard)..."
    echo -n "$text" | DISPLAY="${HOST_DISPLAY:-:0}" $XCLIP -i -selection primary
    echo -n "$text" | DISPLAY="${HOST_DISPLAY:-:0}" $XCLIP -i -selection clipboard
fi

echo "Sync completed successfully."
