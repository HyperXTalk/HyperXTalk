#!/bin/bash
# Check a HyperXTalk .rpm the way a user gets it. Run as root in a clean
# container of an RPM distribution (Fedora, or another with dnf):
#
#   packaging/linux/check-rpm.sh path/to/hyperxtalk-<version>-1.<arch>.rpm [VIDEO]
#
#   1. dnf installs it, so what it requires must exist in the distribution.
#   2. Its programs and libraries are checked with ldd for a missing library.
#   3. The bundled libvosk loads and opens the bundled model.
#   4. The IDE opens, on a virtual display.
#   5. A player plays VIDEO (default: testdata/h264-4s.mp4), in the IDE's
#      engine and in a standalone laid out the way the standalone builder
#      does it, each with its own VLC and FFmpeg rather than the system's.
#
# The .deb's checks are check-deb.sh and check-standalone-player.sh.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
RPM="$(realpath "$1")"
VIDEO="$(realpath "${2:-$SCRIPT_DIR/testdata/h264-4s.mp4}")"
PREFIX=/opt/hyperxtalk
case "$(uname -m)" in
    x86_64)  RUNTIME_ARCH="x86-64" ;;
    aarch64) RUNTIME_ARCH="arm64" ;;
    *)       RUNTIME_ARCH="$(uname -m)" ;;
esac
RT="$PREFIX/Runtime/Linux/$RUNTIME_ARCH"
WORK="$(mktemp -d)"
fail() { echo "::error::$*"; exit 1; }

echo "::group::Install $RPM"
dnf install -y "$RPM"
rpm -V hyperxtalk || fail "the installed files differ from the package's"
echo "::endgroup::"

echo "::group::Check the installed libraries"
# Of the VLC plugins, only FFmpeg's decoder and file reader, which most files
# need: VLC skips a plugin whose library is missing. The database drivers'
# client libraries are only recommended.
status=0
while IFS= read -r -d '' f; do
    [ -f "$f" ] || { echo "::error::$f is not in the package"; status=1; continue; }
    head -c 4 "$f" | grep -q 'ELF' || continue
    missing="$(ldd "$f" 2>/dev/null | grep 'not found' || true)"
    [ -z "$missing" ] || { echo "::error::$f: $(echo $missing)"; status=1; }
done < <(find "$PREFIX" \( -path "$PREFIX/Runtime" -o -path "$PREFIX/vlc-plugins" -o -path "$PREFIX/lib" \
              -o -name 'Database Drivers' -o -name '*-linux' ! -name "$(uname -m)-linux" \) -prune \
              -o -type f \( -perm -u+x -o -name '*.so' \) -print0
         printf '%s\0' "$PREFIX/vlc-plugins/plugins/codec/libavcodec_plugin.so" \
                       "$PREFIX/vlc-plugins/plugins/demux/libavformat_plugin.so")
[ "$status" = 0 ] || exit 1
echo "No missing libraries."
echo "::endgroup::"

echo "::group::Speech recognition (libvosk and its model)"
dnf install -y python3
python3 - <<PY
import ctypes
lib = ctypes.CDLL('$PREFIX/lib/libvosk.so')
lib.vosk_set_log_level(-1)
lib.vosk_model_new.restype = ctypes.c_void_p
model = lib.vosk_model_new(b'$PREFIX/vosk-model')
if not model:
    raise SystemExit('::error::libvosk could not open $PREFIX/vosk-model')
lib.vosk_model_free(ctypes.c_void_p(model))
print('libvosk loaded and opened the bundled model')
PY
echo "::endgroup::"

dnf install -y xorg-x11-server-Xvfb xwininfo >/dev/null
Xvfb :99 -screen 0 1280x1024x24 >/dev/null 2>&1 &
XVFB=$!
trap 'kill $XVFB 2>/dev/null || true; rm -rf "$WORK"' EXIT
export DISPLAY=:99
sleep 2

# check_player ends the program once it has read "done".
cat > "$WORK/player.livecodescript" <<'LCS'
script "PlayerCheck"
on startup
   tryPlayerCheck
end startup

command tryPlayerCheck
   try
      runPlayerCheck
   catch tError
      write "error: " & tError & return to stdout
   end try
   write "done" & return to stdout
   wait 60 seconds with messages
end tryPlayerCheck

