#!/bin/bash

##
# Pre-requirements (set by entrypoint.sh):
# - env TARGET: target name (e.g., jq, exiv2)
# - env SEED:   seed directory path (inside container)
# - env SHARED: /unibench_shared (mounted from host)
# - env ARGS_STR: quoted target args string (e.g., ". @@")
##

set -e

FUZZER="/root/LibAFL-vanilla/fuzzers/fuzzbench/target/release-fuzzbench/fuzzbench_forkserver"

# Map TARGET name → binary path inside container
case "$TARGET" in
    exiv2)     TARGET_BINARY="/root/projects/targets/exiv2" ;;
    imginfo)   TARGET_BINARY="/root/projects/targets/imginfo" ;;
    mp3gain)   TARGET_BINARY="/root/projects/targets/mp3gain" ;;
    flvmeta)   TARGET_BINARY="/root/projects/targets/flvmeta" ;;
    cflow)     TARGET_BINARY="/root/projects/targets/cflow" ;;
    jq)        TARGET_BINARY="/root/projects/targets/jq" ;;
    pdftotext) TARGET_BINARY="/root/projects/targets/pdftotext" ;;
    sqlite3)   TARGET_BINARY="/root/projects/targets/sqlite3" ;;
    tiffsplit) TARGET_BINARY="/root/projects/targets/tiffsplit" ;;
    jhead)     TARGET_BINARY="/root/projects/targets/jhead" ;;
    lame)      TARGET_BINARY="/root/projects/targets/lame" ;;
    infotocap) TARGET_BINARY="/root/projects/targets/tic" ;;
    mujs)      TARGET_BINARY="/root/projects/targets/mujs" ;;
    mp42aac)   TARGET_BINARY="/root/projects/targets/mp42aac" ;;
    nm)        TARGET_BINARY="/root/projects/targets/nm" ;;
    objdump)   TARGET_BINARY="/root/projects/targets/objdump" ;;
    tcpdump)   TARGET_BINARY="/root/projects/targets/tcpdump" ;;
    ffmpeg)    TARGET_BINARY="/root/projects/targets/ffmpeg" ;;
    wav2swf)   TARGET_BINARY="/root/projects/targets/wav2swf" ;;
    gdk_pixbuf_pixdata) TARGET_BINARY="/root/projects/targets/gdk-pixbuf-pixdata" ;;
    *)         echo "forkserver_libafl_vanilla: Unknown target: $TARGET"; exit 1 ;;
esac

# Prefer $SEED if it's a non-empty directory (e.g., /customized_seed from captainrc),
# otherwise fall back to image-internal seeds
if [ -n "$SEED" ] && [ -d "$SEED" ] && [ -n "$(ls -A "$SEED" 2>/dev/null)" ]; then
    SEED_DIR="$SEED"
else
    SEED_DIR="/root/projects/seed_corpus/$TARGET"
fi

OUTPUT_DIR="$SHARED/findings"
mkdir -p "$OUTPUT_DIR"

# Validate
[ -f "$FUZZER" ]       || { echo "Fuzzer not found: $FUZZER"; exit 1; }
[ -f "$TARGET_BINARY" ] || { echo "Target binary not found: $TARGET_BINARY"; exit 1; }
[ -d "$SEED_DIR" ]      || { echo "Seed dir not found: $SEED_DIR"; exit 1; }

# Convert ARGS_STR to array
eval "TARGET_ARGS=($ARGS_STR)"

echo "[forkserver_libafl_vanilla] Target:  $TARGET_BINARY"
echo "[forkserver_libafl_vanilla] Seeds:   $SEED_DIR"
echo "[forkserver_libafl_vanilla] Output:  $OUTPUT_DIR"
echo "[forkserver_libafl_vanilla] Args:    ${TARGET_ARGS[*]}"

# libafl_vanilla's command line (fuzzer.py): -o corpus -i seeds, no -t (its
# default, 1200 ms), no -x (unibench has no dictionaries). -l: the fuzzer
# duplicates every monitor line to this file; stdout already reaches the
# campaign log, so the copy goes nowhere instead of growing in the container.
exec "$FUZZER" \
    -o "$OUTPUT_DIR" \
    -i "$SEED_DIR" \
    -l /dev/null \
    $FUZZARGS \
    -- \
    "$TARGET_BINARY" \
    "${TARGET_ARGS[@]}"
