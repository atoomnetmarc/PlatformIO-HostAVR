#!/bin/sh
# make-host-toolchain.sh
# Creates a PlatformIO toolchain package that points to the host AVR toolchain.
# See README.md for details.
set -e
GCCVER="$(avr-gcc -dumpversion)"
HOST_TOOLCHAIN="${HOST_TOOLCHAIN:-$HOME/.local/share/platformio-hostavr}"

mkdir -p "$HOST_TOOLCHAIN/bin"
for f in /usr/bin/avr-*; do ln -sf "$f" "$HOST_TOOLCHAIN/bin/"; done

cat > "$HOST_TOOLCHAIN/package.json" <<JSON
{
  "name": "toolchain-atmelavr",
  "version": "$GCCVER-host"
}
JSON

echo "Created shim in $HOST_TOOLCHAIN (avr-gcc $GCCVER)"
echo "Add to platformio.ini:"
echo "  platform_packages ="
echo "    toolchain-atmelavr@symlink://$HOST_TOOLCHAIN"
