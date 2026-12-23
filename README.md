# dotfiles

Personal macOS development setup for zsh, Neovim, Rex, tmux, Git, and terminal
tools. Configs live in this repository and are linked into the home directory.

This setup includes personal Git settings, DataOS integrations, and some
Apple Silicon and user-specific paths. Review those before using it on another
machine.

## Workspace map

| Path                                                                                                                                 | Contents                                                                        |
| ------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------- |
| [`Brewfile`](Brewfile)                                                                                                               | Homebrew packages, casks, VS Code extensions, and Go, Cargo, and npm packages   |
| [`bin/`](bin/)                                                                                                                       | Bootstrap, installer, and command-line helpers                                  |
| [`home/.zshenv`](home/.zshenv)                                                                                                       | XDG directories and `ZDOTDIR=~/.config/zsh`                                     |
| [`config/zsh/`](config/zsh/)                                                                                                         | Ordered shell modules, Oh My Posh prompts, completions, fzf, and aliases        |
| [`config/nvim/`](config/nvim/)                                                                                                       | Neovim settings, plugin specs, custom Git line history, and plugin lockfile     |
| [`config/rex/`](config/rex/)                                                                                                         | Rex actions, pane bindings, Neovim scrollback viewer, and Extrakto picker       |
| [`config/tmux/`](config/tmux/)                                                                                                       | Pane and session workflow, plugins, themes, recording, and agent-status helpers |
| [`config/git/`](config/git/)                                                                                                         | Git aliases, Delta, global ignore rules, and gitk themes                        |
| [`config/kitty/`](config/kitty/), [`config/ghostty/`](config/ghostty/)                                                               | Terminal settings, themes, Kitty tab bar assets, and Ghostty cursor shaders     |
| [`config/atuin/`](config/atuin/), [`config/lazygit/`](config/lazygit/)                                                               | History search and Git UI settings                                              |
| [`config/yazi/`](config/yazi/)                                                                                                       | File manager settings and bundled Catppuccin flavors                            |
| [`config/tldr/`](config/tldr/), [`config/eza/`](config/eza/), [`config/ripgrep/`](config/ripgrep/), [`config/procs/`](config/procs/) | CLI themes and output settings                                                  |
| [`config/fastfetch/`](config/fastfetch/), [`config/htop/`](config/htop/), [`config/fish/`](config/fish/)                             | System-info settings, process viewer settings, and a fish uv snippet            |
| [`macos/`](macos/)                                                                                                                   | Launch agent for the Rex watcher                                                |
| [`fonts/dusk-mono/`](fonts/dusk-mono/README.md)                                                                                      | Reproducible JetBrains Mono variant with Nerd Font icons for Rex                |
| [`benchmarks/rex-copy-mode/`](benchmarks/rex-copy-mode/README.md)                                                                    | Historical copy-mode measurements, fixtures, and benchmark script               |

## Set up a machine

Install Homebrew first. The full `Brewfile` also includes packages that use
Go, Cargo, npm, and VS Code. Have those tools available or adjust the manifest
for the machine.

Review [`config/git/config`](config/git/config) before linking it. It sets a
personal author name and email and rewrites GitHub and Bitbucket HTTPS URLs to
SSH. Shell, terminal, and DataOS settings also contain paths specific to this
Mac, including `/opt/homebrew` and `/Users/sahilsasane`.

From the repository root, run:

```sh
./bin/bootstrap
```

Bootstrap runs `brew bundle --file Brewfile`, then `bin/install.sh`. To rerun
the installer without the package bundle, use:

```sh
./bin/install.sh
```

The installer:

- Clones or fast-forwards Oh My Zsh into `~/.local/share/oh-my-zsh`.
- Clones or fast-forwards TPM, Catppuccin, tmux-cpu, and tmux-battery under
  `~/.local/share/tmux/plugins`, plus standalone Extrakto under
  `~/.local/share/extrakto`.
- Links `home/.zshenv` to `~/.zshenv` and configs to `~/.config/<tool>`.
  Atuin, Git, Kitty, and Lazygit keep real directories with selected child
  files linked into them.
