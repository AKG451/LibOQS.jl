#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: $0 /path/to/liboqs/build" >&2
  exit 2
fi

oqs_build=$(cd "$1" && pwd -P)
project_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
case "$(uname -s)" in
  Linux) library_extension=so ;;
  Darwin) library_extension=dylib ;;
  *) echo "Use CMake directly on this platform" >&2; exit 1 ;;
esac
if [[ -f "$oqs_build/lib/liboqs.$library_extension" ]]; then
  oqs_library="$oqs_build/lib/liboqs.$library_extension"
elif [[ -f "$oqs_build/lib/liboqs.a" ]]; then
  oqs_library="$oqs_build/lib/liboqs.a"
else
  echo "liboqs library not found under $oqs_build/lib" >&2
  exit 1
fi

cmake -S "$project_root" -B "$project_root/build" \
  -DOQS_INCLUDE_DIR="$oqs_build/include" -DOQS_LIBRARY="$oqs_library"
cmake --build "$project_root/build" --parallel
ctest --test-dir "$project_root/build" --output-on-failure
mkdir -p "$project_root/deps"
cp "$project_root/build/liboqsjulia.$library_extension" "$project_root/deps/liboqsjulia.$library_extension"
echo "Built $project_root/deps/liboqsjulia.$library_extension"
