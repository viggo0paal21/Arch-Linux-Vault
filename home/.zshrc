# ~/.zshrc
#


# --- History (wird zwischen allen Terminals geteilt) ---
HISTFILE=~/.local/state/zsh/history
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE

# --- Komfort ---
setopt AUTO_CD               # nur Ordnername tippen = hineinwechseln
setopt CORRECT               # "Meintest du ...?" bei Tippfehlern
setopt INTERACTIVE_COMMENTS

# --- Tab-Vervollständigung mit Menü, Groß/Klein egal ---
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'

# --- Tasten: Pos1, Ende, Entf, Strg+Pfeile ---
bindkey -e
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[[3~' delete-char
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word

# --- Schutz vor rm-Unfällen ---
alias rm='rm --preserve-root=all'
alias sudo='sudo '

# --- Aus der .bashrc übernommen ---
alias grep='grep --color=auto'
export MOZ_ENABLE_WAYLAND=0
export MANGOHUD=1
export PATH="$HOME/.local/bin:$PATH"

# --- which look is on (rice glass / rice flat writes it) ---
RICE_LOOK=""
[[ -r ~/.local/share/rice-switch/current ]] && RICE_LOOK=$(<~/.local/share/rice-switch/current)

# --- Starship-Prompt (glass only) ---
if [[ $RICE_LOOK != flat ]]; then
  eval "$(starship init zsh)"
fi

# --- Plugins (Syntax-Highlighting muss ganz am Ende stehen) ---
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Unbekannte Befehle rot, aber nicht fett (gleiche Schrift wie der Rest)
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=9'


# --- Moderne Befehle ---
alias ls='eza --icons --group-directories-first'
alias ll='eza -l --icons --git --group-directories-first'
alias tree='eza --tree --icons'

# --- Nur gültige Befehle in die History ---
zshaddhistory() {
  local line=${1%%$'\n'}
  local cmd=${line%% *}
  [[ -z $cmd ]] && return 1                  # leere Zeilen nicht speichern
  whence "$cmd" > /dev/null 2>&1 || return 1 # unbekannter Befehl: nicht speichern
  return 0
}

# opencode
export PATH=/home/viggo/.opencode/bin:$PATH

alias ff='fastfetch -c ff'


alias fetch='fetch --infinite --no-info --rotate-y --no-color'






# prompt: viggo@archlinux ~/folder ❯ (flat only)
if [[ $RICE_LOOK == flat ]]; then
  PROMPT='%F{7}%n@%m%f %F{8}% '
fi










if [[ $RICE_LOOK == flat ]]; then
  # ff that always fits the window:
  #   wide enough             -> logo left of the text
  #   narrow but tall enough  -> logo above the text
  #   too small for that      -> text only
  #   tiny (under 8 lines)    -> nothing, just the prompt
    _ff_draw() {
    if (( LINES < 8 )); then
      return 0
    elif (( COLUMNS >= 53 )); then
      fastfetch -c ff --logo-position left
    elif (( LINES >= 15 )); then
      fastfetch -c ff --logo-position top
    else
      fastfetch -c ff --logo none
    fi
  }
  _ff_draw

  # draw it again when the window size changes - but only as long as
  # nothing else was typed in this terminal (after that the window keeps its content)
  _ff_fresh=1
  _ff_done() { _ff_fresh=0 }
  autoload -Uz add-zsh-hook
  add-zsh-hook preexec _ff_done
  TRAPWINCH() {
    (( _ff_fresh )) || return 0
    clear
    _ff_draw
    zle && zle reset-prompt
  }
fi






ff


alias ls='eza --icons --group-directories-first --color=never'
alias ll='eza -l --icons --git --group-directories-first --color=never'
alias tree='eza --tree --icons --color=never'

