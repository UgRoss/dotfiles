# dotfiles

Personal dotfiles managed with [yadm](https://yadm.io).

## Setup

```sh
# Install Homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
eval "$(/opt/homebrew/bin/brew shellenv)"

# Install yadm
brew install yadm

# Clone the dotfiles (HTTPS: SSH keys aren't restored yet on a fresh Mac)
yadm clone https://github.com/UgRoss/dotfiles.git

# Set up the Mac
yadm bootstrap
```

`yadm bootstrap` runs [`~/.config/yadm/bootstrap`](.config/yadm/bootstrap), which is safe to re-run. It installs the Brewfile, Oh My Zsh, the [mise](https://mise.jdx.dev) tools and Claude Code, applies the macOS preferences from [`~/.config/macos/set-defaults.sh`](.config/macos/set-defaults.sh), and ends with a checklist of the manual steps.

## Usage

```sh
# Track a new file
yadm add ~/.someconfig

# Commit changes
yadm commit -m "update someconfig"

# Push
yadm push
```

## Dependencies

### Obsidian

1. Install [Obsidian](https://obsidian.md)
2. Enable the CLI: **Settings → General → Enable Command Line Interface**

> If you don't use Obsidian, remove this line from `~/.zprofile`:
> ```zsh
> export PATH="$PATH:/Applications/Obsidian.app/Contents/MacOS"
> ```

### mise

Node and the global npm CLIs are listed in [`~/.config/mise/config.toml`](.config/mise/config.toml). `mise use -g <tool>@<version>` adds or changes one (commit the file afterwards), and `mise upgrade` updates them.

### Claude Code

Installed by `yadm bootstrap` with the native installer:

```sh
curl -fsSL https://claude.ai/install.sh | bash
```

Install plugins from the Claude Code command palette (`/plugins`):

| Plugin | Marketplace |
|--------|-------------|
| `superpowers` | `obra/superpowers-marketplace` |
| `code-review` | `claude-plugins-official` |
| `code-simplifier` | `claude-plugins-official` |
| `playwright` | `claude-plugins-official` |
| `claude-md-management` | `claude-plugins-official` |
| `skill-creator` | `claude-plugins-official` |
| `obsidian` | `kepano/obsidian-skills` |

Some skills are installed via [`npx skills`](https://github.com/vercel-labs/skills) instead of the plugin marketplace:

```sh
# Add a skill package
npx skills add <owner>/<repo>

# Add it globally (user-level, not tied to this project)
npx skills add <owner>/<repo> -g

# List installed skills
npx skills list      # project scope
npx skills list -g   # global scope

# Update skills to their latest versions
npx skills update
```

## Per-machine Overrides

These files are not tracked — create them locally on each machine as needed:

**`~/.zshrc.local`** — machine-specific shell config (work aliases, internal tools, etc.)

**`~/.gitconfig.local`** — override git identity per machine:
```ini
[user]
    email = you@work.com
```

**Excluding tracked files on a specific machine** — to stop a tracked file from being overwritten by `yadm pull` (e.g. skip syncing `.claude/settings.json` on a work machine):
```sh
yadm update-index --skip-worktree .claude/settings.json
```
Undo with `yadm update-index --no-skip-worktree .claude/settings.json`.

## Structure

Files are stored relative to `$HOME`. yadm maps them directly — `.zshrc` in the repo lives at `~/.zshrc`.
