# zinit と zsh プラグインの設定

#--------------------------------------------------------------#
##        zinit                                               ##
#--------------------------------------------------------------#
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"
if [[ ! -d $ZINIT_HOME ]]; then
  mkdir -p "$(dirname $ZINIT_HOME)"
  git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi
source "${ZINIT_HOME}/zinit.zsh"

#--------------------------------------------------------------#
##        Powerlevel10k                                       ##
#--------------------------------------------------------------#
zinit ice depth=1
zinit light romkatv/powerlevel10k
[[ -f ~/.p10k.zsh ]] && source ~/.p10k.zsh

#--------------------------------------------------------------#
##        Plugins                                             ##
#--------------------------------------------------------------#
# シンタックスハイライト
zinit light zdharma-continuum/fast-syntax-highlighting

# 補完強化
zinit light zsh-users/zsh-completions

fd() {
  local dir
  dir=$(find ${1:-.} -type d -print 2> /dev/null | fzf +m) &&
  cd "$dir"
}

# Make directories more readable on dark backgrounds
LS_COLORS=$(echo $LS_COLORS | sed "s/di=01;34/di=01;36/g")
export LS_COLORS
