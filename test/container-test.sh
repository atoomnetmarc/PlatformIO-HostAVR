#!/bin/sh
# container-test.sh [image...]
# Builds example-project with the host toolchain shim in a podman container per image.
set -e
cd "$(dirname "$0")/.."
[ $# -gt 0 ] || set -- docker.io/library/ubuntu:24.04

for image in "$@"; do
    echo "=== $image"
    podman run --rm -v "$PWD:/repo:ro" "$image" sh -ec '
        . /etc/os-release
        case "$ID" in
            ubuntu|debian)
                apt-get update -qq
                DEBIAN_FRONTEND=noninteractive apt-get install -y -qq gcc-avr avr-libc binutils-avr python3-venv >/dev/null
                ;;
            fedora)
                dnf -q -y install avr-gcc avr-libc avr-binutils python3 >/dev/null
                ;;
            *) echo "Unsupported distribution: $ID"; exit 1 ;;
        esac
        python3 -m venv /opt/pio
        /opt/pio/bin/pip install -q platformio
        cp -r /repo /work
        /work/make-host-toolchain.sh
        cd /work/example-project
        /opt/pio/bin/pio run | tee /tmp/build.log
        grep -q "toolchain-atmelavr @ $(avr-gcc -dumpversion)-host" /tmp/build.log
        echo "PASS: $PRETTY_NAME, avr-gcc $(avr-gcc -dumpversion)"
    '
done
