#!/sbin/sh
# READ-ONLY firmware comparison for Xiaomi Redmi 4 Prime (markw), MSM8953.
# Intended for TWRP 3.4 RAM-boot / adb shell environment. NO WRITES, NO FLASHING.
#
# Usage:
#   sh /sdcard/compare_firmware_twrp.sh [REF_DIR]
#
# REF_DIR (optional): directory containing reference stock images. If a reference
# file is present, its size/hash are used. Otherwise built-in MIUI 9.5.3.0
# V9.5.3.0.MBEMIFA (20180406) values are used where available.
#
# What it does:
#   - For each target partition, prints by-name path, partition size, full MD5.
#   - If a raw (non-sparse) reference image is available, also computes MD5 of
#     the first N bytes of the partition (N = reference file size) and compares.
#   - If reference image is Android sparse (magic 0xED26FF3A), byte-compare is
#     SKIPPED because comparing raw partition bytes to a sparse container is
#     meaningless. Use simg2img on a PC, or compare against an unsparsed image.
#
# IMPORTANT: This script does NOT modify any partition. It only reads.

set -u

REF_DIR="${1:-}"

# Built-in reference: name|filename|size_bytes|md5|sha256|sparse
# sparse=yes means the stock file is an Android sparse image; raw byte compare
# against partition is not valid. md5/sha256 are of the sparse file itself.
REFS="
tz|tz.mbn|1469696|1332313F56A83F7229264342333D2E98|e0179b4c89ab7cabd91a8cf38a882de3a32f2e10c77881d2fe9f9f233d74a1ec|no
tzbak|tz.mbn|1469696|1332313F56A83F7229264342333D2E98|e0179b4c89ab7cabd91a8cf38a882de3a32f2e10c77881d2fe9f9f233d74a1ec|no
rpm|rpm.mbn|173744|532CE0B5848E0CB02481816C23B532C1|703a9d60c9603e13c1028792eebdce8f410f9fbffebd2851f0e4ccb6287efb2b|no
rpmbak|rpm.mbn|173744|532CE0B5848E0CB02481816C23B532C1|703a9d60c9603e13c1028792eebdce8f410f9fbffebd2851f0e4ccb6287efb2b|no
sbl1|sbl1.mbn|374568|4D6BE3C26B327588B4893313DC2157EC|85ad7eb22974b6a60272dbc33ab78cce71faff0555082baa2fdb935fd8910c8c|no
sbl1bak|sbl1.mbn|374568|4D6BE3C26B327588B4893313DC2157EC|85ad7eb22974b6a60272dbc33ab78cce71faff0555082baa2fdb935fd8910c8c|no
cmnlib|cmnlib.mbn|197184|1D861029FD0C2AEFA0E785121A30AECB|37c732ce47b8c5007239cfaa5d16f52443dd151d4bddd3470b90ebd5ee832e85|no
cmnlibbak|cmnlib.mbn|197184|1D861029FD0C2AEFA0E785121A30AECB|37c732ce47b8c5007239cfaa5d16f52443dd151d4bddd3470b90ebd5ee832e85|no
cmnlib64|cmnlib64.mbn|247744|4235E34E992209B1AC581689156C05D3|4d3ae04e82f1ca8fa87a6c1f1061abc68c4cc68a3c0f9cbe16cece5a7e6655dd|no
cmnlib64bak|cmnlib64.mbn|247744|4235E34E992209B1AC581689156C05D3|4d3ae04e82f1ca8fa87a6c1f1061abc68c4cc68a3c0f9cbe16cece5a7e6655dd|no
devcfg|devcfg.mbn|33468|190C2D6EB2D4A30142A5944D05C8ED41|760044f8eeca591993353de76e364c29331108d1b621cbf740a5530fc8e83506|no
devcfgbak|devcfg.mbn|33468|190C2D6EB2D4A30142A5944D05C8ED41|760044f8eeca591993353de76e364c29331108d1b621cbf740a5530fc8e83506|no
keymaster|keymaster.mbn|226008|D83AB342BC6E67B21367C925E749C4DD|2c469fd9344cf09e7c51d700032dce36df17f608d893758c57593569df86a3de|no
keymasterbak|keymaster.mbn|226008|D83AB342BC6E67B21367C925E749C4DD|2c469fd9344cf09e7c51d700032dce36df17f608d893758c57593569df86a3de|no
lksecapp|lksecapp.mbn|57352|B49654D6F3E556E2A8060AE41E520F51|f0ac6444f98f7de4b656115822ba19ed68d863cda88c79956503930d2b0abd62|no
lksecappbak|lksecapp.mbn|57352|B49654D6F3E556E2A8060AE41E520F51|f0ac6444f98f7de4b656115822ba19ed68d863cda88c79956503930d2b0abd62|no
modem|NON-HLOS.bin|88080384|494948B184D84B554C7E3DC19A6A09C4|855b486c610a00ba57f5e4dd980c1bdbbb7dbb8eddc89743d9684c31568db2bf|no
dsp|adspso.bin|16777216|EAAE2304D1417DA45AF3281195E6BEAE|96010ef1da39fbd13f4c823daecd89335112cc3fca258769fc92a7fde495a04a|no
persist|persist.img|4829380|33E986A3A06D117793F8F934A3AAA4FA|7d60bcecdac173728183af155fa08bbe0723f35385d3843cc9c0766791ad0864|yes
devinfo||0|||no
"

