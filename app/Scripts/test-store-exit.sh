#!/bin/bash
set -uo pipefail
cli=${1:-.build/debug/tannin}
home=$(mktemp -d "${TMPDIR:-/tmp}/tannin-store-exit.XXXXXX")
trap 'rm -rf "$home"' EXIT
mkdir -p "$home/tools" "$home/engines/x64-test/engine/bin" "$home/bottles/testbottle/drive_c/Games/testgame"
cat > "$home/tools/legendary" <<'SH'
#!/bin/sh
for a in "$@"; do [ "$a" = launch ] && { echo '{"game_directory": "'"$TESTGAME"'", "game_executable": "game.exe", "working_directory": "", "game_parameters": []}'; exit 0; }; done
echo '[]'
SH
printf '#!/bin/sh\nexit 7\n' > "$home/engines/x64-test/engine/bin/wine"
cp "$home/engines/x64-test/engine/bin/wine" "$home/engines/x64-test/engine/bin/wineserver"
chmod +x "$home/tools/legendary" "$home/engines/x64-test/engine/bin/"*
echo '{"id":"x64-test","displayName":"test","arch":"x86_64","minMacOS":"14.0","components":{}}' > "$home/engines/x64-test/manifest.json"
echo '{"name":"testbottle","engineID":"x64-test","pins":[],"recipes":[]}' > "$home/bottles/testbottle/bottle.json"
status=0
TESTGAME="$home/bottles/testbottle/drive_c/Games/testgame" TANNIN_HOME="$home" "$cli" epic launch testbottle testgame >/dev/null 2>&1 || status=$?
[ "$status" = 7 ] || { echo "FAIL: epic launch exited with $status, the game with 7" >&2; exit 1; }
echo "PASS: epic launch exited with the game's status 7"
mkdir -p "$home/bottles/testbottle/drive_c/Games/testgog"
echo '{"gameId":"1","rootGameId":"1","name":"testgog","playTasks":[{"isPrimary":true,"name":"testgog","path":"game.exe","category":"game","type":"FileTask"}]}' > "$home/bottles/testbottle/drive_c/Games/testgog/goggame-1.info"
: > "$home/bottles/testbottle/drive_c/Games/testgog/game.exe"
status=0
TANNIN_HOME="$home" "$cli" gog launch testbottle 1 --no-comet --no-saves >/dev/null 2>&1 || status=$?
[ "$status" = 7 ] || { echo "FAIL: gog launch exited with $status, the game with 7" >&2; exit 1; }
echo "PASS: gog launch exited with the game's status 7"