- Links `lgai`, `tmx`, and `ds` into `~/.local/bin`.
- Links three shared skills into `~/.claude/skills/` and `~/.codex/skills/`.
  - Invoke [decision](skills/decision/SKILL.md) manually with `/decision [topic]`
    in Claude Code or `$decision [topic]` in Codex. Each use saves one Markdown
    note in `decisions/` at the repo root. If the folder is missing, the skill
    asks before creating it.
  - [spawn](skills/spawn/SKILL.md) applies when you ask Claude Code to start
    Codex, or Codex to start Claude Code. The agent opens in a Rex pane on the
    right, and its answer returns to the session that started it.
  - [report-writing](skills/report-writing/SKILL.md) applies automatically to
    reports, research notes, leadership summaries, and shared documents.
- Installs the macOS launch agents from `macos/launchd`.

Existing non-symlink targets are moved to `.backup.<timestamp>` before
replacement. Skill backups go under `~/.claude/skill-backups/` or
`~/.codex/skill-backups/` to avoid duplicate entries in the skill pickers.
Existing symlinks are replaced. The four real config directories
above retain unrelated files such as Lazygit's `state.yml`.

Finish setup after installation:

1. Start a new login shell with `exec zsh -l`.
2. Open `nvim` and wait for lazy.nvim to install plugins. Run
   `:MasonToolsInstallSync` to install all configured tools immediately.
   Otherwise, the first supported file triggers an automatic install check.
   [tools.lua](config/nvim/lua/dotfiles/tools.lua) lists the language servers,
   their filetypes and the extra Mason tools. `config/nvim/lazy-lock.json`
   pins plugin revisions.
3. Start tmux and press `Ctrl-Space`, then `Shift-I` to install the remaining
   plugins through TPM. These include Resurrect, Continuum, Floax, and SessionX.
4. Create `~/.zshrc.local` if the machine needs overrides. Use
   [`config/zsh/.zshrc.local.example`](config/zsh/.zshrc.local.example) as a starting point.

Additional setup is manual:

- Rex, Ghostty, Kitty, and fonts are not installed by
  `Brewfile`. Rex appearance is configured in the app's Settings.
- Build and install [Dusk Mono](fonts/dusk-mono/README.md) separately if you
  want the configured character variants and Nerd Font icons in Rex. Keep Rex's
  Ligatures enabled.
- Kitty's custom `tab_bar.py` is tracked but not linked by the installer.
  Link it into `~/.config/kitty` if you use the configured custom tab bar.
- `bin/tmxp` and `bin/dsbox` remain repo-local. Link them manually if you want
  them on `PATH`. The shell's global `DS` alias expects `dsbox` on `PATH`.
- The installer does not link Navi cheat sheets or install DataOS CLI, uv,
  credentials, or local services used by the shell helpers.

## Use the shell and helpers

Zsh loads login settings from `config/zsh/profile.d/*.zsh` and interactive
settings from `config/zsh/rc.d/*.zsh`, in filename order. Non-login interactive
shells also load the environment and runtime modules. Oh My Zsh supplies the
Git plugin, while Oh My Posh renders the prompt, including the active DataOS
instance and tenant when local context files are available.

| Command or key                    | Action                                                                                         |
| --------------------------------- | ---------------------------------------------------------------------------------------------- |
| `rl`                              | Replace the current shell with a new login shell                                               |
| `Ctrl-R`                          | Search history with Atuin                                                                      |
| `Ctrl-T`                          | Find a file with fzf and a Bat preview                                                         |
| `Alt-C`                           | Find a directory with fzf                                                                      |
| `Ctrl-G` after `git diff` or `gd` | Insert a commit hash or a range selected with fzf                                              |
| `Ctrl-Y` / `Ctrl-]`               | Accept or clear a shell autosuggestion                                                         |
| `lg` / `lzd`                      | Open Lazygit or Lazydocker                                                                     |
| `v [directory]` / `vd`            | Activate `.venv` or the supplied environment, or deactivate the current environment            |
| `y`                               | Open Yazi and return to its selected directory                                                 |
| `gco` / `gcb` / `gcB`             | `git switch`, `git switch -c`, and `git switch -C`                                             |
| `gs`                              | Short Git status with branch info                                                              |
| `dotfiles-doctor`                 | List the commands and files the shell config expects but cannot find                           |
| `fat <file>`                      | Pick a line with fzf and open it in the editor                                                 |
| `fcat <file>`                     | Browse a file through fzf                                                                      |
| `tmx`                             | Attach to or create a tmux session named after the Git root or current directory               |
| `./bin/tmxp`                      | Create a project session with code, services, cursor, and test windows, or attach if it exists |
| `ds`                              | Run DataOS CLI                                                                                 |
| `dg <type> <name> [args...]`      | Get a DataOS resource                                                                          |
| `dsfl <service-name>`             | Find a service container group and stream its logs                                             |
| `./bin/dsbox`                     | Redraw piped DataOS tables with rounded borders                                                |

