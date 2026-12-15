#!/usr/bin/env bash
# The one definition of green for the engine: configure, build and run the
# unit tests with a Linux CMake preset. The pre-push hook and CI both call it.
#
#   bash tool/check.sh                          # linux-debug
#   PRESET=clang-sanitizers bash tool/check.sh
#
# Needs VCPKG_ROOT (CI bootstraps vcpkg at the commit pinned in .github/workflows/ci.yml),
# CMake, Ninja, a C++23 compiler, the Vulkan headers and glslc. Locally a
# missing VCPKG_ROOT skips with a message; in CI (CI set) it fails.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
preset="${PRESET:-linux-debug}"

die() {
  echo "check.sh: $*" >&2
  exit 1
}

if [[ -z "${VCPKG_ROOT:-}" ]]; then
  [[ -n "${CI:-}" ]] && die "VCPKG_ROOT is not set"
  echo "check.sh: VCPKG_ROOT is not set; skipping the engine build and tests (export it to run them)." >&2
  exit 0
fi

for tool in cmake ninja ctest glslc; do
  command -v "$tool" >/dev/null 2>&1 || die "'$tool' is not on PATH; install it (see README Build section)."
done

cmake --preset "$preset"
# configure_for_build_type must reach the engine; tests stay green without it.
python3 - "out/build/${preset#linux-}/compile_commands.json" <<'EOF' || die "engine compiles without -Wall: cmake/ConfigureForBuildType.cmake did not apply."
import json, sys
cmds = [e["command"] for e in json.load(open(sys.argv[1])) if "/saturn/src/" in e["file"]]
sys.exit(0 if cmds and all("-Wall" in c.split() for c in cmds) else 1)
EOF
cmake --build --preset "$preset"
# Preset binaryDir is out/build/<preset without the 'linux-' prefix>.
ctest --test-dir "out/build/${preset#linux-}" --output-on-failure
