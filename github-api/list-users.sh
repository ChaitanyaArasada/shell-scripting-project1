#!/usr/bin/env bash
set -eo pipefail

API_URL="https://api.github.com"
REPORT_DATE="$(date -u '+%Y-%m-%d %H:%M UTC')"
SINCE="$(date -u -d '24 hours ago' '+%Y-%m-%dT%H:%M:%SZ')"

if [[ -z "$GH_TOKEN" ]]; then
  echo "Set GH_TOKEN to a GitHub token with read access to each audited repository." >&2
  exit 2
fi
if [[ -z "$AUDIT_REPOSITORIES" ]]; then
  echo "Set AUDIT_REPOSITORIES to a newline-separated list of owner/repository names." >&2
  exit 2
fi

api_get() {
  local endpoint="$1"
  curl --fail-with-body --silent --show-error --location --retry 3 \
    -H "Accept: application/vnd.github+json" \
    -H "Authorization: Bearer $GH_TOKEN" \
    -H "X-GitHub-Api-Version: 2022-11-28" \
    "$API_URL/$endpoint"
}

echo "# Daily GitHub access and commit report"
echo
echo "Generated: $REPORT_DATE"
echo

while IFS= read -r repository || [[ -n "$repository" ]]; do
  [[ -z "$repository" ]] && continue
  if [[ ! "$repository" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]; then
    echo "Invalid repository name: $repository" >&2
    exit 2
  fi

  echo "## $repository"
  echo
  echo "### Effective repository access"
  echo
  echo "Login | Effective role"
  echo "--- | ---"

  page=1
  while true; do
    collaborators="$(api_get "repos/$repository/collaborators?per_page=100&page=$page")"
    if ! jq -e 'type == "array"' >/dev/null <<< "$collaborators"; then
      echo "GitHub returned an unexpected collaborators response for $repository." >&2
      exit 1
    fi
    count="$(jq 'length' <<< "$collaborators")"
    jq -r '.[] | [(.login // "unknown"), (.role_name // ((.permissions // {}) | to_entries | map(select(.value == true) | .key) | join(",")))] | @tsv' <<< "$collaborators" |
      while IFS=$'\t' read -r login role; do
        printf '%s | %s\n' "$login" "$role"
      done
    (( count < 100 )) && break
    ((page += 1))
  done

  echo
  echo "### Commits from the last 24 hours"
  echo
  echo "SHA | Author | Date (UTC) | Message"
  echo "--- | --- | --- | ---"

  page=1
  while true; do
    commits="$(api_get "repos/$repository/commits?since=$SINCE&per_page=100&page=$page")"
    if ! jq -e 'type == "array"' >/dev/null <<< "$commits"; then
      echo "GitHub returned an unexpected commits response for $repository." >&2
      exit 1
    fi
    count="$(jq 'length' <<< "$commits")"
    jq -r '.[] | [(.sha[0:7] // ""), (.commit.author.name // .author.login // "unknown"), (.commit.author.date // ""), ((.commit.message // "") | split("\n")[0] | gsub("[|]"; "/"))] | @tsv' <<< "$commits" |
      while IFS=$'\t' read -r sha author committed message; do
        printf '%s | %s | %s | %s\n' "$sha" "$author" "$committed" "$message"
      done
    (( count < 100 )) && break
    ((page += 1))
  done

  echo
done <<< "$AUDIT_REPOSITORIES"
