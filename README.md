# Sandbox Tool

A lightweight utility to run AppImages and DEB packages in an isolated, spoofed Ubuntu 24.04 environment using `bubblewrap` and `Xephyr`.

## Features

- **Isolation**: Filesystem isolation with `bwrap` and graphical isolation with `Xephyr`.
- **OS Spoofing**: Spoofs Ubuntu 24.04 `os-release` and `lsb_release` content.
- **Support**: Runs `.AppImage` and `.deb` files out of the box.
- **Stability**: Forces software rendering (`LIBGL_ALWAYS_SOFTWARE=1`) to avoid GPU crashes in nested X servers.
- **Clipboard Sync**: On-demand clipboard synchronization from sandbox to host.

## Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/ashmitkumar2005/sandbox.git
   cd sandbox
   ```

2. Run the installer:
   ```bash
   chmod +x install.sh
   ./install.sh
   ```

3. Ensure `~/.local/bin` is in your `PATH`.

## Usage

### Launching an App
```bash
sandbox-launch /path/to/your/app.AppImage
# OR
sandbox-launch /path/to/your/package.deb
```

### Clipboard Synchronization
The tool includes a manual sync script. Bind a system hotkey (e.g., `Ctrl+Alt+C`) to:
```bash
sandbox-sync-clip
```
This will copy the current selection in the sandbox to your host's clipboard.

## Dependencies
- `bubblewrap`
- `Xephyr` (xserver-xephyr)
- `openbox`
- `xclip`
- `wmctrl`
- `x11-xserver-utils` (for xrandr)
- `dpkg` (for dpkg-deb)
