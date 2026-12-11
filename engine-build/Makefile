SCRIPTS := $(CURDIR)/scripts
DESTDIR ?= $(CURDIR)/build/out

.NOTPARALLEL:

.PHONY: deps hostlibs vulkan wine graphics fex compatdb winetricks package package-arm64 sources install install-sources build-tools wine-release dxmt-release clean

deps:
	$(SCRIPTS)/deps.sh

hostlibs:
	$(SCRIPTS)/hostlibs.sh

vulkan:
	$(SCRIPTS)/vulkan.sh

wine: hostlibs
	$(SCRIPTS)/wine.sh

graphics: wine
	$(SCRIPTS)/graphics.sh

compatdb: wine
	$(SCRIPTS)/compatdb.sh

winetricks: wine
	$(SCRIPTS)/winetricks.sh

package: graphics compatdb winetricks
	$(SCRIPTS)/package.sh

fex: wine
	$(SCRIPTS)/fex.sh

package-arm64: vulkan graphics fex compatdb winetricks
	$(SCRIPTS)/package.sh

build-tools:
	$(SCRIPTS)/build-tools.sh

wine-release: wine
	$(SCRIPTS)/release.sh wine

dxmt-release: graphics
	$(SCRIPTS)/release.sh dxmt

sources:
	$(SCRIPTS)/sources.sh

install:
	mkdir -p "$(DESTDIR)"
	cp build/dist/tannin-engine-*.tar.xz "$(DESTDIR)/"

install-sources:
	mkdir -p "$(DESTDIR)"
	cp build/sources/*.tar.* build/sources/SOURCES.md "$(DESTDIR)/"

clean:
	rm -rf build
