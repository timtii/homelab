#!/usr/bin/env bash
# Render every Mermaid block in the repo's Markdown files with mermaid-cli (Docker)
# to catch syntax errors before GitHub does. Output goes to .mermaid-out/ (git-ignored).
cd "$(git rev-parse --show-toplevel)"
out=.mermaid-out; rm -rf $out; mkdir -p $out
fail=0; n=0
for f in $(git ls-files '*.md'; git ls-files -o --exclude-standard '*.md'); do
  awk -v base="$out/$(echo $f | tr / _)" '
    /^```mermaid/ {i++; on=1; file=base "-" i ".mmd"; next}
    /^```/ && on {on=0; close(file); next}
    on {print > file}' "$f"
done
for m in $out/*.mmd; do
  [ -e "$m" ] || continue; n=$((n+1))
  if docker run --rm -u $(id -u):$(id -g) -v "$PWD/$out":/data minlag/mermaid-cli -i "/data/$(basename $m)" -o "/data/$(basename $m .mmd).svg" >"$m.log" 2>&1; then
    echo "OK   $m"
  else echo "FAIL $m"; tail -20 "$m.log"; fail=1; fi
done
echo "$n diagrams rendered"; exit $fail
