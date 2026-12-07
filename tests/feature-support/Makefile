CC = x86_64-w64-mingw32-clang
CFLAGS = -O2 -Wall -Wextra
LIBS = -ld3d12 -ld3d11 -ldxgi -ldxguid

check-feature-support.exe: check-feature-support.c
	$(CC) $(CFLAGS) -o $@ $< $(LIBS)

clean:
	rm -f check-feature-support.exe
