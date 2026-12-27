#!/usr/bin/env bash
# Creates the GitHub repository, labels, milestones and one issue per task. Safe to re-run.
set -euo pipefail
cd "$(dirname "$0")/.."

REPO_NAME="${REPO_NAME:-ludo-3d}"
VISIBILITY="${VISIBILITY:-private}"
: "${NIKET_GH:?Set NIKET_GH to the GitHub username of Niket}"

command -v gh >/dev/null || { echo "Install the GitHub CLI first."; exit 1; }
gh auth status >/dev/null
ME=$(gh api user --jq .login)

if [ ! -d .git ]; then git init -q -b main; fi
if [ ! -f .github/CODEOWNERS ]; then
  cat > .github/CODEOWNERS <<OWN
*                       @$ME @$NIKET_GH
/server/                @$ME
/.github/               @$ME
/client/scripts/rules/  @$NIKET_GH
/client/scenes/ui/      @$NIKET_GH
OWN
fi
if ! git rev-parse HEAD >/dev/null 2>&1; then
  git add -A
  git commit -qm "chore: project scaffold and docs"
fi
if ! git remote get-url origin >/dev/null 2>&1; then
  gh repo create "$REPO_NAME" "--$VISIBILITY" --source . --remote origin --push
else
  git push -u origin main
fi
REPO=$(gh repo view --json nameWithOwner --jq .nameWithOwner)

gh api -X PUT "repos/$REPO/collaborators/$NIKET_GH" -f permission=push >/dev/null
for label in "dev1:2860c4" "dev2:1f7a52" "task:f2b21b"; do
  gh label create "${label%:*}" --color "${label#*:}" --force >/dev/null
done

for m in M1 M2 M3 M4 M5 M6; do
  gh api "repos/$REPO/milestones" -f title="$m" >/dev/null 2>&1 || true
done

existing=$(gh issue list --state all --limit 500 --json title --jq '.[].title')
trim() { local s="$1"; s="${s#"${s%%[![:space:]]*}"}"; printf '%s' "${s%"${s##*[![:space:]]}"}"; }
while IFS='|' read -r _ id ms owner task needs done_when _; do
  id=$(trim "$id"); ms=$(trim "$ms"); owner=$(trim "$owner"); task=$(trim "$task")
  title="$id $task"
  grep -qxF "$title" <<<"$existing" && continue
  if [ "$owner" = "D1" ]; then label=dev1; who="$ME"; else label=dev2; who=""; fi
  body="**Needs:** $(trim "$needs")
**Done when:** $(trim "$done_when")"
  args=(--title "$title" --body "$body" --label "$label" --label task --milestone "$ms")
  [ -n "$who" ] && args+=(--assignee "$who")
  gh issue create "${args[@]}" >/dev/null
  echo "created $title"
  sleep 1
done < <(grep '^| T-' docs/TASKS.md)

if gh api -X POST "repos/$REPO/pages" -f build_type=workflow >/dev/null 2>&1; then
  gh variable set ENABLE_PAGES --body true
  gh workflow run build.yml
else
  echo "Pages not enabled (needs a public repo or a paid plan)."
fi

gh api -X PUT "repos/$REPO/branches/main/protection" --input - >/dev/null 2>&1 <<'JSON' || echo "Branch protection not applied (needs a public repo or a paid plan)."
{
  "required_status_checks": {"strict": true, "contexts": ["client", "server"]},
  "enforce_admins": false,
  "required_pull_request_reviews": {"required_approving_review_count": 1},
  "restrictions": null
}
JSON
echo "Done: https://github.com/$REPO"
echo "Niket must accept the invitation, then assign him: gh issue list -l dev2"
