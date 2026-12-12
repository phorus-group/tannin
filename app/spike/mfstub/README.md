# mfstub

Stub of `mfreadwrite.dll` for games that stop at a video.

## Building

```bash
x86_64-w64-mingw32-gcc -shared -O1 -o mfreadwrite.dll mfreadwrite-stub.c -Wl,--kill-at -lole32
```

Put `mfreadwrite.dll` next to the game's executable and set the DLL override `mfreadwrite=n,b`.
