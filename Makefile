PREFIX ?= /usr
INSTALL_DIR = $(PREFIX)/share/rivox
BIN_DIR = $(PREFIX)/bin

.PHONY: all install uninstall clean check-deps

all: install

check-deps:
	@echo "Checking dependencies..."
	@for cmd in bwrap Xephyr openbox xclip wmctrl dpkg-deb xrandr; do \
		if ! command -v $$cmd >/dev/null 2>&1; then \
			echo "  Missing: $$cmd"; \
		fi; \
	done

install:
	@echo "Installing rivox to $(PREFIX)..."
	install -d $(DESTDIR)$(INSTALL_DIR)/src
	install -d $(DESTDIR)$(INSTALL_DIR)/share
	install -m 755 src/launch_app.sh $(DESTDIR)$(INSTALL_DIR)/src/
	install -m 755 src/clipboard_sync.sh $(DESTDIR)$(INSTALL_DIR)/src/
	install -m 644 share/fake_os_release $(DESTDIR)$(INSTALL_DIR)/share/
	install -m 644 share/fake_lsb_release $(DESTDIR)$(INSTALL_DIR)/share/
	install -m 755 share/lsb_release $(DESTDIR)$(INSTALL_DIR)/share/
	install -d $(DESTDIR)$(BIN_DIR)
	ln -sf $(INSTALL_DIR)/src/launch_app.sh $(DESTDIR)$(BIN_DIR)/rivox
	ln -sf $(INSTALL_DIR)/src/clipboard_sync.sh $(DESTDIR)$(BIN_DIR)/rivox-sync-clip
	@echo ""
	@echo "Installed successfully."

uninstall:
	@echo "Removing rivox..."
	rm -f $(DESTDIR)$(BIN_DIR)/rivox
	rm -f $(DESTDIR)$(BIN_DIR)/rivox-sync-clip
	rm -rf $(DESTDIR)$(INSTALL_DIR)
	@echo "Uninstalled."

clean:
	rm -rf /tmp/rivox_ext_* /tmp/rivox_home_*