command runPlayerCheck
   write "started: " & the version & " " & the platform & " " & the processor & return to stdout
   create stack "PlayerCheckWindow"
   set the rect of stack "PlayerCheckWindow" to 100,100,420,340
   open stack "PlayerCheckWindow"
   create player "Video" in card 1 of stack "PlayerCheckWindow"
   set the rect of player "Video" of card 1 of stack "PlayerCheckWindow" to 0,0,160,120
   set the filename of player "Video" of card 1 of stack "PlayerCheckWindow" to $HXT_TEST_MEDIA
   start player "Video" of card 1 of stack "PlayerCheckWindow"
   repeat 32 times
      wait 250 milliseconds with messages
      if the currentTime of player "Video" of card 1 of stack "PlayerCheckWindow" > 500 then exit repeat
   end repeat
   write "duration=" & the duration of player "Video" of card 1 of stack "PlayerCheckWindow" & return to stdout
   write "currentTime=" & the currentTime of player "Video" of card 1 of stack "PlayerCheckWindow" & return to stdout
   write "maps:" & return & shell("cat /proc/" & the processID & "/maps") & return to stdout
end runPlayerCheck
LCS

# check_player NAME ENGINE HOME: ENGINE plays VIDEO, with the VLC in HOME.
check_player() {
    local name="$1" engine="$2" home="$3" out="$WORK/out" loaded outside want pid
    echo "::group::$name"
    rm -f /tmp/vlc-debug.log
    HXT_TEST_MEDIA="$VIDEO" timeout -k 5 120 "$engine" "$WORK/player.livecodescript" >"$out" 2>"$WORK/err" &
    pid=$!
    while kill -0 "$pid" 2>/dev/null && ! grep -q '^done' "$out"; do sleep 1; done
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
    sed '/^maps:/,$d' "$out"
    problem=""
    loaded="$(sed -n '/^maps:/,$p' "$out" | awk '{print $6}' |
              grep -E '/(libvlc|libvlccore|libav[a-z]*|libsw[a-z]*)\.so|_plugin\.so$' | sort -u || true)"
    outside="$(printf '%s\n' "$loaded" | grep -v "^$home/" | grep -v '^$' || true)"
    grep -q '^started: ' "$out" || problem="did not run the script"
    grep -q '^done' "$out" || problem="${problem:-did not finish the script}"
    grep -Eq '^duration=[1-9]' "$out" && grep -Eq '^currentTime=[1-9]' "$out" || problem="${problem:-the video did not play}"
    for want in lib/libvlc.so.5 vlc-plugins/plugins/codec/libavcodec_plugin.so \
                vlc-plugins/plugins/video_output/libxcb_window_plugin.so; do
        grep -Fqx "$home/$want" <<< "$loaded" || problem="${problem:-$want was not loaded}"
    done
    [ -z "$outside" ] || problem="${problem:-loaded from outside $home: $(echo $outside)}"
    if [ -n "$problem" ]; then
        tail -80 "$WORK/err"
        [ ! -f /tmp/vlc-debug.log ] || tail -150 /tmp/vlc-debug.log
        fail "$name: $problem"
    fi
    echo "$name: played, with $(wc -l <<< "$loaded") VLC/FFmpeg files, all its own"
    echo "::endgroup::"
}

echo "::group::The IDE opens"
hyperxtalk >"$WORK/out" 2>"$WORK/err" &
IDE=$!
opened=0
for _ in $(seq 60); do
    # Its menu bar's title is "HyperXTalk (<version>)".
    if xwininfo -root -tree | grep -q '"HyperXTalk ([0-9]'; then opened=1; break; fi
    kill -0 "$IDE" 2>/dev/null || break
    sleep 1
done
kill "$IDE" 2>/dev/null || true
wait "$IDE" 2>/dev/null || true
[ "$opened" = 1 ] || { tail -40 "$WORK/err"; fail "the IDE's menu bar didn't appear"; }
echo "The IDE's menu bar appeared."
echo "::endgroup::"

# The IDE's engine runs Toolset/home.livecodescript whatever it is given, so
# the check script takes that file's place for a moment.
HOME_STACK="$PREFIX/Toolset/home.livecodescript"
cp -p "$HOME_STACK" "$WORK/home.livecodescript"
cat "$WORK/player.livecodescript" > "$HOME_STACK"
trap 'cp -p "$WORK/home.livecodescript" "$HOME_STACK"; kill $XVFB 2>/dev/null || true; rm -rf "$WORK"' EXIT
check_player "The IDE's player" /usr/bin/hyperxtalk "$PREFIX"
cp -p "$WORK/home.livecodescript" "$HOME_STACK"

APP="$WORK/Standalone"
mkdir -p "$APP/lib" "$APP/vlc-plugins/plugins"
cp "$RT/Standalone" "$APP/App"
cp -a "$RT/vlc/lib/." "$RT/vlc/plugin-lib/." "$APP/lib/"
cp -a "$RT/vlc/plugins/." "$APP/vlc-plugins/plugins/"
"$PREFIX/patchelf" --set-rpath '$ORIGIN/lib' "$APP/App"
check_player "A standalone's player" "$APP/App" "$APP"

echo "The .rpm installs and works."
