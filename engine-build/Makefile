SCRIPTS := $(CURDIR)/scripts
DESTDIR ?= $(CURDIR)/build/out

.PHONY: deps hostlibs wine graphics fex compatdb package package-arm64 sources install install-sources clean

deps:
	$(SCRIPTS)/deps.sh

hostlibs:
	$(SCRIPTS)/hostlibs.sh

wine: hostlibs
	$(SCRIPTS)/wine.sh

graphics: wine
	$(SCRIPTS)/graphics.sh

compatdb: wine
	$(SCRIPTS)/compatdb.sh

package: graphics compatdb
	$(SCRIPTS)/package.sh

fex: wine
	$(SCRIPTS)/fex.sh

package-arm64: fex compatdb
	$(SCRIPTS)/package.sh

sources:
	$(SCRIPTS)/sources.sh

install:
	mkdir -p "$(DESTDIR)"
	cp build/dist/tannin-engine-*.tar.xz "$(DESTDIR)/"

install-sources:
	mkdir -p "$(DESTDIR)"
	cp build/sources/*.tar.xz build/sources/SOURCES.md "$(DESTDIR)/"

clean:
	rm -rf build
