#!/bin/bash
# Put the T113NU device tree into a synced AOSP 1.0 tree and apply all patches.
# usage: prepare.sh SRC_DIR   (run from anywhere; KIT = the folder above build/)
set -euo pipefail
SRC=$(cd "$1" && pwd)
KIT=$(cd "$(dirname "$0")/.." && pwd)
MLX="$SRC/.mlx"
STAMP="$SRC/.t113nu-prepared"

if [ -e "$STAMP" ]; then
    echo "already prepared ($STAMP)"; exit 0
fi

# --- device tree: vendor/mlx/t113nu (MLX's generic "test" board is left out so
#     its unguarded Android.mk doesn't clash; we reuse its vtouch daemon)
mkdir -p "$SRC/vendor/mlx"
rm -rf "$SRC/vendor/mlx/t113nu"
cp -r "$KIT/device/t113nu" "$SRC/vendor/mlx/t113nu"
cp -r "$MLX/test/vtouch" "$SRC/vendor/mlx/t113nu/vtouch"
sed -i 's/\r$//' "$SRC"/vendor/mlx/t113nu/*.mk "$SRC"/vendor/mlx/t113nu/init.rc \
    "$SRC"/vendor/mlx/t113nu/vtouch/Android.mk

# --- buildspec.mk at the root (1.0 has no vendorsetup.sh / lunch for vendors)
sed 's/\r$//' "$MLX/buildspec.mk" | sed 's/^TARGET_PRODUCT:=.*/TARGET_PRODUCT:=t113nu/' \
    > "$SRC/buildspec.mk"
grep -q '^TARGET_PRODUCT:=t113nu' "$SRC/buildspec.mk"

# --- patches: MLX first (mkbootimg-pagesize is skipped - we build boot.img
#     ourselves with the stock 2048-byte page size), then ours.
apply() {   # $1 = repo-style patch with "project <path>/" headers
    python3 - "$1" "$SRC" <<'EOF'
import re, subprocess, sys
src, root = sys.argv[1], sys.argv[2]
cur, chunks = None, {}
for line in open(src, encoding='utf-8', errors='surrogateescape'):
    line = line.rstrip('\r\n') + '\n'
    m = re.match(r'^project (\S+?)/?\s*$', line)
    if m:
        cur = m.group(1); chunks.setdefault(cur, []); continue
    if cur:
        chunks[cur].append(line)
for proj, lines in chunks.items():
    print('  %s -> %s' % (src.rsplit('/', 1)[-1], proj), flush=True)
    r = subprocess.run(['patch', '-p1', '--forward', '--no-backup-if-mismatch', '-d', root + '/' + proj],
                       input=''.join(lines).encode('utf-8', 'surrogateescape'))
    if r.returncode != 0:
        sys.exit('patch failed: %s in %s' % (src, proj))
EOF
}
for p in build-fixes bionic-armv7-tls uevent-fix gui-fix-input gui-fix-pmem gui-use-bgra; do
    apply "$MLX/patches/$p.patch"
done
for p in "$KIT"/patches/*.patch; do
    apply "$p"
done

# MLX's build-fixes adds "include .../tools/Android.mk" to recovery/Android.mk,
# but in the 1.0 tree that makefile lives at tools/ota/Android.mk (it builds
# make-update-script, which "make otapackage" needs).
if [ ! -f "$SRC/recovery/tools/Android.mk" ] && grep -q '/tools/Android.mk' "$SRC/recovery/Android.mk"; then
    sed -i 's#/tools/Android\.mk#/tools/ota/Android.mk#' "$SRC/recovery/Android.mk"
    echo "  recovery: tools/Android.mk -> tools/ota/Android.mk"
fi

# 1.0's main.mk prunes ./vendor when it collects Android.mk files, so the
# product's own Android.mk (prebuilt kernel + vtouch) would never be read.
# Add it right after the board config is located.
MAIN="$SRC/build/core/main.mk"
if ! grep -q 'TARGET_PRODUCT_DIR)/Android.mk' "$MAIN"; then
    sed -i '/^TARGET_PRODUCT_DIR := /a subdir_makefiles += $(wildcard $(TARGET_PRODUCT_DIR)/Android.mk)' "$MAIN"
    grep -q 'TARGET_PRODUCT_DIR)/Android.mk' "$MAIN"
    echo "  build: main.mk now includes \$(TARGET_PRODUCT_DIR)/Android.mk"
fi

touch "$STAMP"
echo "prepared $SRC"
