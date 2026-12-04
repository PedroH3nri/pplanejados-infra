#!/usr/bin/env bash
# Aplica as regras de branch (regra 1) nos quatro repositórios via GitHub rulesets.
# Uso: ./scripts/protect-branches.sh   (precisa do gh autenticado com permissão de admin)
# Aprovação de review fica em 0 porque hoje só há um dev (não dá para aprovar o próprio PR).
# Quando entrar mais gente, troque o 0 do main por 1.
# Obs.: em repositório privado de conta pessoal, rulesets exigem GitHub Pro.
set -euo pipefail

OWNER="PedroH3nri"
REPOS=(pplanejados-back pplanejados-front-app pplanejados-front-site pplanejados-infra)

ruleset() {
  local name="$1" branch="$2" approvals="$3"
  cat <<JSON
{
  "name": "$name",
  "target": "branch",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["refs/heads/$branch"], "exclude": [] } },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" },
    { "type": "pull_request", "parameters": {
        "required_approving_review_count": $approvals,
        "dismiss_stale_reviews_on_push": true,
        "require_code_owner_review": $( [ "$approvals" -gt 0 ] && echo true || echo false ),
        "require_last_push_approval": false,
        "required_review_thread_resolution": true } },
    { "type": "required_status_checks", "parameters": {
        "strict_required_status_checks_policy": true,
        "required_status_checks": [
          { "context": "Fluxo de branches" },
          { "context": "Segredos (gitleaks)" },
          { "context": "SAST (semgrep)" },
          { "context": "Vulnerabilidades e misconfig (trivy)" } ] } }
  ]
}
JSON
}

for repo in "${REPOS[@]}"; do
  gh api -X PUT "repos/$OWNER/$repo/vulnerability-alerts" >/dev/null && echo "$repo: Dependabot alerts on"
  gh api -X PUT "repos/$OWNER/$repo/automated-security-fixes" >/dev/null && echo "$repo: Dependabot security updates on"
  ruleset "pre-develop" pre-develop 0 | gh api -X POST "repos/$OWNER/$repo/rulesets" --input - >/dev/null && echo "$repo: pre-develop protegida"
  ruleset "develop (staging)" develop 0 | gh api -X POST "repos/$OWNER/$repo/rulesets" --input - >/dev/null && echo "$repo: develop protegida"
  ruleset "main (produção)" main 0 | gh api -X POST "repos/$OWNER/$repo/rulesets" --input - >/dev/null && echo "$repo: main protegida"
done
