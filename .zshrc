### Oh-my-zsh and oh-my-zsh plugin stuff ###

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
#ZSH_THEME="robbyrussell"
ZSH_THEME="powerlevel10k/powerlevel10k"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Disable Y/n update prompt when starting terminal
# Auto-update is enabled at line 35 of this file
DISABLE_UPDATE_PROMPT="true"

## Plugin stuff starts here
# Would you like to use another custom folder than $ZSH/custom?
ZSH_CUSTOM=$HOME/.oh-my-zsh_custom

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(git
	 autoupdate
	 zsh-autosuggestions
)

# Conditionally load macports plugin only if port command is available
(( $+commands[port] )) && plugins+=( macports )

## Plugin configurations
# Autoupdate
ZSH_CUSTOM_AUTOUPDATE_QUIET=true
ZSH_CUSTOM_AUTOUPDATE_NUM_WORKERS=8

# Source oh-my-zsh, should always go after plugin configuration, so variables are taken into account
source $ZSH/oh-my-zsh.sh

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='nvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch $(uname -m)"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

### End of oh-my-zsh and oh-my-zsh plugin stuff ###

# Create config alias for the dotfiles repo
alias config='/usr/bin/git --git-dir=$HOME/.dotfiles/ --work-tree=$HOME'

# Private dotfiles: second bare repo over $HOME for Coolblue-internal Claude context
# (~/.claude/CLAUDE.private.md + per-project memory). See ~/.claude/DOTFILES-PRIVATE.md.
alias config-private='/usr/bin/git --git-dir=$HOME/.dotfiles-private/ --work-tree=$HOME'

