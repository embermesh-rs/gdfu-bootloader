#!/usr/bin/env bash
# Build the GFSK bootloader updaters (update-*_nosd.uf2) an EmberMesh release pins.
#
#   scripts/embermesh-updaters.sh <out dir>
#
# Every board below, with each radio profile (433, 868 and 915 MHz), plus SHA256SUMS and LICENSE.
# Needs arm-none-eabi-gcc 12.3.Rel1 and python3 with intelhex. The work tree must be clean: the
# version is baked in from VERSION. __DATE__ is the release's date in CHANGELOG.md, so the same source
# gives the same bytes whenever and wherever it is built.
set -euo pipefail
out="${1:?out dir}"
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

boards=(xiao_nrf52840_ble xiao_nrf52840_ble_sense wiscore_rak3401 wiscore_rak4631_board
  heltec_t114 sensecap_solar_p1)

gcc="$(arm-none-eabi-gcc -dumpfullversion)"
[ "$gcc" = 12.3.1 ] || { echo "embermesh-updaters: needs GCC 12.3.Rel1 (12.3.1), found $gcc" >&2; exit 1; }
version="$(python3 scripts/build-version.py --branch release)"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+-em[0-9]+$ ]] || {
  echo "embermesh-updaters: $version is not a clean -em<N> version" >&2
  exit 1
}
date="$(sed -nE "s/^## \\[${version//./\\.}\\] - ([0-9]{4}-[0-9]{2}-[0-9]{2})\$/\\1/p" CHANGELOG.md)"
[ -n "$date" ] || { echo "embermesh-updaters: CHANGELOG.md has no dated [$version] section" >&2; exit 1; }
SOURCE_DATE_EPOCH="$(date -u -d "$date 12:00" +%s)"
export SOURCE_DATE_EPOCH TZ=UTC LC_ALL=C

mkdir -p -- "$out"
out="$(cd -- "$out" && pwd)"
for board in "${boards[@]}"; do
  for profile in 1 2 3; do
    args=("BOARD=$board" GFSK_DFU_REPEATER=1 "GDFU_PROFILE=$profile" "BUILD_VERSION=$version")
    build="$(make -s "${args[@]}" print-BUILD | sed -n 's/^BUILD = //p')"
    name="$(make -s "${args[@]}" print-OUT_NAME | sed -n 's/^OUT_NAME = //p')"
    rm -rf -- "$build" # never reuse objects of an earlier build
    make -j"$(nproc)" "${args[@]}" "$build/update-${name}_nosd.uf2" > /dev/null
    install -m 644 "$build/update-${name}_nosd.uf2" "$out/"
  done
done
install -m 644 LICENSE "$out/LICENSE"
(cd "$out" && sha256sum -- *.uf2 LICENSE > SHA256SUMS && cat SHA256SUMS)
