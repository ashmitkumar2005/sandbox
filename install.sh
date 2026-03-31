#!/bin/bash
# Rivox Installation Script
# Handles dependency installation, then delegates to Makefile.

set -e

INSTALL_DIR="$HOME/.local/share/rivox"
BIN_DIR="$HOME/.local/bin"

echo "--- Rivox Installer ---"

# 1. Dependency Check & Install
DEPS=(bubblewrap xserver-xephyr openbox xclip wmctrl x11-xserver-utils dpkg)
MISSING=()

for dep in "${DEPS[@]}"; do
    if ! dpkg -l | grep -q "^ii  $dep " && ! command -v "$dep" &> /dev/null; then
        MISSING+=("$dep")
    fi
done

if [ ${#MISSING[@]} -gt 0 ]; then
    echo "Missing dependencies: ${MISSING[*]}"
    if command -v apt-get &> /dev/null; then
        echo "Attempting to install dependencies..."
        sudo apt-get update && sudo apt-get install -y "${MISSING[@]}"
    else
        echo "Please install the missing dependencies manually and run this script again."
        exit 1
    fi
else
    echo "All dependencies satisfied."
fi

# 2. Run Makefile install
echo ""
if command -v make &> /dev/null; then
    make install PREFIX="$HOME/.local" DESTDIR=""
else
    # Fallback: manual install
    echo "make not found, using manual install..."
    mkdir -p "$INSTALL_DIR/src" "$INSTALL_DIR/share" "$BIN_DIR"
    cp src/launch_app.sh src/clipboard_sync.sh "$INSTALL_DIR/src/"
    cp share/fake_os_release share/fake_lsb_release share/lsb_release "$INSTALL_DIR/share/"
    chmod +x "$INSTALL_DIR/src/"*.sh "$INSTALL_DIR/share/lsb_release"
    ln -sf "$INSTALL_DIR/src/launch_app.sh" "$BIN_DIR/rivox"
    ln -sf "$INSTALL_DIR/src/clipboard_sync.sh" "$BIN_DIR/rivox-sync-clip"
    echo "Installed manually to $INSTALL_DIR"
fi

echo ""
echo "Installation complete!"
echo "Make sure $BIN_DIR is in your PATH."
echo "You can now run:"
echo "  rivox <path-to-app>"
echo "  rivox-sync-clip (bind this to a hotkey!)"
