#!/usr/bin/env bash
# CI status without gh/token (public repo): latest runs + failing jobs/steps. Usage: make ci-status [SHA=abc1234]
set -euo pipefail
REPO="${REPO:-Ahmadullo26062007/NovaProject}"
API="https://api.github.com/repos/$REPO/actions"
SHA="${SHA:-$(git rev-parse --short HEAD)}"
AUTH=()
[ -n "${GITHUB_TOKEN:-}" ] && AUTH=(-H "Authorization: Bearer $GITHUB_TOKEN")
BODY="$(curl -sS "${AUTH[@]}" -w '\n%{http_code}' "$API/runs?per_page=20")"
CODE="${BODY##*$'\n'}"
if [ "$CODE" != "200" ]; then
  if [ "$CODE" = "403" ] || [ "$CODE" = "429" ]; then
    echo "GitHub API limiti tugadi (tokensiz soatiga 60 so‘rov). Birozdan keyin qayta urinib ko‘ring yoki GITHUB_TOKEN bering."
  else
    echo "GitHub API javobi: HTTP $CODE"
  fi
  exit 1
fi
printf '%s' "${BODY%$'\n'*}" | python3 -c '
import json, os, sys, urllib.request
def get(url):
    req = urllib.request.Request(url)
    if os.environ.get("GITHUB_TOKEN"):
        req.add_header("Authorization", "Bearer " + os.environ["GITHUB_TOKEN"])
    return json.load(urllib.request.urlopen(req))
sha, api = sys.argv[1], sys.argv[2]
runs = [r for r in json.load(sys.stdin)["workflow_runs"] if r["head_sha"].startswith(sha)]
if not runs: print(f"{sha}: CI run hali yo‘q (push qilinganmi?)"); sys.exit()
for r in runs:
    mark = {"success": "✅", "failure": "❌", None: "⏳"}.get(r["conclusion"], r["conclusion"])
    name, status, url, rid = r["name"], r["status"], r["html_url"], r["id"]
    print(f"{mark} {name:<8} {status:<11} {url}")
    if r["conclusion"] == "failure":
        for j in get(f"{api}/runs/{rid}/jobs")["jobs"]:
            for st in j["steps"]:
                if st["conclusion"] == "failure":
                    job, step = j["name"], st["name"]
                    print(f"     └ {job}: {step}")
' "$SHA" "$API"