BYNAME="/dev/block/bootdevice/by-name"
if [ ! -d "$BYNAME" ]; then
  BYNAME="/dev/block/platform/soc/7824900.sdhci/by-name"
fi

have_cmd() { command -v "$1" >/dev/null 2>&1; }

md5_of_stdin() {
  if have_cmd md5sum; then
    md5sum | awk '{print toupper($1)}'
  elif have_cmd md5; then
    md5 | awk '{print toupper($NF)}'
  else
    echo "NO_MD5_TOOL"
  fi
}

part_size() {
  P="$1"
  if have_cmd blockdev; then
    blockdev --getsize64 "$P" 2>/dev/null && return 0
  fi
  BASE=$(basename "$(readlink -f "$P" 2>/dev/null || echo "$P")")
  if [ -f "/sys/class/block/$BASE/size" ]; then
    SECT=$(cat "/sys/class/block/$BASE/size")
    awk -v s="$SECT" 'BEGIN{printf "%llu\n", s*512}'
    return 0
  fi
  echo 0
}

is_sparse_file() {
  F="$1"
  # Android sparse magic: 3A FF 26 ED (little-endian 0xed26ff3a)
  if have_cmd hexdump; then
    MAGIC=$(dd if="$F" bs=4 count=1 2>/dev/null | hexdump -v -e '1/1 "%02x"')
    [ "$MAGIC" = "3aff26ed" ] && return 0
  elif have_cmd od; then
    MAGIC=$(dd if="$F" bs=4 count=1 2>/dev/null | od -An -tx1 | tr -d ' \n')
    [ "$MAGIC" = "3aff26ed" ] && return 0
  fi
  return 1
}

echo "=== READ-ONLY FIRMWARE COMPARISON (markw / MIUI 9.5.3.0.MBEMIFA reference) ==="
echo "Date: $(date 2>/dev/null || echo unknown)"
echo "BYNAME: $BYNAME"
echo "REF_DIR: ${REF_DIR:-<builtin-hashes-only>}"
echo "NOTE: No partitions were written. This script is read-only."
echo ""

printf "%-12s %-44s %-12s %-34s %-34s %-10s %s\n" \
  "PART" "BLOCK" "PART_SIZE" "FULL_MD5" "FIRST_N_MD5" "N_BYTES" "VERDICT"