Interactive output uses Bat, eza, ripgrep, procs, and shell wrappers for
`pwd`, `history`, `jobs`, and `du`. Set `NO_COLOR=1` on a wrapper invocation
when you need plain output:

```sh
NO_COLOR=1 history > history.txt
NO_COLOR=1 du -sh .
```

`rg`, `fd`, `grep`, `bat`, `eza`, `jq`, and `yq` are aliased to always print
color, so color survives a pipe in your interactive shell. Git does the same for
`diff` and `log` through `config/git/config`. Scripts and other programs do not
see these aliases. When a pipe feeds a tool that needs plain text, bypass the
alias with a backslash or `command`:

```sh
rg TODO | less
\rg -l TODO | xargs wc -l
files=$(command fd -e md)
```

Help and manual-page helpers resolve command aliases such as `k` to `kubectl`:

```sh
kubectl H    # Highlight --help output with Bat
kubectl HP   # Highlight the help subcommand's output
man k
tldr k
```

`MANPAGER` removes manpage overstrike characters with `col -b` before passing
the text to Bat. `ATUIN_CONFIG_DIR` points to `~/.config/atuin`, and
`TLRC_CONFIG` points to the Catppuccin Mocha tldr configuration.

## Use Rex and tmux

Both use `Ctrl-Space` as the prefix. Press and release it before the next key.
The current Rex pane bindings differ from tmux:

| Action                                     | Rex                          | tmux                                      |
| ------------------------------------------ | ---------------------------- | ----------------------------------------- |
| Focus a pane                               | `Alt-h/j/k/l`                | Prefix, then `h/j/k/l`                    |
| Resize a pane                              | Prefix, then `h/j/k/l`       | Prefix, then `Shift-h/j/k/l`              |
| Move a pane                                | Prefix, then `Shift-h/j/k/l` | No custom directional binding             |
| Borrow or return a pane                    | Prefix, then `b`             | —                                         |
| New tab or window in the current directory | Prefix, then `c`             | Prefix, then `c`                          |
| Zoom pane                                  | Prefix, then `z`             | Prefix, then `z`                          |
| Open scrollback copy mode                  | Prefix, then `[`             | Prefix, then `[`                          |
| Open Extrakto                              | Prefix, then `Ctrl-E`        | Prefix, then `Ctrl-E`                     |
| Open a floating shell                      | Prefix, then `Ctrl-P`        | Prefix, then `Shift-P` through Floax      |
| Pick a minimized floating window            | Prefix, then `f`             | —                                         |
| Quote selection to an agent                | Prefix, then `q`             | —                                         |
| Quote selection in the current pane        | Prefix, then `Shift-Q`       | —                                         |
| Open or restore floating LazyGit           | Prefix, then `g`             | —                                         |
| Capture a Logseq journal note              | Prefix, then `Ctrl-N`        | —                                         |
| Capture a Logseq TODO                      | Prefix, then `Shift-N`       | —                                         |
| Resume an Atuin agent thread               | Prefix, then `t`             | —                                         |
| Browse sessions                            | Prefix, then `e` or `Ctrl-F` | Prefix, then `e`, or `f` through SessionX |
| Reload config                              | Prefix, then `r`             | Prefix, then `r`                          |

In Rex, press `Ctrl-Space`, then any of `h/j/k/l` to enter resize mode without
moving the divider. Each subsequent `h/j/k/l` press resizes by 1% of the split.
`Shift-h/j/k/l` moves the pane. Using those shifted keys after the prefix
moves the pane immediately and enters resize mode. Press `Esc`, `Enter` or
`q` to exit.

New panes, tabs, and floating shells use the focused pane's
directory. `Cmd-K` clears shell scrollback and redraws the prompt, and
`Cmd-Backspace` sends `Ctrl-U` to clear the input line.

