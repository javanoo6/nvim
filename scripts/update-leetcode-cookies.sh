#!/usr/bin/env bash
set -e
umask 077

while IFS= read -r -d '' db; do
  if cookies=$(sqlite3 -readonly -separator $'\t' "$db" "
    SELECT
      (SELECT value FROM moz_cookies WHERE host IN ('leetcode.com', '.leetcode.com') AND name = 'csrftoken' LIMIT 1),
      (SELECT value FROM moz_cookies WHERE host IN ('leetcode.com', '.leetcode.com') AND name = 'LEETCODE_SESSION' LIMIT 1);
  "); then
    csrf=${cookies%%$'\t'*}
    session=${cookies#*$'\t'}
    if [ -n "$csrf" ] && [ -n "$session" ]; then
      break
    fi
  fi
  csrf=
  session=
done < <(find ~/.mozilla/firefox ~/snap/firefox/common/.mozilla/firefox -name "cookies.sqlite" -print0 2>/dev/null)

if [ -z "${csrf:-}" ] || [ -z "${session:-}" ]; then
  echo "ERROR: LeetCode cookies not found. Make sure you are logged into leetcode.com in Firefox." >&2
  exit 1
fi

cache_dir=${1:-"${XDG_CACHE_HOME:-$HOME/.cache}/nvim/leetcode"}
mkdir -p "$cache_dir"
pending=$(mktemp "$cache_dir/.cookie.XXXXXX")
trap 'rm -f "$pending"' EXIT
printf 'csrftoken=%s; LEETCODE_SESSION=%s\n' "$csrf" "$session" >"$pending"
mv -f "$pending" "$cache_dir/cookie"
echo "OK"
