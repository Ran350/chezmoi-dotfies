#!/bin/bash
# インストール後の状態を検証する。1つでも失敗したら最後に exit 1
set -uo pipefail
export PATH="/opt/homebrew/bin:$HOME/.local/bin:$PATH"
# 検証中に mise が不足分を自動で入れて、失敗を隠さないようにする
export MISE_EXEC_AUTO_INSTALL=0 MISE_NOT_FOUND_AUTO_INSTALL=0
cd "$HOME" || exit 1

failed=0
check() {
    local name=$1 out
    shift
    if out=$("$@" 2>&1); then
        echo "ok   $name: $(head -n 1 <<<"$out")"
    else
        echo "FAIL $name"
        echo "$out" | tail -n 20
        failed=1
    fi
}

echo "## dotfiles"
check "適用後に差分がない" chezmoi verify --source "$GITHUB_WORKSPACE"
skills_generated() {
    (cd "$HOME/.config/rulesync" && mise exec -- rulesync generate --check) || return 1
    local s
    for s in .claude/skills/security-audit .agents/skills/security-audit .claude/skills/humanizer-ja .agents/skills/humanizer-ja; do
        [ -s "$HOME/$s/SKILL.md" ] || { echo "$s がない"; return 1; }
    done
}
check "skill が Claude と Codex に生成されている" skills_generated
check "git config" git config --global --get user.name

echo "## mise"
no_missing() {
    local missing
    missing=$(mise ls --global --missing --no-header) || return 1
    [ -z "$missing" ] || { echo "$missing"; return 1; }
}
check "未インストールのツールがない" no_missing

echo "## 実行できるか"
for c in bat claude difit fzf gh ghq git-lfs jq lsd node pnpm prek rg rulesync uv; do
    check "$c" mise exec -- "$c" --version
done
check go mise exec -- go version
check ni mise exec -- which ni

if [ "$(uname)" = Darwin ]; then
    echo "## Homebrew"
    check "Brewfile" brew bundle check --no-upgrade --verbose --file="$HOME/.config/brewfile/Brewfile"
fi

echo "## zsh"
# 初回は zinit がプラグインを取得するので、2回目の起動を検証する
zsh -ic exit >/dev/null 2>&1 </dev/null
clean_start() {
    local out
    out=$(zsh -ic 'command -v node; alias cat ls rm; whence fd p10k >/dev/null || exit 1' 2>&1 </dev/null) || { echo "$out"; return 1; }
    if grep -Ei 'command not found|no such file|parse error' <<<"$out"; then return 1; fi
    grep -q '/mise/' <<<"$out" || { echo "mise の node が PATH にない: $out"; return 1; }
}
check "エラーなしで起動する" clean_start

exit "$failed"
