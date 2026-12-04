#!/usr/bin/env bash
# Fails when an x86-64 PE uses instructions beyond the baseline CPU (SSE2):
# AVX/AVX2/AVX-512 (VEX/EVEX forms, ymm/zmm/k registers), BMI, POPCNT and
# SSSE3/SSE4. v1.1.0-v1.1.2 were built for a GitHub runner's CPU, used
# AVX-512 and crashed at start (0xC000001D) on CPUs without it.
#
# Usage: check-cpu-baseline.sh <exe>...
set -euo pipefail

if [ "$#" -eq 0 ]; then
  echo "usage: $0 <exe>..." >&2
  exit 2
fi

pattern='\b(ymm[0-9]+|zmm[0-9]+|k[1-7])\b|^\s*[0-9a-f]+:\s+(v[a-z0-9]+|andn|bextr|blsi|blsmsk|blsr|bzhi|pdep|pext|rorx|sarx|shlx|shrx|movbe|popcnt|lzcnt|crc32|pshufb|palignr|ptest|pblendvb|pblendw|pcmpeqq|pcmpgtq|pminsd|pmaxsd|pminud|pmaxud|pminuw|pmaxuw|pmulld|pmovsx[a-z]+|pmovzx[a-z]+|pabs[bwd]|phadd[a-z]*|phsub[a-z]*)\b'

status=0
for exe in "$@"; do
  hits=$(objdump -d --no-show-raw-insn -M intel "$exe" | grep -E "$pattern" || true)
  if [ -n "$hits" ]; then
    count=$(printf '%s\n' "$hits" | wc -l)
    echo "::error::$exe uses $count instruction(s) beyond the x86-64 baseline:"
    printf '%s\n' "$hits" | head -20
    status=1
  else
    echo "$exe: baseline x86-64 only"
  fi
done
exit "$status"