Press `Ctrl-Space`, then `b` to borrow a tiled terminal from another tab in
the same Rex session. The picker lists panes in your repo first. `Esc`
cancels. `Enter` puts the live pane below yours and keeps focus where it
was. A placeholder saves its spot in the original tab.

Press the same shortcut from either side of the split or from the placeholder
to put the pane back. Closing the placeholder keeps the pane in its new tab.
Closing the borrowed pane itself closes it normally, and the Rex watcher
removes the placeholder.

Run `bgrun make test` in Rex to start a hidden terminal in the current
directory. The Rex watcher opens that terminal below the launching pane
on failure or when a program reports `blocked`. Focus stays put. A plain
prompt that waits for input without reporting its status stays hidden.
Run `bgrun` by itself or choose **Show Background Job…** to see running
and finished jobs in this session. Select one to open its original output
below the current pane. Close the pane when you're done with the output.

Select terminal text and press `Ctrl-Space`, then `q` to draft a quote
for an agent. The draft includes the source pane, its directory when
available, a `rex capture` command for that live pane, and your optional
comment. Review it before sending. If no agent is running, you can copy
the citation instead. `Shift-Q` after the prefix quotes in place and
leaves out the source reference.

Press `Ctrl-Space`, then `Ctrl-N` for a note or `Shift-N` for a task with
TODO status. Both append a timestamped entry to today's journal in the
`Demo` graph using `~/.local/bin/logseq`. Inside Git, Rex
adds a page link such as `[[dotfiles]]` from the focused pane's repo.
Outside Git the note has no repo link. `Esc` or a blank entry cancels.

Press `Ctrl-Space`, then `f` to choose a minimized floating window across
the current Rex session. The picker shows its tab, directory and process ID
when available. `Enter` restores it in its original tab. `Esc` cancels.

Rex keeps one floating LazyGit process per session. Press `Ctrl-Space`, then
`g` to open it for the focused pane's Git worktree. Invoking it from a
different repo switches the same process to that repo. The float stays in
its original tab. Press `q` or `Esc` in the main view to minimize it and
return to the calling pane. `Ctrl-Q` quits. Neovim's `<leader>gg` is independent.

The launcher locks the session directory under `~/.cache/rex-lazygit/`.
LazyGit removes its socket on exit. After a crash, the next launch in that
session clears the socket if it refuses connections. Switching repos uses
LazyGit 0.68's `--server --filter` and the English **Stop filtering** menu to
return to Files. If a LazyGit update changes that menu, check the pane before
retrying the shortcut.

Press `Ctrl-Space`, then `t` to choose an agent or **All agents** in Rex.
Counts cover the latest 2,000 top-level Atuin threads across all repositories.
The thread list defaults to the focused pane's Git worktree, including
subdirectories. Choose **Show all repositories** to widen the search.
Outside Git, all folders are shown.

Type to filter the list or choose the search row to search message contents
within the selected agent and repository (up to 100 matches). `Esc` returns
to agent selection. `Enter` on a thread focuses its existing tab in this
session or resumes it in a new tab. If its original folder is missing,
Rex asks for a directory.

Rex copy mode opens a styled scrollback snapshot in a disposable Neovim
overlay. Use `v`, `V`, or `Ctrl-V` to select, then `Enter` to copy the selection
to the macOS clipboard and close. Use `/`, `?`, `n`, and `N` to search, or `s`
for Flash jumps. Flash loads on demand from the normal Neovim plugin
installation. Press `q` or normal-mode `Esc` to dismiss the viewer.

Rex's Extrakto picker uses the standalone filters installed under
`~/.local/share/extrakto`. `Tab` pastes the selection into the source pane,
`Enter` copies it, and `Ctrl-F` cycles word, all, and line filters. The picker
reads the active fzf palette without loading shell startup files.

In tmux, prefix followed by `|` or `-` splits in the current directory.
Copy mode uses vi keys, with `v` to start selecting, `Ctrl-V` to toggle a
rectangle, and `y` to copy and exit. Prefix followed by `Shift-R` toggles pane
recording to `${XDG_STATE_HOME:-~/.local/state}/tmux/logs`. The status line
also renders activity recorded by the Claude and Codex agent-status helpers.

## Use Neovim

