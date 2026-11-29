#!/usr/bin/env bash
# Ensures the CPython 3.12 runtime the app ships with (same major version as
# the Docker image's python:3.12) is available, cached, and prints the path to
# its python executable.
set -euo pipefail
CACHE="$HOME/.cache/marzban-build"
PYROOT="$CACHE/cpython-3.12.16+20261124-x86_64-unknown-linux-gnu"
mkdir -p "$CACHE"
if [ ! -x "$PYROOT/bin/python3" ]; then
  if [ ! -f "$CACHE/cpython-3.12.tar.gz" ]; then
    curl -sL -o "$CACHE/cpython-3.12.tar.gz" \
      "https://github.com/astral-sh/python-build-standalone/releases/download/20261124/cpython-3.12.16%2B20261124-x86_64-unknown-linux-gnu-install_only.tar.gz"
  fi
  rm -rf "$PYROOT"
  mkdir -p "$PYROOT"
  tar -xzf "$CACHE/cpython-3.12.tar.gz" -C "$PYROOT" --strip-components=1
fi
echo "$PYROOT/bin/python3"
