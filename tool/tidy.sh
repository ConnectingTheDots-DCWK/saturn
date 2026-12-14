#!/usr/bin/env bash
# Runs clang-tidy (repo .clang-tidy, unchanged) over the project's own
# translation units and prints a per-check warning count. Report only: the
# config sets WarningsAsErrors '' so warnings never fail; a file clang-tidy
# cannot process (compile error, crash) does.
#
#   bash tool/tidy.sh [build-dir]        # default out/build/debug (run tool/check.sh first)
#   CLANG_TIDY=/path/to/clang-tidy bash tool/tidy.sh
#
# Needs the build dir's compile_commands.json and clang-tidy from LLVM 18, the
# same major as the clang-format hook. Writes the full log to <build-dir>/clang-tidy.log.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
build="${1:-out/build/debug}"

die() {
  echo "tidy.sh: $*" >&2
  exit 1
}

tidy="${CLANG_TIDY:-}"
if [[ -z "$tidy" ]]; then
  for candidate in clang-tidy-18 clang-tidy; do
    if command -v "$candidate" >/dev/null 2>&1; then
      tidy="$candidate"
      break
    fi
  done
fi
[[ -n "$tidy" ]] || die "clang-tidy not found; install LLVM 18 (apt install clang-tidy-18) or set CLANG_TIDY."
"$tidy" --version | grep -q "version 18\." || die "$tidy is not LLVM 18; the clang-format hook pins 18."
[[ -f "$build/compile_commands.json" ]] || die "$build/compile_commands.json missing; run tool/check.sh first."

log="$build/clang-tidy.log"
# Project translation units only: vendored code and fetched deps are not ours to fix.
python3 - "$build/compile_commands.json" "$ROOT" <<'EOF' >"$build/tidy-files.txt"
import json, os, re, sys
db, root = sys.argv[1], sys.argv[2]
seen = set()
for entry in json.load(open(db)):
    path = os.path.relpath(os.path.join(entry["directory"], entry["file"]), root)
    if re.match(r"(saturn|pieces|testbed|tests)/", path) and path not in seen:
        seen.add(path)
        print(path)
EOF
count=$(wc -l <"$build/tidy-files.txt")
echo "tidy.sh: $count translation units with $tidy"

status=0
xargs -a "$build/tidy-files.txt" -P "$(nproc)" -n 1 "$tidy" -p "$build" --quiet >"$log" 2>&1 || status=$?

summary=$(grep -oE 'warning: .* \[[a-z0-9.,-]+\]$' "$log" | grep -oE '\[[a-z0-9.,-]+\]$' | sort | uniq -c | sort -rn || true)
total=$(grep -cE ': warning: ' "$log" || true)
{
  echo "### clang-tidy (report only)"
  echo
  echo "$count translation units, $total warnings (headers counted once per including file)."
  echo
  echo '```'
  echo "${summary:-no warnings}" | head -40
  echo '```'
} | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"

if [[ $status -ne 0 ]]; then
  grep -E ': error: ' "$log" | sort -u | head -20 >&2 || true
  die "clang-tidy failed on at least one file (exit $status); see $log"
fi
