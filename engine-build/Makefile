SCRIPTS := $(CURDIR)/scripts
DESTDIR ?= $(CURDIR)/build/out

.PHONY: deps wine graphics package sources install install-sources clean

deps:
	$(SCRIPTS)/deps.sh

wine:
	$(SCRIPTS)/wine.sh

graphics: wine
	$(SCRIPTS)/graphics.sh

package: graphics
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
