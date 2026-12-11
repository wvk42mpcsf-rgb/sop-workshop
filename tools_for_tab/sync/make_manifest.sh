#!/usr/bin/env bash
# make_manifest.sh - sha256 manifest over an extraction produced by extract_scripts.luau.
# Reads scripts_index.tsv (datamodel_path, dup_ordinal, class, bytes, file, note) and writes
# a CSV with a stable identity per script: file + datamodel_path + dup_ordinal + class +
# bytes + sha256. Run it from the extraction directory (the index's file paths are relative).
# Fails loudly if the index lists a file that is missing.
# Usage: ./make_manifest.sh [scripts_index.tsv] [out.csv]
set -euo pipefail

idx="${1:-scripts_index.tsv}"
out="${2:-live_scripts_manifest.csv}"

echo 'file,datamodel_path,dup_ordinal,class,bytes,sha256' > "$out"
tail -n +2 "$idx" | while IFS=$'\t' read -r path ord class bytes file note || [ -n "$path" ]; do
  if [ ! -f "$file" ]; then
    echo "error: index lists missing file: $file" >&2
    exit 1
  fi
  h=$(sha256sum "$file" | cut -d' ' -f1)
  # quote the two free-text columns (Roblox names can contain commas/quotes)
  p=${path//\"/\"\"}
  f=${file//\"/\"\"}
  printf '"%s","%s",%s,%s,%s,%s\n' "$f" "$p" "$ord" "$class" "$bytes" "$h" >> "$out"
done
rows=$(( $(wc -l < "$out") - 1 ))
echo "wrote $out ($rows rows)"
