#!/usr/bin/env bash
# check-public.sh: pre-publish privacy check for this repo.
#
# 1. Runs gitleaks (secrets) over the working tree and the git history.
# 2. Greps tracked + staged files for things that must never be public here:
#    IPv4 addresses outside the documented placeholder range, IPv6 addresses,
#    MAC addresses, e-mail addresses, DuckDNS / Tailscale (ts.net) hostnames.
# 3. For every private snapshot _input/homelab-info*.txt that exists locally, every IP and
#    MAC found in it is searched for literally (the snapshot itself is git-ignored).
# 4. If the git-ignored file _input/private-terms.txt exists, every line in it (one literal,
#    case-insensitive term per line, # = comment) must not appear in tracked files. It lists
#    topics that are kept out of the public repo on purpose; the list itself stays private.
#
# Exit code != 0 means: do not commit / do not push.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)"

fail=0
red() { printf '\033[31m%s\033[0m\n' "$*"; }

# Files to check: everything tracked or staged, minus this script (it contains the patterns).
mapfile -t files < <( { git ls-files; git diff --cached --name-only --diff-filter=ACMR; } \
  | sort -u | grep -v '^scripts/check-public.sh$' | while read -r f; do [ -f "$f" ] && echo "$f"; done )

echo "== gitleaks (working tree)"
gitleaks dir . --no-banner --redact -l warn || { red "gitleaks: findings in working tree"; fail=1; }
if git rev-parse --verify HEAD >/dev/null 2>&1; then
  echo "== gitleaks (git history)"
  gitleaks git . --no-banner --redact -l warn || { red "gitleaks: findings in history"; fail=1; }
fi

[ ${#files[@]} -eq 0 ] && { echo "no files to check"; exit $fail; }

check() { # name, extended regex, optional filter regex (matches to ignore)
  local name="$1" re="$2" allow="${3:-}"
  local hits
  hits=$(grep -nEoH "$re" "${files[@]}" 2>/dev/null || true)
  [ -n "$allow" ] && hits=$(printf '%s\n' "$hits" | grep -vE "$allow" || true)
  hits=$(printf '%s\n' "$hits" | sed '/^$/d')
  if [ -n "$hits" ]; then red "== $name"; printf '%s\n' "$hits"; fail=1; else echo "== $name: clean"; fi
}

# Placeholder scheme (see README): LAN = 10.0.0.0/24. Also allowed: loopback, 0.0.0.0,
# the well-known Tailscale CGNAT range written as a network (100.64.0.0/10) and
# Tailscale's fixed MagicDNS resolver address (100.100.100.100, same for every tailnet) and
# Cloudflare's public resolver 1.1.1.1 (used as the sandbox's nameserver).
check "IPv4 outside placeholder scheme" '\b([0-9]{1,3}\.){3}[0-9]{1,3}\b' \
  ':(10\.0\.0\.[0-9]{1,3}|127\.0\.0\.1|0\.0\.0\.0|100\.64\.0\.0|100\.100\.100\.100|1\.1\.1\.1)$'
check "MAC address" '\b([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}\b'
check "IPv6 address (non-trivial)" '\b[0-9a-fA-F]{1,4}(:[0-9a-fA-F]{0,4}){3,7}\b' ':(::1)$'
check "e-mail address" '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
check "DuckDNS hostname" '[A-Za-z0-9-]+\.duckdns\.org'
check "Tailscale MagicDNS name" '[A-Za-z0-9-]+\.[A-Za-z0-9-]+\.ts\.net'

for snap in _input/homelab-info*.txt; do
[ -f "$snap" ] || continue
  echo "== literal values from private snapshot $snap"
  mapfile -t secrets < <(grep -Eo '\b([0-9]{1,3}\.){3}[0-9]{1,3}\b|\b([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}\b|[0-9a-f]{0,4}(:[0-9a-f]{0,4}){3,7}/[0-9]+' "$snap" \
    | sed 's#/[0-9]*$##' | grep -vE '^(127\.0\.0\.1|0\.0\.0\.0|::1|1\.1\.1\.1)$' | sort -u)
  for s in "${secrets[@]}"; do
    if grep -nFiH -- "$s" "${files[@]}" >/dev/null 2>&1; then
      red "snapshot value leaked: (value redacted) in:"; grep -lFi -- "$s" "${files[@]}"; fail=1
    fi
  done
  # The real LAN prefix (first three octets of the bridge IP) must not appear either.
  prefix=$(grep -Eo 'vmbr0 +UP +([0-9]{1,3}\.){2}[0-9]{1,3}' "$snap" | grep -Eo '([0-9]{1,3}\.){2}[0-9]{1,3}$' || true)
  if [ -n "$prefix" ] && grep -nFH -- "$prefix." "${files[@]}" >/dev/null 2>&1; then
    red "real LAN prefix found in:"; grep -lF -- "$prefix." "${files[@]}"; fail=1
  fi
  echo "   checked ${#secrets[@]} literal values"
done

terms=_input/private-terms.txt
if [ -f "$terms" ]; then
  echo "== private terms ($terms)"
  n=0
  while IFS= read -r t; do
    case "$t" in ''|'#'*) continue;; esac
    n=$((n+1))
    if grep -qFi -- "$t" "${files[@]}" 2>/dev/null; then
      red "private term found (term redacted) in:"; grep -lFi -- "$t" "${files[@]}"; fail=1
    fi
  done < "$terms"
  echo "   checked $n terms"
fi

# Commit metadata becomes public on push too. Warn (don't block local commits) if any
# author/committer e-mail is not a GitHub noreply address.
if git rev-parse --verify HEAD >/dev/null 2>&1; then
  n=$(git log --all --format='%ae%n%ce' | sort -u | grep -vcE '@users\.noreply\.github\.com$' || true)
  [ "$n" -gt 0 ] && printf '\033[33mWARNING: %s commit e-mail address(es) are not GitHub noreply addresses (rewrite author/committer before pushing)\033[0m\n' "$n"
fi

[ $fail -eq 0 ] && echo "OK: nothing sensitive found" || red "FAILED: fix the findings above"
exit $fail
