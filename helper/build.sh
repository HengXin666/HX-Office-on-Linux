#!/bin/bash
# Rebuild office-noshadow.exe with zig (deterministic; CI checks the committed binary matches)
set -eu
cd "$(dirname "$0")"
"${ZIG:-zig}" cc -target x86_64-windows-gnu -O2 -s -o office-noshadow.exe office-noshadow.c -luser32
sha256sum office-noshadow.exe
