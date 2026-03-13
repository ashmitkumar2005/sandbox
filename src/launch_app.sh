#!/bin/bash
# Sandbox Launch Tool - Part of the Sandbox Project
# Uses bubblewrap and Xephyr to run apps in a spoofed Ubuntu environment.

# Get the directory where the script is located
SRC_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
BASE_DIR="$( dirname "$SRC_DIR" )"
SHARE_DIR="$BASE_DIR/share"

# 1. Target Detection
TARGET_FILE="$1"
if [ -z "$TARGET_FILE" ]; then
    # Look for common binary formats in the current directory if no argument provided
    TARGET_FILE=$(find . -maxdepth 1 -name "*.AppImage" -o -name "*.deb" | head -n 1)
fi

if [ ! -f "$TARGET_FILE" ]; then
    echo "Usage: sandbox-launch <path-to-appimage-or-deb>"
    echo "Error: Path not found or file not specified."
    exit 1
fi

# Convert to absolute path to prevent issues after cd /tmp
TARGET_FILE=$(realpath "$TARGET_FILE")

echo "Target File: $TARGET_FILE"

# Dependencies Check
for cmd in bwrap Xephyr openbox xclip wmctrl dpkg-deb; do
    if ! command -v $cmd &> /dev/null; then
        echo "Error: $cmd is not installed. Run install.sh to fix dependencies."
        exit 1
    fi
done

# Cleanup old leftover locks (safely)
# No longer using killall Xephyr to allow multiple sessions

# 1.1 Find an available X display starting from :100
XEPHYR_DISPLAY=""
for i in {100..200}; do
    if ! [ -e "/tmp/.X${i}-lock" ] && ! xset -display ":${i}" q &>/dev/null; then
        XEPHYR_DISPLAY=":${i}"
        break
    fi
done

if [ -z "$XEPHYR_DISPLAY" ]; then
    echo "Error: No available X displays found."
    exit 1
fi

# 1.2 Create unique session directories
SESSION_ID=$(date +%s%N)
EXTRACT_DIR="/tmp/sandbox_ext_${SESSION_ID}"
SESSION_HOME="/tmp/sandbox_home_${SESSION_ID}"
mkdir -p "$EXTRACT_DIR" "$SESSION_HOME"

# Set environment for clipboard_sync.sh
export XEPHYR_DISPLAY
export HOST_DISPLAY="$DISPLAY"
export HOST_WAYLAND="$WAYLAND_DISPLAY"

# Start Xephyr
RESOLUTION=$(xrandr --current | grep '*' | awk '{print $1}' | head -n 1)
[ -z "$RESOLUTION" ] && RESOLUTION="1920x1080"

echo "Starting Xephyr on $XEPHYR_DISPLAY ($RESOLUTION) - Session $SESSION_ID"
Xephyr -br -ac -noreset -fullscreen -screen "$RESOLUTION" -title "Sandbox $XEPHYR_DISPLAY" "$XEPHYR_DISPLAY" &
XEPHYR_PID=$!

# Trap cleanup
trap "kill $XEPHYR_PID 2>/dev/null; rm -rf '$EXTRACT_DIR' '$SESSION_HOME'" EXIT

# Wait for Xephyr and try to force fullscreen/undecorated on host
sleep 1
(
    for i in {1..10}; do
        if wmctrl -r "Sandbox $XEPHYR_DISPLAY" -b add,fullscreen,undecorated 2>/dev/null; then
            break
        fi
        sleep 0.5
    done
) &

sleep 2
DISPLAY="$XEPHYR_DISPLAY" openbox &

# 2. Extraction Logic
# (Already handled by unique EXTRACT_DIR above)

if [[ "$TARGET_FILE" == *.AppImage ]]; then
    echo "Extracting AppImage..."
    cd /tmp
    "$TARGET_FILE" --appimage-extract > /dev/null
    mv squashfs-root/* "$EXTRACT_DIR/"
    rm -rf squashfs-root
    ENTRY_POINT="/tmp/app-extracted/AppRun"
elif [[ "$TARGET_FILE" == *.deb ]]; then
    echo "Extracting DEB package..."
    dpkg-deb -x "$TARGET_FILE" "$EXTRACT_DIR"
    
    # Target detection for DEBs
    BINARY=$(find "$EXTRACT_DIR/usr/bin" -type f -executable 2>/dev/null | head -n 1)
    if [ -z "$BINARY" ]; then
        BINARY=$(find "$EXTRACT_DIR/opt" -maxdepth 3 -type f -executable ! -name "*.so" ! -name "chrome-sandbox" ! -name "lib*" ! -name "*.bin" 2>/dev/null | head -n 1)
    fi
    
    if [ -z "$BINARY" ]; then
        echo "Error: Could not find a suitable executable in the DEB package."
        exit 1
    fi
    
    REL_PATH=$(realpath --relative-to="$EXTRACT_DIR" "$BINARY")
    ENTRY_POINT="/tmp/app-extracted/$REL_PATH"
else
    echo "Error: Unsupported file type. Use .AppImage or .deb"
    exit 1
fi

echo "Entry point: $ENTRY_POINT"

# 3. Launch via bwrap
echo "Launching in isolated sandbox session..."
bwrap \
    --unshare-pid \
    --ro-bind / / \
    --dev /dev \
    --proc /proc \
    --bind /sys /sys \
    --bind /tmp /tmp \
    --bind /run /run \
    --bind /var /var \
    --bind /dev/dri /dev/dri \
    --bind /dev/shm /dev/shm \
    --bind "$SESSION_HOME" "$HOME" \
    --bind "$EXTRACT_DIR" /tmp/app-extracted \
    --ro-bind "$SHARE_DIR/fake_os_release" /etc/os-release \
    --ro-bind "$SHARE_DIR/fake_lsb_release" /etc/lsb-release \
    --ro-bind "$SHARE_DIR/lsb_release" /usr/bin/lsb_release \
    --unsetenv WAYLAND_DISPLAY \
    --setenv DISPLAY "$XEPHYR_DISPLAY" \
    --setenv APPDIR "/tmp/app-extracted" \
    --setenv APPIMAGE_RUNTIME_YES "1" \
    --setenv LIBGL_ALWAYS_SOFTWARE "1" \
    --setenv XDG_CONFIG_HOME "$HOME/.config" \
    --setenv XDG_DATA_HOME "$HOME/.local/share" \
    --setenv XDG_CACHE_HOME "$HOME/.cache" \
    "$ENTRY_POINT" --no-sandbox $ARGS

echo "Sandbox session $SESSION_ID ended."
wait $XEPHYR_PID
