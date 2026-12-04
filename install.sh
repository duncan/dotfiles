#!/bin/bash

# LINKS
#
# Existing files that aren't already links get moved aside rather than
# clobbered, so nothing is lost on a machine that's been set up by hand.

link() {
  local src="$DOTFILES/$1"
  local dest="$2"

  mkdir -p "$(dirname "$dest")"
  if [ -e "$dest" ] && [ ! -L "$dest" ] ; then
    local backup_dir backup
    backup_dir="$(mktemp -d "$dest.bak.XXXXXXXX")"
    backup="$backup_dir/${dest##*/}"
    mv "$dest" "$backup"
    echo "📦 Backed up $dest to $backup"
  fi
  ln -nfs "$src" "$dest"
}

install_links() {
  link editorconfig "$HOME/.editorconfig"
  link zshrc "$HOME/.zshrc"
  link zprofile "$HOME/.zprofile"
  link gitconfig "$HOME/.gitconfig"
  link gitignore "$HOME/.config/git/ignore"

  # Install desktop Zed settings on macOS.
  if [ "$(uname -s)" = "Darwin" ] ; then
    link zed.settings.json "$HOME/.config/zed/settings.json"
  fi
}

setup_nodesource() {
  local sources_dir="$1"
  # NodeSource uses deb822 now. Older installations use the .list format.
  if [ ! -f "$sources_dir/nodesource.sources" ] && [ ! -f "$sources_dir/nodesource.list" ] ; then
    curl -fsSL https://deb.nodesource.com/setup_current.x | sudo -E bash -
  fi
}

is_ubuntu_24() (
  local ID= VERSION_ID=
  [ -r "$1" ] && . "$1" && [[ "$ID" == ubuntu && "$VERSION_ID" == 24.* ]]
)

unsupported_platform() {
  echo "Full setup requires macOS 27 on Apple Silicon or Ubuntu 24.x. Use --links-only to install just the dotfiles." >&2
  exit 1
}

install_if_missing() {
  local name="$1" bin="$2" url="$3" shell="$4"

  if [ ! -x "$bin" ] ; then
    echo "📥 $name not found; installing it."
    if ! curl -fsSL "$url" | "$shell" ; then
      echo "$name installation failed. Rerun ./install.sh to retry." >&2
      return 1
    fi
  fi
}

# Allow the installer functions to be exercised with temporary directories.
if [[ "${BASH_SOURCE[0]}" != "$0" ]] ; then
  return
fi

set -e
set -o pipefail

DOTFILES="$(cd "$(dirname "$0")" && pwd -P)"

if [ "$#" -gt 0 ] ; then
  if [ "$#" -ne 1 ] || [ "$1" != "--links-only" ] ; then
    echo "Usage: $0 [--links-only]" >&2
    exit 2
  fi
  install_links
  exit 0
fi

# PACKAGES
#
# Homebrew on macOS, apt on Ubuntu. Keep the two lists in step with each
# other. Either way, rustup comes from the package manager and manages the
# toolchains itself.

case "$(uname -s)" in
  Darwin)
    [[ "$(uname -m)" == arm64 && "$(sw_vers -productVersion)" == 27.* ]] || unsupported_platform
    if [ ! -x /opt/homebrew/bin/brew ] ; then
      echo "🍺 Homebrew not found; installing it."
      /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    fi

    /opt/homebrew/bin/brew bundle --file="$DOTFILES/Brewfile"
    RUSTUP=/opt/homebrew/opt/rustup/bin/rustup
    ;;

  Linux)
    is_ubuntu_24 /etc/os-release || unsupported_platform
    sudo apt-get update
    sudo apt-get install -y curl

    setup_nodesource /etc/apt/sources.list.d

    sudo apt-get install -y zsh git gh git-lfs nodejs ripgrep rustup

    if ! command -v pnpm >/dev/null 2>&1 ; then
      sudo npm install -g pnpm
    fi
    RUSTUP=/usr/bin/rustup

    ZSH="$(command -v zsh)"
    if [ "$(getent passwd "$USER" | cut -d: -f7)" != "$ZSH" ] ; then
      chsh -s "$ZSH"
      echo "🐚 Default shell is now zsh; log out and back in to pick it up."
    fi
    ;;

  *)
    unsupported_platform
    ;;
esac

if [ -x "${RUSTUP:-}" ] && ! "$RUSTUP" default >/dev/null 2>&1 ; then
  "$RUSTUP" default stable
fi

install_links

# VENDOR INSTALLERS
#
# For tools whose vendors recommend their own installer over a package
# manager. These work on both macOS and Linux and keep themselves up to date.

vendor_failed=0
install_if_missing "Claude Code" "$HOME/.local/bin/claude" https://claude.ai/install.sh bash || vendor_failed=1
install_if_missing "Codex" "$HOME/.local/bin/codex" https://chatgpt.com/codex/install.sh sh || vendor_failed=1
if [ "$vendor_failed" -ne 0 ] ; then
  exit 1
fi

# SAY GOODBYE

echo "🤖 You’re set up, buckaroo. Let’s go and make something awesome!"
