# Neovim Keymaps & Workflow Reference

## 1. The Core Fundamentals (Normal Mode)

### Basic Navigation

- `h` / `j` / `k` / `l` — Left, Down, Up, Right
- `w` / `b` — Jump forward/backward by **w**ord
- `W` / `B` — Jump forward/backward by **W**ord (ignores punctuation)
- `e` / `ge` — Jump to **e**nd of word (forward/backward)
- `0` — Absolute beginning of line
- `^` or `_` — First non-blank character of line
- `$` — End of line
- `gg` / `G` — Top of file / Bottom of file

### Screen Navigation

- `H` / `M` / `L` — Move cursor to **H**igh, **M**iddle, or **L**ow point of the visible screen
- `zz` — Center the screen on the cursor
- `zt` / `zb` — Put cursor line at the **T**op / **B**ottom of screen
- `Ctrl + d` / `Ctrl + u` — Scroll **D**own / **U**p half a page (cursor stays centered)

---

## 2. Advanced Horizontal Motions (Precision)

- `f{char}` / `F{char}` — **F**ind next/previous occurrence of `{char}`
- `t{char}` / `T{char}` — Jump **t**ill (just before/after) `{char}`
- `;` — Repeat last `f/t` motion forward
- `,` — Repeat last `f/t` motion backward
- `*` / `#` — Search forward/backward for the word under the cursor

---

## 3. Text Objects (The "Primeagen" Secret Sauce)

*Format: [Command] + [Inner/Around] + [Object]*

### The "I" (Inner) and "A" (Around) Objects

- `viw` — Select **i**nner **w**ord
- `vaw` — Select **a**round **w**ord (includes space)
- `vi"` — Select inside double quotes
- `ci{` — Change inside curly braces (deletes content + insert mode)
- `da(` — Delete around parentheses (includes the parens)
- `yiq` — Yank inside quotes (works in many plugins for any quote type)

### Paragraph & Block Motions

- `}` / `{` — Jump to next/previous empty line (Paragraph)
- `vip` — Select **i**nner **p**aragraph
- `dap` — Delete **a**round **p**aragraph (includes trailing newline)
- `%` — Jump between matching pairs (brackets, parens, tags)

---

## 4. Editing & Efficiency

- `x` — Delete character
- `u` / `Ctrl + r` — Undo / Redo
- `.` — **The Dot Command:** Repeat the last editing action
- `==` — Auto-indent current line
- `=ap` — Auto-indent the entire paragraph
- `>ap` — Indent paragraph / `<ap` — Outdent paragraph
- `Ctrl + a` / `Ctrl + x` — Increment / Decrement the next number
- `g Ctrl + a` — Sequential increment (useful for lists)

### Line Movement (Remapped)

- `Alt + j` — Move current line / selection **down**
- `Alt + k` — Move current line / selection **up**

> Works in both normal and visual mode. In visual mode, reselects after moving.

---

## 5. Selection & Registers (Copy/Paste)