# Commit & push BOTH dotfiles repos in one go.
# Public: stages tracked changes only (new files stay opt-in — that's the leak guardrail).
# Private: stages tracked changes, and force-re-adds its owned paths so newly-created project memory is captured.
config-sync() {
  local msg="${1:-dotfiles sync}"
  echo "→ public dotfiles"
  config add -u && config commit -m "$msg" && config push
  echo "→ private dotfiles"
  config-private add -u && config-private add -f "$HOME/.claude/CLAUDE.private.md" "$HOME/.claude/DOTFILES-PRIVATE.md" \
    "$HOME/.claude/.guardrail/pre-commit" "$HOME"/.claude/projects/*/memory \
    && config-private commit -m "$msg" && config-private push
}


# User-local MacPorts (non-admin install in ~/macports)
if [[ -d "$HOME/macports/bin" ]]; then
  export PATH="$HOME/macports/bin:$HOME/macports/sbin:$PATH"
fi

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

export PATH="$HOME/scripts:$PATH"

export PATH="$HOME/.npm-global/bin:$PATH"

export PATH="$HOME/.local/bin:$PATH"

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"


# Set claude code package manager preference
export CLAUDE_PACKAGE_MANAGER=bun

# Wrapper around `bunx skills` that auto-tracks installs in ~/Skillfile
skills() {
  local skillfile="$HOME/Skillfile"

  # Custom subcommands (don't pass to bunx)
  if [[ "$1" == "dump" ]]; then
    ls "$HOME/.agents/skills/" 2>/dev/null | sort
    return
  elif [[ "$1" == "restore" ]]; then
    if [[ ! -f "$skillfile" ]]; then
      echo "No Skillfile found at $skillfile" >&2
      return 1
    fi
    while read -r ref; do
      echo "Installing skill: $ref"
      bunx skills add ${=ref} -y </dev/null
    done < <(grep -v '^\s*#' "$skillfile" | grep -v '^\s*$')
    return
  fi

  bunx skills "$@"
  local exit_code=$?

  # Track successful installs (only the package ref, i.e. the first
  # positional arg after "add" - later args may be flags like --skill/--agent
  # or their values, none of which are valid restore references on their own)
  if [[ $exit_code -eq 0 && "$1" == "add" ]]; then
    shift
    local pkg="$1"
    if [[ -n "$pkg" && "$pkg" != -* ]]; then
      grep -qxF "$pkg" "$skillfile" 2>/dev/null || echo "$pkg" >> "$skillfile"
    fi
  fi

  return $exit_code
}

# Set bin folder for claude-remote
export PATH="$HOME/bin:$PATH"

# Claude Code helper scripts (~/.claude/bin)
export PATH="$HOME/.claude/bin:$PATH"

# Claude Code with the live talker's tell_talker channel (a-genai-i #87): /live then reaches this
# session as a channel instead of through the inbox socket. One Enter on the dev-channels warning
# per launch. A separate name, so plain `claude`, `claude -p` (pulse) and agent-launched sessions
# are untouched; /live still works from them, through the inbox socket.
alias claude-live='claude --dangerously-load-development-channels server:tell_talker'

# rm-safely - Safe rm command
source "$HOME/.rm-safely" >/dev/null 2>&1

# Homebrew (user-local install in ~/homebrew, or system-wide)
if [[ -f "$HOME/homebrew/bin/brew" ]]; then
  eval "$($HOME/homebrew/bin/brew shellenv)"
  export HOMEBREW_CASK_OPTS="--appdir=~/Applications"
elif [[ -f /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -f /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

## Coolblue settings

export PATH="$HOME/.docker/bin:$PATH"

# Google Cloud SDK
if [[ -f "$HOME/google-cloud-sdk/path.zsh.inc" ]]; then
  source "$HOME/google-cloud-sdk/path.zsh.inc"
fi
if [[ -f "$HOME/google-cloud-sdk/completion.zsh.inc" ]]; then
  source "$HOME/google-cloud-sdk/completion.zsh.inc"
fi

# Glean CLI completions
# Sources fresh from the binary each startup, so it always tracks the installed version.
# If shell startup feels slow, switch to a cached file instead:
#   glean completion zsh > ~/.oh-my-zsh_custom/completions/_glean   (picked up via fpath, zero startup cost)
(( $+commands[glean] )) && source <(glean completion zsh)

# ==== Local Airflow settings (Marketing / planet venus) ====
export PLANET_NAME=venus
export LOCAL_AIRFLOW_TEAM_FOLDER=webandapp
export LOCAL_AIRFLOW_GCP_PROJECT=coolblue-webandapp-dev

# SSH key location for GitHub
export GH_SSH_KEY_PATH="$HOME/.ssh/id_ed25519"

# Start SSH agent if it's not already running
if [[ -z "$SSH_AUTH_SOCK" ]]; then
  eval "$(ssh-agent -s)" > /dev/null
fi

# Google Cloud SDK config folder
export CLOUDSDK_CONFIG="$HOME/.config/gcloud"

# VS Code 'code' command on macOS (nice-to-have)
export PATH="$PATH:/Applications/Visual Studio Code.app/Contents/Resources/app/bin"

# opencode
if [[ -d "$HOME/.opencode/bin" ]]; then
  export PATH="$HOME/.opencode/bin:$PATH"
fi

# DBT env variables
export DBT_TEAM=webandapp
export DBT_ENV=development



# Claude Code's Bash tool evals commands through a snapshot of this config.
# Unset nomatch there so an unmatched glob degrades to a literal (bash-style)
# instead of hard-aborting the whole command (claude-code#67146).
# Interactive shells keep zsh's default nomatch behavior.
if [[ -n "$CLAUDECODE" ]]; then
  unsetopt nomatch
fi

# Load secrets not tracked in dotfiles
[ -f ~/.secrets ] && source ~/.secrets

export PATH="$HOME/.bq-wrapper:$PATH"
export PATH="$HOME/.cargo/bin:$PATH"


#autoload -U zkbd
#[[ -n "$TERMINAL_EMULATOR" || -n "$ITERM_PROFILE" ]] && {
#  # Initialize Zsh line-editor native mouse controls
#  if [[ -n "$ZSH_VERSION" ]]; then
#    autoload -Uz xterm-mouse-widget
#    xterm-mouse-widget
#  fi
#}

# CB_GITHUB_AUTOMATION_PACKAGES_PAT lives in ~/.secrets (sourced above) —
# this file is tracked by the PUBLIC dotfiles repo, never put a token here.
