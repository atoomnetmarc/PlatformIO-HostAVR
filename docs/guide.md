# PlatformIO-HostAVR guide

## How it works

PlatformIO finds the compiler in three steps:

| Step | File                                               | Action                                                                                           |
| ---- | -------------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| 1    | `~/.platformio/platforms/atmelavr/platform.json`   | Declares the package `toolchain-atmelavr` of type `toolchain`                                    |
| 2    | `~/.platformio/platforms/atmelavr/builder/main.py` | Sets `CC="avr-gcc"`, `AS="avr-as"`, `OBJCOPY="avr-objcopy"`, `AR`, `RANLIB`, `SIZETOOL` and more |
| 3    | `platformio/builder/tools/pioplatform.py`          | Puts `<pkg>/bin` of each `toolchain` package at the front of `$PATH`                             |

Step 3 only looks at the directory, not at the binaries. A directory with the correct layout and symlinks to the host tools is sufficient.

## Requirements

You need a complete host AVR toolchain. Install it with the package manager of your distribution:

- Arch: `pacman -S avr-gcc avr-libc avr-binutils`
- Debian/Ubuntu: `apt install gcc-avr avr-libc binutils-avr`
- Fedora: `dnf install avr-gcc avr-libc avr-binutils`

The toolchain contains these files:

```
/usr/bin/avr-gcc avr-g++ avr-as avr-ld avr-ar avr-ranlib
/usr/bin/avr-objcopy avr-size avr-nm avr-objdump avr-readelf
/usr/bin/avr-gcc-ar avr-gcc-ranlib # used by PlatformIO
/usr/avr/include/...               # avr-libc headers (Debian/Ubuntu: /usr/lib/avr)
/usr/avr/lib/...                   # avr-libc libraries (libc.a, crt*.o)
/usr/lib/gcc/avr/<version>/...     # gcc internals: cc1, libgcc.a, device-specs
```

Check the installation:

```sh
avr-gcc --version
avr-gcc -mmcu=atmega1284p -print-file-name=libc.a
avr-gcc -mmcu=atmega1284p -print-file-name=crtatmega1284p.o
```

The installation is complete when the last two commands print a path that exists.

## Usage

Run [`make-host-toolchain.sh`](../make-host-toolchain.sh) to create the shim package:

```sh
./make-host-toolchain.sh
HOST_TOOLCHAIN=/some/dir ./make-host-toolchain.sh
```

The default location is `$HOME/.local/share/platformio-hostavr`. The script creates this layout:

```
platformio-hostavr/
|-- package.json
`-- bin/
    |-- avr-gcc -> /usr/bin/avr-gcc
    |-- avr-g++ -> /usr/bin/avr-g++
    `-- ...
```

The `bin/` symlinks are sufficient. avr-gcc resolves the symlink to its real location and finds cc1, libgcc and avr-libc relative to that location. The location of avr-libc differs per distribution, for example `/usr/avr` on Arch and `/usr/lib/avr` on Debian/Ubuntu.

PlatformIO requires `package.json`. Without it, PlatformIO installs the symlink as a package without metadata, does not classify it as `toolchain` and does not put it on `$PATH`. The `name` must be `toolchain-atmelavr`, identical to the package name in `platform.json`.

Add `platform_packages` to an env in `platformio.ini`:

```ini
[env:atmega1284p_hostgcc]
platform          = atmelavr
board             = ATmega1284P
platform_packages =
  toolchain-atmelavr@symlink://${sysenv.HOME}/.local/share/platformio-hostavr
```

`symlink://` accepts an absolute path or a relative path such as `symlink://../path`. Put the line in a shared section to build all envs that extend it with the host toolchain.

Build and check which compiler PlatformIO uses:

```sh
pio run -e atmega1284p_hostgcc -v
strings .pio/build/atmega1284p_hostgcc/firmware.elf | grep "GCC:"
# GCC: (GNU) 16.2.0
```

The [`example-project`](../example-project/src/main.c) blinks an LED on PB5 of an ATmega328P with the host toolchain.

PlatformIO registers the symlink as `~/.platformio/packages/toolchain-atmelavr.pio-link`, a JSON file with the URI. When you remove the shim directory, also remove this file. Otherwise PlatformIO points to a directory that does not exist.

## Alternative: `pre:` extra script

A `pre:` script replaces the tools without a shim directory. PlatformIO runs `pre:` scripts before the platform build script:

```python
# host_toolchain.py
Import("env")
env.Replace(
    CC="/usr/bin/avr-gcc",
    CXX="/usr/bin/avr-g++",
    AS="/usr/bin/avr-as",
    AR="/usr/bin/avr-gcc-ar",
    RANLIB="/usr/bin/avr-gcc-ranlib",
    OBJCOPY="/usr/bin/avr-objcopy",
    SIZETOOL="/usr/bin/avr-size",
)
```

```ini
extra_scripts =
  pre:host_toolchain.py
```

This script must name every tool, including `GDB`, `OBJDUMP`, `NM` and `STRIP`. A missing tool makes PlatformIO use the 7.3.0 toolchain or makes the build fail. The `platform_packages` method is more robust.

## Notes

- **Warnings**: a newer GCC can give warnings that 7.3.0 does not give. With `-Werror` the build fails. Build one env at a time to find regressions.
- **Size**: GCC 16 optimizes differently from 7.3.0. Flash and RAM usage can change. Compare the size output of `pio run` before and after.
- **Device specs**: the `specs-*` files in `/usr/lib/gcc/avr/<version>/device-specs` set the memory layout and crt files per MCU. Without them, linking fails with "cannot find crt<device>.o".
- **Upgrades**: after a GCC upgrade on the host, run `make-host-toolchain.sh` again to update the version in `package.json` and to link new tools.
