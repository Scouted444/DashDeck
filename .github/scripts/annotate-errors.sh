#!/bin/bash
# Turns xcodebuild "error:" lines into GitHub annotations (visible on the run page).
log="$1"
grep -E "^/.+:[0-9]+:[0-9]+: error: " "$log" | sort -u | head -40 | while IFS= read -r line; do
  file=$(echo "$line" | cut -d: -f1 | sed "s|$GITHUB_WORKSPACE/||")
  ln=$(echo "$line" | cut -d: -f2)
  msg=$(echo "$line" | cut -d: -f5- | sed 's/^ //')
  echo "::error file=$file,line=$ln::$msg"
done
grep -E "^(error|xcodebuild: error|.*: error:)" "$log" | grep -vE "^/.+:[0-9]+:[0-9]+:" | sort -u | head -15 | while IFS= read -r line; do
  echo "::error::$line"
done
tail -30 "$log"
exit 1