- `v` — Visual mode (character)
- `V` — Visual **Line** mode
- `Ctrl + v` — Visual **Block** mode (Vertical editing)
- `o` — While in visual mode, jump to the **o**ther end of the selection
- `y` / `p` / `P` — Yank, Paste after, Paste before
- `Vy` or `Vd` — Primeagen's preferred way to yank/delete lines (faster than `yy`)
- `"_d` — Delete into the "Void Register" (doesn't overwrite your paste buffer)
- `<leader>p` — Paste from system clipboard (normal and visual mode)

---

## 6. Commands & File Management

- `:w` / `:q` / `:wq` — Write, Quit, Save & Quit
- `:q!` — Force quit without saving
- `:Ex` — Open NetRW file explorer
- `<leader>wp` — Save and open the current HTML file in the default browser (HTML buffers only)
- `Ctrl + o` — Jump **back** to previous location (jump list) ← use this, not `<C-t>`
- `Ctrl + i` — Jump **forward** in location history
- `:%s/foo/bar/gc` — Search and Replace globally with **c**onfirmation

---

## 7. Window Management

- `<C-j>` / `<C-k>` — Scroll the viewport down / up by one line
- `<leader>h` — Focus left window
- `<leader>l` — Focus right window

---

## 8. The "Power User" Tools

### Macros

1. `q{register}` — Start recording (e.g., `qa`)
2. `[Your Actions]` — (Pro Tip: Start with `0`, end with `j`)
3. `q` — Stop recording
4. `@{register}` — Play once
5. `@@` — Play last used macro

### Quickfix List (Global Workflow)

- `:grep {pattern}` — Search project for `{pattern}`
- `:copen` — Open results list
- `:cn` / `:cp` — Go to **n**ext / **p**revious result
- `:cdo {cmd}` — Run a command on every line in the list

---

### The Primeagen Mental Model:

1. **Navigate** with `/` or `}`.
2. **Precision** with `f`, `t`, or `10j`.
3. **Edit** with **Text Objects** (`ci"`, `dap`).
4. **Repeat** with `.` or **Macros**.

---

## Code Review Workflow

### 1. Open the project

```
nvim .
```

### 2. Browse project structure

| What | Key |
| --- | --- |
| Open Yazi explorer | `<leader>e` / `-` |
| Show Yazi help | `<f1>` inside Yazi |
| Search current Yazi directory | `<C-s>` inside Yazi |
| Focus left window | `<leader>h` |
| Focus right window | `<leader>l` |

### 3. Find files & search code

| What | Key |
| --- | --- |
| Find file by name | `<leader>sf` |
| Find ALL files (hidden + gitignored) | `<leader>sF` |
| Live grep with extra rg args after `--` | `<leader>sg` |
| Live grep including hidden and ignored files | `<leader>sG` |
| Search word under cursor | `<leader>sw` |
| Browse project marks | `<leader>sm` |
| Browse all marks | `<leader>sM` |
| Search inside current buffer | `<leader>/` |
| Live grep in open buffers | `<leader>s/` |
| Recent files | `<leader>s.` |
| Switch open buffers | `<leader><leader>` |
| Search commands | `<leader>sc` |
| Search keymaps | `<leader>sk` |
| Search help tags | `<leader>sh` |
| Symbols in current file | `<leader>ss` |
| Symbols in workspace | `<leader>sS` |
| Browse Snacks pickers | `<leader>sp` |
| Search nvim config files | `<leader>sn` |
| FFF file picker | `<leader>F` |
| FFF live grep | `<leader>G` |

Use `Ctrl-Y` for the previous query and `Ctrl-E` for the next. `<leader>sf` and `<leader>sF` share file history. `<leader>sg` and `<leader>sG` share grep history. Both histories stay tied to the directory where you started Neovim, even after `:cd`.

> Add `.ignore` file in project root to exclude folders like `.venv`, `vendor`, `node_modules` from grep.

### 4. Code navigation

| What | Key |
| --- | --- |
| Go to definition | `grd` |
| Go to references | `grr` |
| Go to implementation | `gri` |
| Go to type definition | `grt` |
| Go to declaration | `grD` |
| Rename symbol | `grn` |
| Code action | `gra` |
| Hover docs | `K` |
| Symbols in file | `gO` |
| Symbols in workspace | `gW` |
| Flash jump | `s` |
| Flash Treesitter jump | `S` |
| Jump back after `grd` | `<C-o>` |

> `grd` is definition. `grD` is declaration, and it falls back to definition if no attached LSP supports declarations for that buffer.

### 5. Diagnostics

| What | Key |
| --- | --- |
| Next diagnostic | `]d` |
| Prev diagnostic | `[d` |
| Search all diagnostics | `<leader>sd` |
| Quickfix list | `<leader>q` |
| Trouble diagnostics | `<leader>xx` |
| Trouble buffer diagnostics | `<leader>xX` |
| Trouble symbols | `<leader>xs` |
| Trouble LSP list | `<leader>xl` |
| Trouble quickfix | `<leader>xq` |
| Trouble location list | `<leader>xL` |
| Toggle inlay hints | `<leader>th` |
| Toggle diagnostics globally | `<leader>tw` |
| Insert nearest inlay hint | `<leader>ti` |

### 6. Folding

- `zcf` — Select and close the whole function under the cursor

### 7. Pin files with Harpoon

| What | Key |
| --- | --- |
| Pin current file | `<leader>a` |
| Harpoon menu | `<C-e>` |
| Jump to pin 1 | `<C-h>` |
| Jump to pin 2 | `<C-t>` |
| Jump to pin 3 | `<C-n>` |
| Jump to pin 4 | `<C-s>` |

> Note: `<C-h>` and `<C-t>` are claimed by Harpoon. Use `<C-o>` to jump back in the jump list, not `<C-t>`.

### 8. Git

| What | Key |
| --- | --- |
| Open lazygit | `<leader>gg` |
| Current line / selected lines history (Delta) | `<leader>gl` |
| Open working-tree Diffview | `<leader>gd` |
| Close Diffview | `<leader>gD` |
| Current file history | `<leader>gh` |
| Repository history | `<leader>gH` |
| Preview current hunk | `<leader>hp` |
| Preview deleted lines | `<leader>tD` |
| Toggle current-line blame | `<leader>tb` |

> Use Gitsigns for quick inline hunk inspection, Diffview for file-by-file diffs and history, and Lazygit for broader repository operations. In Diffview, `<Tab>` / `<S-Tab>` cycle files, `[c` / `]c` jump between diff hunks, and `g?` opens its contextual help.
>
> Gitsigns hunk navigation, staging, and reset mappings are not configured.
>
> `git-conflict.nvim` is controlled by `vim.g.enable_git_conflict = true` in `init.lua`. Inside conflicted files it provides buffer-local defaults like `co`, `ct`, `cb`, `c0`, `[x`, and `]x`.

### 8. Formatting & LSP

| What | Key |
| --- | --- |
| Format buffer | `<leader>f` |
| Save without formatting | `:W` or `:WriteNoFormat` |

### 9. Sessions

| What | Key |
| --- | --- |
| Restore session for current cwd | `<leader>rs` |
| Select session to restore | `<leader>rS` |
| Restore last session | `<leader>rl` |
| Disable session saving for current run | `<leader>rd` |

> The starter screen also exposes session restore actions. Sessions stay manual; plain `nvim` does not auto-restore anything.

### 10. Search & Replace

| What | Key |
| --- | --- |
| Open project search/replace | `<leader>sR` |
| Search/replace using visual selection | `<leader>sR` in visual mode |
| Search and replace current Yazi directory | `<C-g>` inside Yazi |

> `grug-far` is the repo-wide search/replace surface. Use it when Snacks grep shows you the matches but you need to actually apply a controlled replacement across files.
> Normal `<leader>sR` starts with the word under the cursor; visual `<leader>sR` starts with the selected text.

### 11. Marks

| What | Key |
| --- | --- |
| Set a local mark | `m{a-z}` |
| Set a global file mark | `m{A-Z}` |
| Jump to an exact mark position | `` `{mark}` `` |
| Browse project marks | `<leader>sm` |
| Browse all marks | `<leader>sM` |

### 12. Structural Editing

| What | Key |
| --- | --- |
| Toggle split/join under cursor | `<leader>m` |

> `treesj` works on structured syntax nodes such as function arguments, objects, tables, lists, and similar Tree-sitter-backed blocks.

### 13. Motions

| What | Key |
| --- | --- |
| Subword forward | `w` |
| Subword end | `e` |
| Subword backward | `b` |
| Subword backward end | `ge` |

> When `vim.g.enable_spider_motions = true`, `w/e/b/ge` use `nvim-spider` subword motions. `W/E/B/gE` remain native Vim motions, so you still have the built-in fallback behavior available.

### Review mental flow

```
<leader>gg  → check what changed in this PR
<leader>sf  → open a changed file
grd         → dive into a function definition
K           → check what something does
grr         → see all usages
<C-o>       → jump back
<leader>a   → pin files you keep returning to
<leader>sg  → search patterns across codebase
]d / [d     → walk through any diagnostics/errors
Alt+j/k     → move lines around while refactoring
```
