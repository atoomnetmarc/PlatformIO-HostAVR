![](screenshot-showing-host-avr-toolchain.png)

# PlatformIO-HostAVR

PlatformIO builds AVR firmware with its own avr-gcc 7.3.0. PlatformIO-HostAVR replaces that toolchain with the avr-gcc of your host system, for example 16.x in `/usr/bin`. This is an unofficial personal project, not affiliated with PlatformIO Labs.

## What you get

- A shell script that creates a `toolchain-atmelavr` shim package with symlinks to the host tools. The default location is `$HOME/.local/share/platformio-hostavr`. Set `HOST_TOOLCHAIN` to use a different path.
- The `atmelavr` platform stays the same. Only the compiler changes.
- One `platform_packages` line per env, so host and PlatformIO toolchains can exist next to each other.
- A [guide](docs/guide.md) that explains how PlatformIO finds the toolchain, an alternative with a `pre:` script, and notes for upgrading GCC.

## Usage

Run [`make-host-toolchain.sh`](make-host-toolchain.sh) and add the line it prints to `platformio.ini`:

```ini
platform_packages =
  toolchain-atmelavr@symlink://${sysenv.HOME}/.local/share/platformio-hostavr
```

The [`example-project`](example-project/src/main.c) blinks an LED on PB5 of an ATmega328P with the host toolchain.

## Testing

Run `test/container-test.sh` to build the example project in an Ubuntu 24.04 podman container. Pass other images as arguments, for example `test/container-test.sh docker.io/library/debian:trixie`.

## License

[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)
