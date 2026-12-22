#!/usr/bin/env bash
# gh-remote-wait.sh - Wait until a GitHub issue or pull request has pending
# gh-remote instructions, then print them as JSON lines ({id, html_url, body}).
#
# Depends on: bash, gh (authenticated), GNU sleep, date.
#
# Exit codes: 0 pending instructions printed, 2 max-wait reached with nothing
# pending, 1 usage or GitHub API error.
set -euo pipefail

usage() {
  cat <<EOF
Usage: $(basename "$0") <issue-url|pr-url> <trigger-header> [start] [interval] [gh-user-handle] [max-wait]
  issue-url|pr-url  https://github.com/OWNER/REPO/issues/N or .../pull/N
  trigger-header    Prefix that marks a comment as an instruction, e.g. "agent:". "" or "*" for any comment
  start             Ignore comments created before this UTC ISO 8601 time
                    (default: now)
  interval          Time between checks, e.g. 30s, 1m, 5m (default: 1m)
  gh-user-handle    Only comments by this user count (default: the gh user)
  max-wait          Seconds to wait before giving up with exit code 2;
                    0 waits forever (default: 240)
EOF
}

[[ "${1:-}" == "-h" || "${1:-}" == "--help" ]] && { usage; exit 0; }
[[ $# -lt 2 || $# -gt 6 ]] && { usage >&2; exit 1; }

url=$1
export GH_REMOTE_HEADER=$2
export GH_REMOTE_START=${3:-$(date -u +%Y-%m-%dT%H:%M:%SZ)}
interval=${4:-1m}
export GH_REMOTE_HANDLE=${5:-}
max_wait=${6:-240}

if [[ ! "$url" =~ ^https://github\.com/([^/]+)/([^/]+)/(issues|pull)/([0-9]+)/?([#?].*)?$ ]]; then
  echo "Not an issue or pull request URL: $url" >&2
  usage >&2
  exit 1
fi
owner=${BASH_REMATCH[1]} repo=${BASH_REMATCH[2]} number=${BASH_REMATCH[4]}

if [[ ! "$GH_REMOTE_START" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$ ||
  ! "$interval" =~ ^[0-9]+[smh]?$ || ! "$max_wait" =~ ^[0-9]+$ ]]; then
  usage >&2
  exit 1
fi

if [[ $GH_REMOTE_HEADER == '*' ]]; then
  export GH_REMOTE_HEADER=""
fi

[[ -z "$GH_REMOTE_HANDLE" ]] && GH_REMOTE_HANDLE=$(gh api user --jq .login)

# The arguments reach jq through the environment so that no quoting in them
# can change the filter.
filter='
  .[]
  | select(.created_at >= $ENV.GH_REMOTE_START)
  | select(.user.login == $ENV.GH_REMOTE_HANDLE)
  | select(.body | sub("^\\s+"; "") | ascii_downcase | startswith($ENV.GH_REMOTE_HEADER | ascii_downcase))
  | select(.reactions.eyes == 0)
  | {id, html_url, body}'

failures=0
while :; do
  if pending=$(gh api --paginate \
    "repos/$owner/$repo/issues/$number/comments?since=$GH_REMOTE_START&per_page=100" --jq "$filter"); then
    failures=0
    if [[ -n "$pending" ]]; then
      echo "$pending"
      exit 0
    fi
  elif ((++failures >= 5)); then
    echo "GitHub API failed $failures times in a row, giving up" >&2
    exit 1
  fi
  ((max_wait > 0 && SECONDS >= max_wait)) && exit 2
  sleep "$interval"
done