echo "$REFS" | while IFS='|' read -r PART FNAME FSIZE FMD5 FSHA FSPARSE; do
  [ -z "$PART" ] && continue
  # skip comment/empty
  case "$PART" in \#*) continue ;; esac

  BLK="$BYNAME/$PART"
  if [ ! -e "$BLK" ]; then
    printf "%-12s %-44s %-12s %-34s %-34s %-10s %s\n" \
      "$PART" "MISSING" "-" "-" "-" "-" "NO_BLOCK_DEVICE"
    continue
  fi

  PSIZE=$(part_size "$BLK")
  FULL_MD5=$(dd if="$BLK" bs=4096 2>/dev/null | md5_of_stdin)

  # Resolve reference
  REF_FILE=""
  REF_SIZE="$FSIZE"
  REF_MD5="$FMD5"
  REF_SPARSE="$FSPARSE"
  if [ -n "$REF_DIR" ] && [ -n "$FNAME" ] && [ -f "$REF_DIR/$FNAME" ]; then
    REF_FILE="$REF_DIR/$FNAME"
    REF_SIZE=$(wc -c < "$REF_FILE" | tr -d ' ')
    REF_MD5=$(md5_of_stdin < "$REF_FILE")
    if is_sparse_file "$REF_FILE"; then REF_SPARSE=yes; else REF_SPARSE=no; fi
  fi

  FIRST_MD5="-"
  VERDICT="NO_REF"
  N_BYTES="-"

  if [ -z "$FNAME" ] || [ "$REF_SIZE" = "0" ]; then
    VERDICT="NO_STOCK_IMAGE_IN_PACKAGE"
  elif [ "$REF_SPARSE" = "yes" ]; then
    N_BYTES="$REF_SIZE(sparse)"
    FIRST_MD5="SKIP_SPARSE"
    VERDICT="SPARSE_REF_CANNOT_BYTE_COMPARE"
  else
    N_BYTES="$REF_SIZE"
    # Compute first N bytes of partition. Prefer exact byte count.
    # Try bs=N count=1 (works in GNU/busybox dd for typical .mbn sizes).
    FIRST_MD5=$(dd if="$BLK" bs="$REF_SIZE" count=1 2>/dev/null | md5_of_stdin)
    if [ "$FIRST_MD5" = "" ] || [ "$FIRST_MD5" = "NO_MD5_TOOL" ]; then
      # Fallback: 4096-byte blocks + remainder, avoids slow bs=1 for large images.
      FULL_BLOCKS=$((REF_SIZE / 4096))
      REM=$((REF_SIZE % 4096))
      if [ "$REM" -eq 0 ]; then
        FIRST_MD5=$(dd if="$BLK" bs=4096 count="$FULL_BLOCKS" 2>/dev/null | md5_of_stdin)
      else
        FIRST_MD5=$(
          (dd if="$BLK" bs=4096 count="$FULL_BLOCKS" 2>/dev/null;
           dd if="$BLK" bs=1 skip=$((FULL_BLOCKS * 4096)) count="$REM" 2>/dev/null) | md5_of_stdin
        )
      fi
    fi
    if [ "$REF_MD5" != "" ] && [ "$FIRST_MD5" = "$REF_MD5" ]; then
      VERDICT="MATCH_FIRST_N"
    elif [ "$REF_MD5" != "" ]; then
      VERDICT="DIFF_FIRST_N"
    else
      VERDICT="NO_REF_HASH"
    fi
  fi

  printf "%-12s %-44s %-12s %-34s %-34s %-10s %s\n" \
    "$PART" "$BLK" "$PSIZE" "$FULL_MD5" "$FIRST_MD5" "$N_BYTES" "$VERDICT"

  if [ -n "$REF_MD5" ]; then
    echo "  ref: $FNAME size=$REF_SIZE md5=$REF_MD5 sparse=$REF_SPARSE"
  fi
done

echo ""
echo "=== NOTES ==="
echo "- FULL_MD5 is over the entire partition device as reported by blockdev/sysfs."
echo "- FIRST_N_MD5 is over first N bytes of partition, N = reference image size."
echo "- For raw .mbn/.bin firmware, FIRST_N_MD5 == reference MD5 means the image bytes match."
echo "- Trailing bytes beyond N in the partition may differ (old data, padding) - harmless if FIRST_N matches."
echo "- For sparse refs (persist.img), use simg2img on PC and compare unsparsed content, or compare file-level in TWRP."
echo "- devinfo has no stock image in this MIUI package; compare manually against known-good backup."
echo "- This script is READ-ONLY. No dd-of, flash, erase, or write commands are used."
