# Duncan’s Dotfiles

Dotfiles are how you personalize a system. These are mine. They’ve changed a lot over the years. They’ll probably keep changing. That's the way of it all, innit? But, over time, mine get simpler and simpler. That hopefully is also the way of it.

# Target operating systems

- macOS 26
- Ubuntu 24

# Install

I clone my dotfiles repo into `~/Source` or `~/src` depending on if I’m on a Mac or Linux system. I dunno why. Just cuz. You do what floats your boat.

To install:

```
mkdir -p ~/Source
git clone https://github.com/duncan/dotfiles ~/Source/dotfiles
cd ~/Source/dotfiles
./install.sh
```

Run `./install.sh --links-only` to create or refresh the dotfile symlinks. This works offline and skips package installation and login shell changes.

If a destination already contains a regular file or directory, the installer moves it into a unique backup directory alongside the destination and prints its path.
