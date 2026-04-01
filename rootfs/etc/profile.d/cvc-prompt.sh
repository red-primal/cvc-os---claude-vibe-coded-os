#!/bin/bash
# CVC OS - Shell environment + prompt
# /etc/profile.d/cvc-prompt.sh

# ── Colors ────────────────────────────────────────────────────────────────────
_CVC_RESET='\[\033[00m\]'
_CVC_RED='\[\033[0;31m\]'
_CVC_GREEN='\[\033[0;32m\]'
_CVC_YELLOW='\[\033[1;33m\]'
_CVC_BLUE='\[\033[0;34m\]'
_CVC_CYAN='\[\033[0;36m\]'
_CVC_WHITE='\[\033[1;37m\]'
_CVC_BOLD='\[\033[1m\]'

# ── Git branch helper ─────────────────────────────────────────────────────────
_cvc_git_branch() {
  local branch
  branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
  [ -n "$branch" ] && echo " (${branch})"
}

# ── Exit code indicator ───────────────────────────────────────────────────────
_cvc_exit_indicator() {
  local code=$?
  if [ $code -eq 0 ]; then
    echo -n "❯"
  else
    echo -n "✗(${code})❯"
  fi
}

# ── Prompt ────────────────────────────────────────────────────────────────────
_cvc_build_prompt() {
  local EXIT=$?
  local indicator
  local git_info

  git_info=$(_cvc_git_branch)

  if [ $EXIT -eq 0 ]; then
    indicator="${_CVC_GREEN}❯${_CVC_RESET}"
  else
    indicator="${_CVC_RED}✗(${EXIT})❯${_CVC_RESET}"
  fi

  # Root gets red username, others get green
  if [ "$EUID" -eq 0 ]; then
    local user_color="${_CVC_RED}"
  else
    local user_color="${_CVC_GREEN}"
  fi

  PS1="${user_color}\u${_CVC_RESET}${_CVC_WHITE}@${_CVC_RESET}${_CVC_CYAN}\h${_CVC_RESET} ${_CVC_BLUE}\w${_CVC_RESET}${_CVC_YELLOW}${git_info}${_CVC_RESET}\n${indicator} "
}

PROMPT_COMMAND='_cvc_build_prompt'

# ── Environment defaults ──────────────────────────────────────────────────────
export EDITOR=vim
export VISUAL=vim
export PAGER=less
export LESS='-R --quit-if-one-screen --no-init'
export HISTSIZE=10000
export HISTFILESIZE=20000
export HISTCONTROL=ignoreboth:erasedups
export HISTTIMEFORMAT="%F %T  "
export TERM=xterm-256color
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

# ── PATH additions ────────────────────────────────────────────────────────────
export PATH="$PATH:/usr/local/bin:/usr/local/sbin:$HOME/.local/bin:$HOME/bin"

# Go
[ -d /usr/local/go/bin ] && export PATH="$PATH:/usr/local/go/bin"
[ -d "$HOME/go/bin" ]    && export PATH="$PATH:$HOME/go/bin"
export GOPATH="$HOME/go"

# Rust
[ -f "$HOME/.cargo/env" ] && source "$HOME/.cargo/env"

# Java
if [ -z "$JAVA_HOME" ]; then
  for jpath in /usr/lib/jvm/java-21-openjdk-amd64 /usr/lib/jvm/java-21-openjdk /usr/lib/jvm/default-java; do
    [ -d "$jpath" ] && export JAVA_HOME="$jpath" && break
  done
fi
[ -n "$JAVA_HOME" ] && export PATH="$PATH:$JAVA_HOME/bin"

# ── Useful aliases ────────────────────────────────────────────────────────────
alias ls='ls --color=auto -h'
alias ll='ls -alFh --color=auto'
alias la='ls -Ah --color=auto'
alias l='ls -CFh --color=auto'
alias grep='grep --color=auto'
alias diff='diff --color=auto'
alias ip='ip --color=auto'
alias mkdir='mkdir -pv'
alias cp='cp -iv'
alias mv='mv -iv'
alias rm='rm -Iv'
alias df='df -h'
alias free='free -h'
alias top='btop 2>/dev/null || htop 2>/dev/null || top'
alias vi='vim'
alias cls='clear'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# bat as cat if available
command -v bat  >/dev/null 2>&1 && alias cat='bat --style=plain'
command -v batcat >/dev/null 2>&1 && alias cat='batcat --style=plain'

# fd as find if available
command -v fd   >/dev/null 2>&1 && alias find='fd'

# ripgrep as grep if available
command -v rg   >/dev/null 2>&1 && alias grep='rg'

# Quick system management
alias svc='systemctl'
alias jctl='journalctl'
alias ports='ss -tulnp'
alias myip='curl -s ifconfig.me && echo'
alias pubip='curl -s https://ipinfo.io/ip && echo'
alias update='cvc update'
alias health='cvc health'

# ── fzf integration ───────────────────────────────────────────────────────────
if command -v fzf >/dev/null 2>&1; then
  [ -f /usr/share/bash-completion/completions/fzf ] && \
    source /usr/share/bash-completion/completions/fzf
  export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border --color=16'
  export FZF_CTRL_T_OPTS="--preview 'head -50 {}'"
fi

# ── bash completion ───────────────────────────────────────────────────────────
if [ -f /usr/share/bash-completion/bash_completion ]; then
  source /usr/share/bash-completion/bash_completion
elif [ -f /etc/bash_completion ]; then
  source /etc/bash_completion
fi
