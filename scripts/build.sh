#!/usr/bin/env bash
# Builds the artifact Prisma Compute ships: the Python app (source, dashboard,
# vendored packages), the Xray core it supervises, and the Node entry plus its
# Composer service declaration.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
DIST="$ROOT/dist"
CACHE="$HOME/.cache/marzban-build"
mkdir -p "$CACHE" "$DIST"

rm -rf "$DIST"
mkdir -p "$DIST/python" "$DIST/bin" "$DIST/share/xray"

# 1. Vendor the Python dependencies into the build output, for the CPython
#    3.12 runtime the artifact ships.
PY_EXE="$(bash scripts/runtime.sh)"
if ! "$PY_EXE" -m pip --version >/dev/null 2>&1; then
  curl -sSL https://bootstrap.pypa.io/get-pip.py | "$PY_EXE" - --quiet
fi
"$PY_EXE" -m pip install --quiet --target "$DIST/python" -r requirements.txt setuptools

# Ship the runtime itself, so the deploy does not depend on the host's Python.
mkdir -p "$DIST/python-runtime"
cp -a "$("$PY_EXE" -c 'import sys, os; print(os.path.dirname(os.path.dirname(sys.executable)))')/." "$DIST/python-runtime/"

# 2. Fetch the Xray core binary and its geo assets (as the Docker image does).
if [ ! -f "$CACHE/Xray-linux-64.zip" ]; then
  curl -sL -o "$CACHE/Xray-linux-64.zip" \
    https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip
fi
python3 - "$CACHE/Xray-linux-64.zip" "$DIST" <<'PY'
import os, shutil, sys, zipfile
zip_path, dist = sys.argv[1], sys.argv[2]
tmp = os.path.join(dist, '.xray-tmp')
with zipfile.ZipFile(zip_path) as archive:
    archive.extractall(tmp)
for name in ('xray',):
    os.makedirs(os.path.join(dist, 'bin'), exist_ok=True)
    shutil.move(os.path.join(tmp, name), os.path.join(dist, 'bin', name))
    os.chmod(os.path.join(dist, 'bin', name), 0o755)
for name in ('geoip.dat', 'geosite.dat'):
    source = os.path.join(tmp, name)
    if os.path.exists(source):
        shutil.move(source, os.path.join(dist, 'share', 'xray', name))
shutil.rmtree(tmp)
PY

# 3. Copy the Python application, its templates and the built dashboard.
cp main.py alembic.ini xray_config.json "$DIST/"
cp -r app cli xray_api "$DIST/"
find "$DIST" -name '__pycache__' -type d -prune -exec rm -rf {} + 2>/dev/null || true
find "$DIST/app/dashboard" -name node_modules -type d -prune -exec rm -rf {} + 2>/dev/null || true

# 4. The Node entry and its Composer service declaration.
cp service.mjs "$DIST/service.mjs"
cp src/server.mjs "$DIST/server.mjs"

echo "built dist/:"
du -sh "$DIST"
