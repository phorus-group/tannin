#!/bin/sh
set -e
cd "$(dirname "$0")"
i686-w64-mingw32-gcc -nostdlib -s -Os -Wl,-e,_start -o game32.exe start.c
x86_64-w64-mingw32-gcc -nostdlib -s -Os -Wl,-e,start -o game64.exe start.c
