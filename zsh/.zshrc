# JAVA_HOME / Gradle / Maven / Kotlin are provided by mise (activated below)
autoload -Uz add-zsh-hook

typeset -U path PATH
path=(
  $HOME/Library/pnpm
  /opt/homebrew/bin
  /opt/homebrew/sbin
  ${BUN_INSTALL:-$HOME/.bun}/bin
  /usr/local/sbin
  /sbin
  $HOME/.yarn/bin
  $HOME/.config/yarn/global/node_modules/.bin
  $path
  ~/bin
)
export PATH

# --- nvm: lazy load (node/npm/npx come from mise; nvm stays available on demand)
export NVM_DIR="$HOME/.nvm"
nvm() {
  unset -f nvm
  [ -s "/opt/homebrew/opt/nvm/nvm.sh" ] && . "/opt/homebrew/opt/nvm/nvm.sh"
  nvm "$@"
}

if [ -f ~/.aliases ]; then
  . ~/.aliases
fi

# company/project-specific aliases, machine-local, not tracked in dotfiles
if [ -f ~/.aliases_company ]; then
  . ~/.aliases_company
fi

# --- fzf ---------------------------------
if [ -f ~/.fzf.zsh ]; then
  _load_fzf_once() { source ~/.fzf.zsh; add-zsh-hook -d precmd _load_fzf_once }
  add-zsh-hook precmd _load_fzf_once
fi

# --- Docker completions ---------------------------------
fpath=(~/.docker/completions $fpath)
autoload -Uz compinit
# own dump path avoids recomputation. The insecure-directory check (compaudit,
# ~20ms) runs only when the dump is older than 24h; otherwise -C skips it.
ZSH_COMPDUMP="${ZDOTDIR:-$HOME}/.zcompdump-$ZSH_VERSION"
_fresh_dump=( "$ZSH_COMPDUMP"(N.mh-24) )  # bare glob qualifier: regular file, modified <24h ago
if (( $#_fresh_dump )); then
  compinit -C -d "$ZSH_COMPDUMP"
else
  compinit -d "$ZSH_COMPDUMP" && touch "$ZSH_COMPDUMP"
fi
unset _fresh_dump

# --- Bun completions ----------------------------------
[ -s ~/.bun/_bun ] && source ~/.bun/_bun

# disable telemetry transfers
export DO_NOT_TRACK=true
export NEXT_TELEMETRY_DISABLED=1
export GH_TELEMETRY=false

# portless
export PORTLESS_HTTPS=1
export PORTLESS_TLD=test

# git branch name in prompt (registered via hook so it coexists with fzf's precmd)
autoload -Uz vcs_info
add-zsh-hook precmd vcs_info
zstyle ':vcs_info:git:*' formats ' (%b)'
setopt PROMPT_SUBST
PROMPT='%n@%m %~${vcs_info_msg_0_} %# '

export DOCKER_HOST="unix://$HOME/.colima/default/docker.sock"
export HOMEBREW_NO_ENV_HINTS=1
export PNPM_HOME="$HOME/Library/pnpm"

# GitHub token for tenv/mise release lookups (avoids API rate limits).
# Deliberately here and not in .zshenv: .zshenv runs before path_helper adds
# Homebrew to PATH, so gh is not found there, and a token set that early would
# be inherited by every non-interactive shell.
#
# Fetched lazily: `gh auth token` costs 25-50ms, so instead of paying that on
# every shell start, a preexec hook fetches it the first time a command line
# mentions one of the tools that need it, then removes itself.
#
# Only exported when gh really hands one over — an expired login makes
# `gh auth token` print nothing, and an empty GITHUB_TOKEN is worse than none
# (tools treat it as "authenticated" and then get a 401).
_lazy_gh_token() {
  [[ "$1" == *(mise|tenv|terraform|tofu|terragrunt)* ]] || return 0
  add-zsh-hook -d preexec _lazy_gh_token
  if [[ -z "$GITHUB_TOKEN" ]] && command -v gh >/dev/null 2>&1; then
    local _gh_token="$(gh auth token 2>/dev/null)"
    [[ -n "$_gh_token" ]] && export GITHUB_TOKEN="$_gh_token"
  fi
  [[ -n "$GITHUB_TOKEN" ]] && : "${TENV_GITHUB_TOKEN:=$GITHUB_TOKEN}" && export TENV_GITHUB_TOKEN
}
if [[ -n "$GITHUB_TOKEN" ]]; then
  : "${TENV_GITHUB_TOKEN:=$GITHUB_TOKEN}"; export TENV_GITHUB_TOKEN
else
  add-zsh-hook preexec _lazy_gh_token
fi

# mise: polyglot version manager (Java, Gradle, Maven, Kotlin, ...)
command -v mise >/dev/null && eval "$(mise activate zsh)"

# pipx
export PATH="$PATH:$HOME/.local/bin"
