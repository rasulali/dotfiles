HISTFILE=~/.histfile
HISTSIZE=10000
SAVEHIST=10000
setopt HIST_IGNORE_ALL_DUPS

# Prompt
fpath+=("$HOME/.zsh/typewritten")
autoload -U promptinit; promptinit
prompt typewritten
TYPEWRITTEN_CURSOR="block"
TYPEWRITTEN_RELATIVE_PATH="home"

# Colors and completion
autoload -U colors && colors
autoload -Uz compinit bashcompinit
compinit
bashcompinit
zstyle ':completion:*' menu select
zmodload zsh/complist
_comp_options+=(globdots)

# Key bindings
bindkey "^[[1;5C" forward-word
bindkey "^[[1;5D" backward-word
bindkey -r '\e'

# Environment
export EDITOR=nvim
export OLLAMA_KEEP_ALIVE=60
export PATH="$HOME/.local/bin:$PATH"

setopt autocd

# eza / ls
if command -v eza >/dev/null 2>&1; then
  alias ls='eza --icons --group-directories-first --color=auto'
  alias ll='eza -lh --icons --group-directories-first --color=auto'
  alias la='eza -lha --icons --group-directories-first --color=auto'
else
  alias ls='ls --color=auto --group-directories-first'
  alias ll='ls -lh --color=auto --group-directories-first'
  alias la='ls -lha --color=auto --group-directories-first'
fi

alias so='source $HOME/.zshrc'
unalias nrs 2>/dev/null
nrs() {
  case "${1:-}" in
    --no-flake)
      shift
      sudo nixos-rebuild switch "$@"
      return
      ;;
    --dry)
      if (( $# != 1 )); then
        print -ru2 -- 'Usage: nrs --dry'
        return 2
      fi
      ;;
    -h|--help)
      print -r -- 'Usage: nrs [nixos-rebuild options] | nrs --dry | nrs --no-flake [nixos-rebuild options]'
      print -r -- '--dry refreshes the nixpkgs pin and copies the configuration to /etc/nixos without rebuilding.'
      return
      ;;
  esac

  local config_dir="$HOME/.dotfiles/nixos"
  local system_dir=/etc/nixos
  local file
  local -a config_files=(
    "$config_dir/configuration.nix"
    "$config_dir/flake.nix"
    "$config_dir/flake.lock"
  )

  for file in "${config_files[@]}"; do
    if [[ ! -f "$file" || ! -r "$file" ]]; then
      print -ru2 -- "nrs: missing or unreadable config file: $file"
      return 1
    fi
  done

  local update_config=${NIX_CONFIG-} github_token
  if (( $+commands[gh] )) && github_token=$(gh auth token --hostname github.com 2>/dev/null); then
    update_config+=$'\n'"extra-access-tokens = github.com/NixOS/nixpkgs=$github_token"
  fi

  local update_log update_status=0
  update_log=$(NIX_CONFIG="$update_config" nix flake update nixpkgs --refresh --flake "$config_dir" 2>&1) || update_status=$?
  if (( update_status != 0 )) && [[ "$update_log" == *'API rate limit exceeded'* ]]; then
    print -ru2 -- 'nrs: GitHub rate limit reached. Skipping the package update and using the existing flake.lock.'
  else
    [[ -z "$update_log" ]] || print -ru2 -- "$update_log"
    (( update_status == 0 )) || return "$update_status"
  fi
  sudo install -m 0644 -- "${config_files[@]}" "$system_dir/" || return

  if [[ "${1:-}" == --dry ]]; then
    return 0
  fi

  sudo nixos-rebuild switch --flake "${system_dir}#Polaris" "$@"
}
ngc() {
  local keep=7

  while (( $# )); do
    case "$1" in
      --keep|-k)
        if [[ -z "${2:-}" || ! "$2" == <-> ]]; then
          print -u2 'Usage: ngc [--keep COUNT]'
          return 2
        fi
        keep="$2"
        shift 2
        ;;
      --help|-h)
        print 'Usage: ngc [--keep COUNT]'
        print 'Default: keep the latest 7 system generations.'
        return 0
        ;;
      *)
        print -u2 'Usage: ngc [--keep COUNT]'
        return 2
        ;;
    esac
  done

  if (( keep < 1 )); then
    print -u2 'COUNT must be at least 1.'
    return 2
  fi

  if sudo nix-env --profile /nix/var/nix/profiles/system --delete-generations "+$keep"; then
    sudo nix-collect-garbage
  fi
}
alias untar='tar xvf'
alias rf='rm -rf'
alias mv='mv -i'
alias suv='sudo nvim'
alias vim='nvim'
alias vi='nvim'
alias v='nvim'
alias cp='cp -r'
alias t='tmux'

unzipf() {
  if [ -z "$1" ]; then
    echo "Usage: unzipf <file.zip> [target_dir]" >&2
    return 1
  fi

  local zipfile="$1"
  local folder="${2:-${zipfile%.zip}}"

  mkdir -p -- "$folder" || return 1
  command unzip "$zipfile" -d "$folder"
}
