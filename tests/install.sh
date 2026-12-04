#!/bin/bash

set -e
set -o pipefail

repo="$(cd "$(dirname "$0")/.." && pwd -P)"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT

# Simulate NodeSource writing its current file format on first install.
source "$repo/install.sh"
sources="$scratch/sources"
mkdir "$sources"
curl() {
  echo called >> "$scratch/downloads"
}
sudo() {
  cat > /dev/null
  touch "$sources/nodesource.sources"
}
setup_nodesource "$sources"
setup_nodesource "$sources"
mv "$sources/nodesource.sources" "$sources/nodesource.list"
setup_nodesource "$sources"
[[ "$(cat "$scratch/downloads")" == called ]]

# Only link-related commands are available to the installer in this fixture.
mkdir "$scratch/bin"
for cmd in dirname mkdir mktemp mv ln ; do
  ln -s "$(command -v "$cmd")" "$scratch/bin/$cmd"
done
for os in Linux Darwin ; do
  fixture="$scratch/home-$os"
  mkdir "$fixture"
  printf '#!/bin/sh\necho %s\n' "$os" > "$scratch/bin/uname"
  chmod +x "$scratch/bin/uname"
  run_links() {
    env HOME="$fixture" PATH="$scratch/bin" "$repo/install.sh" --links-only
  }

  echo original > "$fixture/.zshrc"
  run_links
  run_links
  [[ "$(readlink "$fixture/.zshrc")" == "$repo/zshrc" ]]
  [[ "$(readlink "$fixture/.config/git/ignore")" == "$repo/gitignore" ]]
  if [[ "$os" == Darwin ]] ; then
    [[ "$(readlink "$fixture/.config/zed/settings.json")" == "$repo/zed.settings.json" ]]
  else
    [[ ! -L "$fixture/.config/zed/settings.json" ]]
  fi

  backups=("$fixture"/.zshrc.bak.*/.zshrc)
  [[ ${#backups[@]} == 1 && "$(cat "${backups[0]}")" == original ]]
  unlink "$fixture/.zshrc"
  echo replacement > "$fixture/.zshrc"
  run_links
  backups=("$fixture"/.zshrc.bak.*/.zshrc)
  [[ ${#backups[@]} == 2 ]]
  grep -qx original "${backups[@]}"
  grep -qx replacement "${backups[@]}"
done

echo "Installer checks passed."
