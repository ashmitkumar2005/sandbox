#!/bin/bash
# Sandbox Tool Installation Script

set -e

echo "--- Sandbox Tool Installer ---"

# 1. Dependency Check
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
fi

# 2. Setup Directories
INSTALL_DIR="$HOME/.local/share/sandbox-tool"
BIN_DIR="$HOME/.local/bin"

echo "Installing to $INSTALL_DIR..."
mkdir -p "$INSTALL_DIR"
mkdir -p "$BIN_DIR"

# Copy files
cp -r src share "$INSTALL_DIR/"

# 3. Create Symlinks
echo "Creating symlinks in $BIN_DIR..."
ln -sf "$INSTALL_DIR/src/launch_app.sh" "$BIN_DIR/sandbox-launch"
ln -sf "$INSTALL_DIR/src/clipboard_sync.sh" "$BIN_DIR/sandbox-sync-clip"

chmod +x "$INSTALL_DIR/src/launch_app.sh"
chmod +x "$INSTALL_DIR/src/clipboard_sync.sh"

echo ""
echo "Installation complete!"
echo "Make sure $BIN_DIR is in your PATH."
echo "You can now run:"
echo "  sandbox-launch <path-to-app>"
echo "  sandbox-sync-clip (bind this to a hotkey!)"
