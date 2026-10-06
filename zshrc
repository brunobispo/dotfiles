export ZSH="$HOME/.oh-my-zsh"
export EDITOR='nvim'

# Oh My Zsh
plugins=(git docker-compose)
source $ZSH/oh-my-zsh.sh

# Theme
eval "$(oh-my-posh init zsh --config '~/.bbispo.omp.json')"

# Android
# export ANDROID_HOME=$HOME/Library/Android/sdk
# export PATH=$PATH:$ANDROID_HOME/emulator
# export PATH=$PATH:$ANDROID_HOME/platform-tools

# Poetry
export PATH=$PATH:$HOME/.local/bin

# Secrets
. ~/.secrets 2>/dev/null || true
export PATH="$HOME/.local/bin:$PATH"

# sst
export PATH=/Users/brunobispo/.sst/bin:$PATH

# SSH
export LC_CTYPE=en_US.UTF-8

ask() { claude --system-prompt 'CRITICAL: Output ONLY the executable shell command that fulfills the request. Do NOT use markdown code blocks (\`\`\`). Do NOT include an explanation, greetings, trailing spaces, or notes. Output exactly the raw text needed to run in the terminal, nothing else.' -p "$@" }

fjl() { jq -Rr '. as $raw | try (fromjson | "\(.["@timestamp"]) [\(.level)] \(.message)\(if .stack_trace then "\n" + .stack_trace else "" end)") catch $raw' }

ktf() { git diff --name-only --diff-filter=ACMR "$(git merge-base HEAD origin/main)" HEAD -- '*.kt' '*.kts' | xargs ktlint --format }

export PATH="$HOME/bin:$PATH"

. "$HOME/.local/bin/env"

export PATH="$HOME/.local/bin:$PATH"

export DOCKER_HOST="unix://$HOME/.colima/default/docker.sock"

# safe-chain: ensure binary is found before asdf/mise shims
export PATH="/Users/bbispo/.safe-chain/bin:$PATH"
source ~/.safe-chain/scripts/init-posix.sh # Safe-chain Zsh initialization script

# claude
export CLAUDE_CODE_DISABLE_AGENT_VIEW=1

# greptile
#export NODE_OPTIONS=--use-system-ca

eval "$(/Users/bbispo/.local/bin/mise activate zsh)" # added by https://mise.run/zsh
source /Users/bbispo/workspace/integrations/workspace.zsh

# Optional configuration from the sibling work dotfiles project.
if [[ -f "${WORK_DOTFILES_DIR:-$HOME/work-dotfiles}/zshrc" ]]; then
  source "${WORK_DOTFILES_DIR:-$HOME/work-dotfiles}/zshrc"
fi
