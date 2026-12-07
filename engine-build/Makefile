SCRIPTS := $(CURDIR)/scripts
DESTDIR ?= $(CURDIR)/build/out

.PHONY: deps wine graphics package install clean

deps:
	$(SCRIPTS)/deps.sh

wine:
	$(SCRIPTS)/wine.sh

graphics: wine
	$(SCRIPTS)/graphics.sh

package: graphics
	$(SCRIPTS)/package.sh

install:
	mkdir -p "$(DESTDIR)"
	cp build/dist/tannin-engine-*.tar.xz "$(DESTDIR)/"

clean:
	rm -rf build
