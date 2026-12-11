#!/bin/bash
# Turns Kotlin/Gradle errors into GitHub annotations (visible on the run page).
log="$1"
grep -E "^e: " "$log" | sort -u | head -40 | while IFS= read -r line; do
  loc=$(echo "$line" | sed -E 's/^e: (file:\/\/)?//' | cut -d' ' -f1)
  file=$(echo "$loc" | sed -E 's/:[0-9]+:[0-9]+$//' | sed "s|.*/crossplatform/|crossplatform/|")
  ln=$(echo "$loc" | sed -E 's/.*:([0-9]+):[0-9]+$/\1/')
  msg=$(echo "$line" | cut -d' ' -f3-)
  echo "::error file=$file,line=$ln::$msg"
done
awk '/What went wrong:/{f=1;c=0} f&&c<8{print;c++}' "$log" | grep -v "^\s*$" | head -12 | while IFS= read -r line; do
  echo "::error::$line"
done
grep -E "AAPT: error|error: resource|Manifest merger failed" "$log" | sort -u | head -10 | while IFS= read -r line; do echo "::error::$line"; done
exit 1
