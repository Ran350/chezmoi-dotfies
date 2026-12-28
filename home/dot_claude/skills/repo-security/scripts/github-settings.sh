#!/usr/bin/env bash
# GitHub リポジトリのセキュリティ設定を点検・適用する（gh の管理者権限が必要）
#   github-settings.sh audit   OWNER/REPO
#   github-settings.sh apply   OWNER/REPO            … ブランチ保護以外
#   github-settings.sh protect OWNER/REPO CHECK...   … デフォルトブランチの保護
set -euo pipefail

usage() { sed -n '3,5p' "$0" >&2; exit 2; }
[ $# -ge 2 ] || usage
cmd=$1 repo=$2
shift 2
api="repos/$repo"
failed=0

# gh の出力からエラー理由だけを取り出す
reason() { printf '%s\n' "$1" | sed -n 's/.*gh: //p' | tail -n 1; }

# 読めなかった項目を「無効」と取り違えないよう、値とエラーを分けて出す
show() {
  local label=$1 path=$2 filter=$3 out
  if out=$(gh api "$path" --jq "$filter" 2>&1); then
    printf '%-24s %s\n' "$label" "${out:-（なし）}"
  else
    printf '%-24s 取得できず: %s\n' "$label" "$(reason "$out")"
  fi
}

put() {
  local label=$1 method=$2 path=$3 body=${4:-} out
  if out=$(if [ -n "$body" ]; then printf '%s' "$body" | gh api -X "$method" "$path" --input -; else gh api -X "$method" "$path"; fi 2>&1); then
    echo "OK  $label"
  else
    echo "NG  $label: $(reason "$out")"
    failed=1
  fi
}

audit() {
  show "公開範囲" "$api" '.visibility'
  show "自動マージ" "$api" '.allow_auto_merge'
  show "secret scanning 等" "$api" '.security_and_analysis // {} | to_entries | map("\(.key)=\(.value.status)") | join(" ")'
  show "Dependabot alerts" "$api/vulnerability-alerts" '"enabled"'
  show "非公開の脆弱性報告" "$api/private-vulnerability-reporting" '.enabled'
  show "CodeQL default setup" "$api/code-scanning/default-setup" '.state'
  show "Actions の許可範囲" "$api/actions/permissions" 'tojson'
  show "許可する action" "$api/actions/permissions/selected-actions" 'tojson'
  show "GITHUB_TOKEN の既定" "$api/actions/permissions/workflow" 'tojson'
  show "fork PR の承認" "$api/actions/permissions/fork-pr-contributor-approval" '.approval_policy'
  local branch
  branch=$(gh api "$api" --jq .default_branch)
  show "旧ブランチ保護" "$api/branches/$branch/protection" '{checks: .required_status_checks.contexts, admins: .enforce_admins.enabled, force_push: .allow_force_pushes.enabled} | tojson'
  show "$branch に効くルール" "$api/rules/branches/$branch" 'map(.type) | join(" ")'
  show "共同編集者" "$api/collaborators" 'map("\(.login):\(.role_name)") | join(" ")'
  show "deploy key" "$api/keys" 'map("\(.title)(read_only=\(.read_only))") | join(" ")'
  show "webhook" "$api/hooks" 'map(.config.url | split("?")[0]) | join(" ")'
  show "secret 名" "$api/actions/secrets" '.secrets | map(.name) | join(" ")'
  show "未対応の alert" "$api/dependabot/alerts?state=open" 'length'
}

apply() {
  local visibility
  visibility=$(gh api "$api" --jq .visibility)
  put "Dependabot alerts" PUT "$api/vulnerability-alerts"
  put "Dependabot security updates" PUT "$api/automated-security-fixes"
  put "Actions: 許可範囲と SHA 固定" PUT "$api/actions/permissions" '{"enabled":true,"allowed_actions":"selected","sha_pinning_required":true}'
  put "Actions: GitHub 公式のみ" PUT "$api/actions/permissions/selected-actions" '{"github_owned_allowed":true,"verified_allowed":false,"patterns_allowed":[]}'
  put "GITHUB_TOKEN: 読み取り専用" PUT "$api/actions/permissions/workflow" '{"default_workflow_permissions":"read","can_approve_pull_request_reviews":false}'
  if [ "$visibility" = public ]; then
    put "secret scanning と push protection" PATCH "$api" '{"security_and_analysis":{"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}}'
    put "非公開の脆弱性報告" PUT "$api/private-vulnerability-reporting"
    put "fork PR: 外部は全員承認制" PUT "$api/actions/permissions/fork-pr-contributor-approval" '{"approval_policy":"all_external_contributors"}'
    put "CodeQL default setup" PATCH "$api/code-scanning/default-setup" '{"state":"configured"}'
  else
    echo "--  secret scanning / CodeQL / 非公開の脆弱性報告: public 以外のため対象外"
  fi
}

protect() {
  [ $# -ge 1 ] || usage
  local branch existing checks="" c
  branch=$(gh api "$api" --jq .default_branch)
  # 二重の保護は原因の追いにくいマージ不能を生むので、既存があれば触らない
  existing=$(gh api "$api/rules/branches/$branch" --jq 'length')
  if [ "$existing" != 0 ] || [ "$(gh api "$api/branches/$branch" --jq .protected)" = true ]; then
    echo "NG  $branch は保護済み。audit で内容を確認し、既存の設定を直してください"
    exit 1
  fi
  for c in "$@"; do
    case $c in *[\"\\]*) echo "NG  チェック名に使えない文字: $c"; exit 1 ;; esac
    # 15368 = GitHub Actions。ほかのアプリが同名のチェックで通すのを防ぐ
    checks="$checks${checks:+,}{\"context\":\"$c\",\"integration_id\":15368}"
  done
  put "ルールセット Protect $branch" POST "$api/rulesets" '{"name":"Protect '"$branch"'","target":"branch","enforcement":"active","bypass_actors":[],"conditions":{"ref_name":{"include":["~DEFAULT_BRANCH"],"exclude":[]}},"rules":[{"type":"deletion"},{"type":"non_fast_forward"},{"type":"pull_request","parameters":{"required_approving_review_count":0,"dismiss_stale_reviews_on_push":false,"require_code_owner_review":false,"require_last_push_approval":false,"required_review_thread_resolution":false}},{"type":"required_status_checks","parameters":{"strict_required_status_checks_policy":false,"required_status_checks":['"$checks"']}}]}'
}

case $cmd in
  audit) audit ;;
  apply) apply ;;
  protect) protect "$@" ;;
  *) usage ;;
esac
exit "$failed"
