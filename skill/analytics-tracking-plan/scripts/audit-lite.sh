#!/bin/sh
# Lite audit, rules R01 and R02. Usage: audit-lite.sh plan.yaml src-dir
if [ "$#" -ne 2 ] || [ ! -f "$1" ] || [ ! -d "$2" ]; then
  echo "usage: audit-lite.sh plan.yaml src-dir" >&2
  exit 2
fi
plan=$1
src=$2
here=$(dirname "$0")
known=$(sed -n 's/^  - name:[[:space:]]*//p' "$plan" | tr -d "\"'\r " | tr '\n' ',')
known=",$known"
find "$src" -type f \( -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.jsx' -o -name '*.py' -o -name '*.rb' -o -name '*.go' -o -name '*.ex' -o -name '*.exs' -o -name '*.java' -o -name '*.kt' -o -name '*.php' \) -not -path '*/node_modules/*' -not -path '*/_build/*' -not -path '*/deps/*' -not -path '*/vendor/*' -not -path '*/.git/*' | LC_ALL=C sort | while read -r file; do
  grep -nE "(^|[^A-Za-z0-9_])(track|capture)[[:space:]]*\([[:space:]]*[\"'][^\"']*[\"']" "$file" /dev/null
done | awk -v known="$known" -f "$here/audit-lite.awk"
