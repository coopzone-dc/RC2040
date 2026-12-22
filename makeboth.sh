#!/bin/bash
set -euo pipefail

DISTRO=`git status |grep ^On|awk '{print $3}'`
echo ${DISTRO}

echo "PICO_SDK_PATH=${PICO_SDK_PATH:-<unset>}"
mkdir -p uf2
cd uf2

builds=(
  "RC2040_pico_spi:-DPICO_SDK_FETCH_FROM_GIT=ON PICO_PLATFORM=rp2040"
  "RC2040_pico2_spi:-DPICO_SDK_FETCH_FROM_GIT=ON -DPICO_PLATFORM=rp2350"
  "RC2040_pico:-DPICO_PLATFORM=rp2040"
  "RC2040_pico2:-DPICO_PLATFORM=rp2350"
)

jobs="${JOBS:-$(nproc 2>/dev/null || echo 4)}"

for entry in "${builds[@]}"; do
  name="${entry%%:*}"
  flags="${entry#*:}"

  rm -rf "$name"
  mkdir -p "$name"
  (
    cd "$name"
    # shellcheck disable=SC2086
    cmake $flags ../..
    make -j"$jobs"
  cp *.uf2 ../${name}.uf2
  )
done



