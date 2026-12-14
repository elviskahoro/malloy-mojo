#!/usr/bin/env bash
# Build a wheel: the Mojo extension (with its Mojo runtime libs, RUNPATH=$ORIGIN),
# the malloy-host binary, and the Python wrapper. Needs build/malloy-host first.
set -euo pipefail
cd "$(dirname "$0")/.."
pkg=pypkg/malloy_mojo
libdir="$(uv run python -c 'import modular,os;print(os.path.join(os.path.dirname(modular.__file__),"lib"))' 2>/dev/null || echo .venv/lib/python3.12/site-packages/modular/lib)"
uv run mojo build -I src python/native.mojo --emit shared-lib -o "$pkg/_native.so"
for l in libKGENCompilerRTShared libAsyncRTRuntimeGlobals libMSupportGlobals libLLVMSupport; do
  cp "$libdir/$l.so" "$pkg/$l.so"
done
cp build/malloy-host "$pkg/malloy-host"
for f in "$pkg"/_native.so "$pkg"/lib*.so; do uvx patchelf --set-rpath '$ORIGIN' "$f"; done
rm -rf dist && uv build --wheel pypkg --out-dir dist