The leader key is `Space`. Plugin specifications live in
`config/nvim/lua/plugins/`. Yazi handles directories, Snacks supplies search
pickers, Harpoon pins files, and Diffview and Lazygit handle Git workflows.

| Key or command                           | Action                                                                                 |
| ---------------------------------------- | -------------------------------------------------------------------------------------- |
| `<leader>e` or `-`                       | Open Yazi at the current file                                                          |
| `<leader>sf` / `<leader>sg`              | Find files or search text                                                              |
| `<leader>sF` / `<leader>sG`              | Include hidden and ignored files in file or text search                                |
| `<leader>sR`                             | Open project search and replace, using the word or visual selection                    |
| `<leader>a` / `Ctrl-E`                   | Pin a file or open the Harpoon menu                                                    |
| `grd`, `grr`, `gri`, `grt`               | Find definitions, references, implementations, or type definitions                     |
| `<leader>gg`                             | Open Lazygit                                                                           |
| `<leader>gd` / `<leader>gD`              | Open or close Diffview                                                                 |
| `<leader>gh` / `<leader>gH`              | Browse file or repository history                                                      |
| `<leader>gl`                             | Show Git history for the current line or selected lines through Delta                  |
| `<leader>f`                              | Format the buffer                                                                      |
| `:W` or `:WriteNoFormat`                 | Save once without automatic formatting                                                 |
| `<leader>tw` / `<leader>th`              | Toggle diagnostics or inlay hints globally                                             |
| `<leader>rs`, `<leader>rS`, `<leader>rl` | Restore the current directory's session, choose a session, or restore the last session |
| `:Rlc`, `:ReloadConfig`, or `<leader>tr` | Reload options, keymaps, and changed plugin specs                                      |
| `:Dls` in a YAML buffer                  | Attach the locally installed DataOS resource language server                           |

Line history requires a saved, tracked file whose selected lines match `HEAD`.
It opens `git log -L` output in a Delta pager. Press `q` to return to the file.
Session restoration is manual. Starting plain `nvim` does not restore a session.

Conform formats on save except for C and C++. Python uses ty as its default
language server and Ruff for import organization, fixes, and formatting.
Trusted project-local `.nvim.lua` files can set `vim.g.python_lsp` to `ty` or
`none`, and `vim.g.python_type_checker` to `lsp`, `ty`, or `none`. Choosing `ty`
as the type checker runs `ty check` through nvim-lint, preferring the project's
`.venv/bin/ty` when available.

The [Neovim workflow reference](config/nvim/doc/keymaps.md) covers more
navigation and editing commands. The Lua mappings are the source of truth.

## Generate a commit message

`aichat` is included in `Brewfile`. Run it once to configure a provider and
model. Stage changes, then press `Ctrl-G` in Lazygit's files view or run `lgai`
from the repository being committed.

`lgai` sends the staged file summary, a size-limited patch, lockfile version
changes, and recent commit subjects to the configured model. It generates a
Conventional Commit subject and bullet body, copies the message to the
clipboard, and opens it in `$VISUAL` or `$EDITOR` before running `git commit`.
Delete the message to cancel the commit. Change the provider in `aichat` to
use a different model without changing the Lazygit binding.

[`bin/lgai-generate.py`](bin/lgai-generate.py) records available OpenAI response
usage and cost in `.lgai-costs.jsonl` at the dotfiles repository root. The ledger
is ignored by Git. Costs come from the response when present or from the
helper's supported pricing estimate. Missing usage or unsupported pricing is
reported without blocking the commit flow.

## Keep configs in sync

Edits through the installed config symlinks already change this repository.
For the files copied or rewritten outside those links, run:

```sh
./bin/sync-dotfiles
git status --short
git diff --check
```

The sync script copies `~/bin/tmxp` back when present. Review the diff before
committing. It does not export other applications' state.

Keep credentials and machine-specific overrides in `~/.zshrc.local` or macOS
Keychain. The shell reads its configured API credentials from Keychain.
SSH keys, Docker auth, kube credentials, caches, logs, virtual environments,
plugin downloads, and the `lgai` cost ledger belong outside tracked config.

See [Contributing](CONTRIBUTING.md) for change and validation guidance, the
[Security Policy](.github/SECURITY.md) for vulnerability reports, and
[LICENSE](LICENSE) for licensing.
