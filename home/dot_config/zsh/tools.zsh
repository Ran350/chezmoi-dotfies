# External tools initialization

#--------------------------------------------------------------#
##        Homebrew (macOS)                                    ##
#--------------------------------------------------------------#
if [[ "$OSTYPE" == darwin* ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

#--------------------------------------------------------------#
##        mise (runtime version manager)                      ##
#--------------------------------------------------------------#
if command -v mise &>/dev/null; then
    eval "$(mise activate zsh)"
fi
