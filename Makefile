PACKAGE := eda-tools-opensource
VERSION := $(shell tr -d '[:space:]' < VERSION)
UNAME_S := $(shell uname -s)
UNAME_M := $(shell uname -m)

ifeq ($(UNAME_S),Darwin)
  ifeq ($(UNAME_M),arm64)
    DEFAULT_PREFIX := /opt/homebrew
  else
    DEFAULT_PREFIX := /usr/local
  endif
else
  DEFAULT_PREFIX := /usr/local
endif

PREFIX  ?= $(DEFAULT_PREFIX)
BINDIR  := $(PREFIX)/bin
DATADIR := $(PREFIX)/share/$(PACKAGE)
DISTDIR := dist
ARCHIVE := $(DISTDIR)/$(PACKAGE)-$(VERSION).tar.gz
SHAFILE := $(ARCHIVE).sha256

SCRIPTS   := openlaneinstall.sh pdk.sh install_digital.sh verify.sh
LIB_FILES := lib/common.sh
PKG_FILES := eda-tools $(SCRIPTS) $(LIB_FILES) VERSION LICENSE README.md CHANGELOG.md Makefile

.PHONY: all help test verify install uninstall dist clean

all: help

help:
	@echo "$(PACKAGE) v$(VERSION)"
	@echo ""
	@echo "Targets:"
	@echo "  make test       Validate shell syntax, helper guards, and CLI entrypoint"
	@echo "  make verify     Check installed EDA tools on this system"
	@echo "  make install    Install eda-tools CLI and modules to PREFIX=$(PREFIX)"
	@echo "  make uninstall  Remove installed files from PREFIX=$(PREFIX)"
	@echo "  make dist       Build release tarball and SHA256 checksum in $(DISTDIR)/"
	@echo "  make clean      Remove $(DISTDIR)/"

test:
	@echo "[TEST] Checking shell syntax..."
	bash -n eda-tools $(SCRIPTS) $(LIB_FILES)
	@echo "[TEST] Checking CLI commands..."
	./eda-tools --version
	./eda-tools --help >/dev/null
	./eda-tools path >/dev/null
	@echo "[TEST] All checks passed."

verify:
	./eda-tools verify

install:
	@echo "[INFO] Installing $(PACKAGE) v$(VERSION) to $(PREFIX)..."
	install -d "$(DESTDIR)$(BINDIR)" "$(DESTDIR)$(DATADIR)" "$(DESTDIR)$(DATADIR)/lib"
	install -m 0755 eda-tools "$(DESTDIR)$(BINDIR)/eda-tools"
	install -m 0755 $(SCRIPTS) "$(DESTDIR)$(DATADIR)/"
	install -m 0644 $(LIB_FILES) "$(DESTDIR)$(DATADIR)/lib/"
	install -m 0644 VERSION LICENSE README.md CHANGELOG.md "$(DESTDIR)$(DATADIR)/"
	@echo "[OK] Installed: $(DESTDIR)$(BINDIR)/eda-tools"

uninstall:
	@echo "[INFO] Removing $(PACKAGE) from $(PREFIX)..."
	rm -f "$(DESTDIR)$(BINDIR)/eda-tools"
	rm -rf "$(DESTDIR)$(DATADIR)"
	@echo "[OK] Uninstalled."

dist:
	@echo "[DIST] Packaging $(PACKAGE) v$(VERSION)..."
	rm -rf "$(DISTDIR)"
	mkdir -p "$(DISTDIR)"
	tar -czf "$(ARCHIVE)" \
		-s ',^,$(PACKAGE)-$(VERSION)/,' \
		$(PKG_FILES) 2>/dev/null || \
	tar -czf "$(ARCHIVE)" \
		--transform='s,^,$(PACKAGE)-$(VERSION)/,' \
		$(PKG_FILES)
	cd "$(DISTDIR)" && if command -v sha256sum >/dev/null 2>&1; then \
		sha256sum "$(PACKAGE)-$(VERSION).tar.gz" > "$(PACKAGE)-$(VERSION).tar.gz.sha256"; \
	else \
		shasum -a 256 "$(PACKAGE)-$(VERSION).tar.gz" > "$(PACKAGE)-$(VERSION).tar.gz.sha256"; \
	fi
	@echo "[OK] Created $(ARCHIVE)"
	@cat "$(SHAFILE)"

clean:
	rm -rf "$(DISTDIR)"
