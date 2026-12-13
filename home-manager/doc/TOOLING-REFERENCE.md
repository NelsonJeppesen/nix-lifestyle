# Home Manager Tooling Reference

This is the practical reference for Git, pull requests, Herdr,
Neovim, and the supporting shell tools. The current configuration is
authoritative; Git and the changelog hold change history. Focused references:

- `doc/neovim-cheatsheet.md`
- `doc/AGENTS.md`

## Quick Choice

<!-- markdownlint-disable MD013 -->

| Goal | Use |
| --- | --- |
| Review local changes yourself | `git diff` or `vu` |
| Browse your PRs and review requests | `gh-dash` |
| Open unstaged and untracked files in Neovim | `vu` |
| Open files changed from local `main` in Neovim | `vm` |
| Open an agent or shell in a new Herdr tab | `Ctrl-Shift-y` Claude Code, `-x` Codex, `-s` shell |
| Start DevOps work on an ARC ticket in its own worktree | `Ctrl-Shift-e` in Herdr, then New ticket + worktree / Worktree for my open ticket / Open worktree |
| Finish an ARC worktree: remove the checkout, mark the ticket Done | `Ctrl-Shift-w` in Herdr |
| Split work across parallel agent threads | Separate Herdr Spaces/worktrees; helpers through `hc run --bg` |
| Navigate to a known project | `z NAME` or `cd ~NAME` |
| Search source structurally | `ast-grep` |
| Find which Nix package supplies a command | `nix-locate bin/COMMAND` |
| Temporarily run an uninstalled command | `, COMMAND` |
| Lint the current Neovim buffer | `<leader>ll` |

<!-- markdownlint-enable MD013 -->

## Recommended Daily Workflows

### Local changes: human review

For selective staging, including new files:

```bash
git app
```

This lets you select untracked files with fzf, marks them intent-to-add, then
runs `git add -p`.

### GitHub dashboard

```bash
gh-dash
```

The dashboard includes open PRs authored by you and open PRs requesting your
review.

## Git

### Git aliases

| Command | Purpose |
| --- | --- |
| `git pu` | `git push` |
| `git puf` | Safer force push using `--force-with-lease --force-if-includes` |
| `git br` | fzf-pick recent local branches and `git switch` |
| `git app` | Select untracked files, then interactively stage patches |
| `git open [PATH]` | Open the current GitHub branch/path in a browser |

The community GitAlias collection is also included globally.

Current defaults relevant to daily work:

- Every commit is SSH-signed.
- Conflict markers use `zdiff3`, which includes the merge base.
- Branches sort by most recent commit.
- Pulls are fast-forward-only.
- Push defaults to the current branch and automatically establishes upstream.
- GitHub, GitLab, and Bitbucket HTTPS URLs are rewritten to SSH.
- Credentials use the configured authentication tools; Git does not use plaintext credential storage.

`git open` only supports a GitHub `origin`; its optional path is not URL
escaped, and detached HEAD behavior is limited.

## MCP servers

`ai/mcp.nix` holds the shared catalogue that Claude Code and Codex load.

<!-- markdownlint-disable MD013 -->

| Server | State | Notes |
| --- | ---: | --- |
| GitHub | Enabled | Uses `GITHUB_TOKEN`; PR, issue, repository, and Actions tools |
| Terraform | Enabled | Registry/provider/module documentation tools |
| Memory | Enabled | Persistent graph at `~/.local/share/mcp-memory/memory.json` |
| Kubernetes | Disabled | Enable deliberately when cluster access is needed |

<!-- markdownlint-enable MD013 -->

The table describes the Home Manager catalogue. A separate launcher or local
client configuration can override it; inspect the effective client setup when
a declared tool is absent.

Persistent memory is shared across sessions. Store durable conventions,
architectural decisions, stable environment facts, and recurring gotchas.
Never store secrets, tokens, transient status, or large file contents.

## Herdr

Herdr is the herdr-app desktop window (`Super-e`, or "Herdr" in the app grid).
Its terminals run in herdr-core (`hc`), which keeps them and their agents alive
when the window closes; reopening the window shows them again. Spaces hold task
worktrees, tabs hold agents and shells. `ai/herdr-core.nix` installs `hc` and
its skill on every host; `gui/herdr-app.nix` adds the window and its skill on
the laptops. On `headless` there is no window: `headless/herdr-core-service.nix`
keeps the core running from boot, and you reach it with `ssh headless` then
`hc`, or from a laptop with `hc machine add headless`; the window itself (keys, layouts, mods, the
handoff template) is plain files in `~/.config/herdr-app`, outside this repo.

### Commands

| Command | Action |
| --- | --- |
| `herdr-app` | Open or raise the window |
| `herdr-app ls` / `status` | Spaces, tabs and terminals; what the window shows |
| `hc ls` | Live terminals and agent states (idle, working, blocked) |
| `hc attach T` | Take over a terminal from any shell; `Ctrl-\` detaches |
| `hrf COMMAND...` | Run a command in a new tab at this folder |
| `hrn COMMAND...` | Same, keeping the current tab in front |

### Keys

Keys live in `~/.config/herdr-app/keys.json` (a plain file, not managed here);
herdr-app reloads it live. `Ctrl-?` shows the live keymap.

| Key | Action |
| --- | --- |
| `Ctrl-Shift-Left/Right` | Previous/next tab |
| `Ctrl-Shift-Up/Down` | Previous/next Space |
| `Ctrl-Shift-n` / `t` | New Space / tab |
| `Ctrl-Shift-[` / `]` | Previous/next agent |
| `Ctrl-Shift-b` | Toggle sidebar |
| `Ctrl-Shift-h/j/k/l` | Focus pane left/down/up/right |
| `Ctrl-Shift-Enter` / `d` | Split right / down |
| `Ctrl-Shift-Backspace` | Close pane |
| `Ctrl-Shift-z` | Zoom pane |
| `Ctrl-Shift-y` / `x` / `s` | Claude Code / Codex / shell tab at the focused folder |
| `Ctrl-Shift-e` | ARC dialog (herdr-app's jira mod) |
| `Ctrl-Shift-w` | ARC: close this Space's worktree + ticket |
| `Ctrl-Shift-p` | Command palette |
| `Ctrl-Shift-m` | Switch layout |
| `Ctrl-Shift-i` | Mod picker |
| `Ctrl-Shift-Delete` | Close tab |
| `Alt-1..9` / `Ctrl-1..9` | Jump to Space / tab |
| `F2` / `Shift-F2` | Rename tab / Space |

Terminals keep `Ctrl-Shift-c/v` for the clipboard and `Ctrl-Shift-f` for search.

### Rules for agents

The `herdr-app` and `hc` skills, installed for Claude Code and Codex, cover how agents drive
Herdr: only inside it (`HC_TERMINAL_ID` set), visible tabs for anything
interactive, `hc run --bg` and `hc wait` for helpers and slow commands, and never
answering authentication or permission prompts for the user.

### ARC worktrees

`Ctrl-Shift-e` opens herdr-app's ARC dialog (`~/.config/herdr-app/mods/jira`,
`arc.js` and `arcview.js`); `Ctrl-Shift-w` opens it on Close. Its fifth action,
**New space at ~/source**, replaces the old `ws` alias. The same flow is in the
sidebar's ARC list (Start on a ticket) and the Closeout tab. Jira goes over its
REST API with `JIRA_EMAIL` and `JIRA_API_TOKEN` from `~/source/.envrc` (direnv).

- **New ticket + worktree** files an ARC Task assigned to you; the first line
  of what you type is the summary (80 characters at most), the whole text the
  description and the agent's first message. The branch is the key plus a slug
  of the summary, cut from a freshly fetched `origin/main`, and a Space named
  after it opens running Claude Code.
- **Worktree for my open ticket** picks from your open ARC tickets (or type
  `ARC-1234 short topic`). An existing branch opens instead of a duplicate.
- **Open worktree** lists ARC branches: this Space, open Spaces, worktrees, local
  branches, then origin-only branches, newest first.
- **Close worktree + ticket** shows what it would lose first: it refuses a
  checkout with uncommitted changes, lists git-ignored files (other than
  rebuildable caches such as `.terraform`) and the task's `HANDOFF.md` behind a
  "Delete them" box, and leaves "Mark Done" unticked while the branch has
  commits on no remote. Then it removes the checkout, deletes the branch if
  merged, moves the ticket to Done and closes the Space.
- Worktrees live in `~/source/worktrees/<repo>/`, which direnv whitelists, so a
  reviewed `.envrc` with `source_up` inherits `~/source/.envrc` without
  `direnv allow`. Each new checkout also gets `mise trust`, its submodules from
  the main checkout's objects, and copies of `.envrc.local` and
  `.claude/settings.local.json`.

## Parallel worktrees without losing context

Use one Git worktree and one Herdr Space per independently edited task. Keep
agent, test, and shell tabs in that Space at the same checkout path. Give each
Space the ticket/branch name, and use `Ctrl-Shift-Up/Down`, `Alt-1..9` or
**Open worktree** to resume work without switching branches in place.
`Ctrl-Shift-e` provides the ARC workflows described above; for other repos,
`git worktree add ~/source/worktrees/<repo>/<branch>` and `ws` or `Ctrl-Shift-n`.

Before launching parallel work, record the task, branch, checkout path, owner,
and acceptance command in the task description. Assign non-overlapping files
where possible. Reserve a separate worktree for integration and review, and
merge or cherry-pick reviewed changes there one at a time. Branch refs and the
stash are shared within the repository; each worktree has its own index and
working files. A second task should not edit another task's checkout.

For this repository, dry-build the task checkout explicitly:

```sh
bash home-manager/cli/dotfiles/update -n \
  --system-flake "$PWD/nixos" --home-flake "$PWD/home-manager"
```

Use the 2022 hostname explicitly when reviewing that machine:

```sh
nixos-rebuild dry-build --flake ./nixos#lg-gram-14-2022
```

Dry builds plan dependencies; compile/package checks are still needed for
changes that affect build behavior. Each checkout's new files must be tracked
before a Git-backed flake includes them. Keep flake input refreshes with one
owner to avoid conflicting lockfile edits.

For app repositories, share immutable dependency/download caches while keeping
build outputs, local environment overrides, databases, and server ports separate.
Start with two active agents and increase only while the UI stays responsive
and memory pressure/build queues remain acceptable. Use `btop` and
`cat /proc/pressure/memory /proc/pressure/io` to compare before/after behavior;
CPU utilization alone does not show memory or disk contention. Reduce concurrent
heavy builds if task switching degrades or sustained pressure rises. The 8 GiB
laptop has less room for parallel builds than the 2025 machine.

Initialize a handoff inside the task worktree's Git metadata (the template is
the plain file `~/.config/herdr-app/worktree-handoff.md`):

```sh
handoff="$(git rev-parse --git-path HANDOFF.md)"
test -e "$handoff" || cp ~/.config/herdr-app/worktree-handoff.md "$handoff"
```

Edit the handoff in place as a current snapshot. Include the
owner, base/current commit, acceptance checks, Space/tab IDs, files owned, ports,
and running commands. This file belongs to one worktree and is not committed.

At handoff, record the exact commit, test result, next step, and any running
service/port. Before removing a checkout, check both uncommitted files and
whether commits are pushed or integrated. ARC close retains an unmerged branch,
but a clean worktree alone is not evidence that its commits are integrated.

The worktree root is automatically trusted by direnv. Review `.envrc` and mise
configuration before bringing an untrusted branch into that root; separate
checkouts isolate files, not credentials or execution privileges. See the
[Git worktree manual](https://git-scm.com/docs/git-worktree) for shared state and
worktree lifecycle details.

## Neovim

`nvim`, `vim`, and `vi` use the nvf configuration in `neovim/nvf.nix`.
It sets `$EDITOR` and `$VISUAL` to Neovim.

Telescope provides search, Neo-tree provides the file tree, and Trouble
shows diagnostics. Formatting and extra diagnostics are enabled through
nvf's language modules. Language settings are explicit in `neovim/nvf.nix`;
installing a CLI language server does not enable it in the editor.

Avante is enabled. Copilot is not enabled; run coding agents from Herdr.

See `doc/neovim-cheatsheet.md` for shortcuts and enabled languages.

## Shell and Supporting CLI Tools

### Cloud identity in parallel tasks

`ap` and `ar` select the AWS profile and region for the invoking shell and its
children. They do not write shared identity files or change other running tabs.
For reproducible task environments, declare `AWS_PROFILE`, `AWS_REGION`, and a
separate writable `KUBECONFIG` in that worktree's reviewed direnv configuration.
Do not copy credential contents into the checkout or handoff document.
`rst` returns to `~/source`, unsets the current kube context through `kubectx`,
and clears `AWS_PROFILE`/`AWS_REGION`. Other shells can share that kubeconfig;
use a task-specific `KUBECONFIG` when context isolation matters. Inspect the
resulting directory environment before running a mutating cloud command.

### Navigation

Zoxide supplies frecency-based navigation:

```bash
z terraform
z nix-lifestyle
zi
```

Named Zsh directories are generated for `~/source`, its immediate children,
and immediate children under `~/source/personal`:

```bash
cd ~s
cd ~terraform
cd ~nix-lifestyle
```

If two directories have the same basename, the final named-directory
registration wins.

### Open changed files

```bash
vu   # unstaged tracked files plus untracked files
vm   # files differing from local main plus untracked files
```

Both commands:

- Change to the repository root.
- Handle unusual filenames with NUL-delimited Git output.
- Skip deleted paths and directories.
- Deduplicate paths.
- Open all matches in Neovim.
- Print `No matching files.` when empty.

`vu` omits staged-only files. `vm` requires a local ref named exactly `main`
and compares directly to it, not `origin/main` or an explicitly calculated
merge base. Keep local `main` current when relying on this view.

### Viewing, searching, and temporary packages

```bash
bat file.nix
bat --plain --paging=never file

ast-grep --pattern 'console.log($A)' --lang javascript
ast-grep scan

nix-locate bin/some-command
, jq
, cowsay hello
```

Use `ast-grep` when a text search would also match comments, strings, or
unrelated syntax. `nix-locate` uses a weekly prebuilt binaries-only index, so
very recent nixpkgs changes can lag. Comma runs software from Nix temporarily
without adding it permanently to Home Manager.

## Troubleshooting

### An agent cannot use GitHub tools

- Confirm `GITHUB_TOKEN` is exported in the agent's process environment.
- Restart the agent after changing Home Manager MCP configuration.
- Use `gh auth status` to diagnose the underlying authentication.

### Neovim does not show lint diagnostics

- Verify the filetype with `:set filetype?`.
- Save the buffer or run `<leader>ll`.
- Open `:LspInfo` for LSP state; nvim-lint itself is separate from LSP.
- Use Trouble with `<leader>xX` or `<leader>xx` to inspect collected findings.

### `vm` reports that `main` does not exist

Create or fetch a local `main` ref, or use `vu` when the intended scope is only
unstaged and untracked work. `vm` intentionally does not infer a remote default
branch.

### Long-running agent work stops after locking the laptop

On AC power, GNOME locks/blanks after 15 minutes and automatically suspends
after two hours of idle time (`7200` seconds). Battery suspend uses its own
policy. A lock does not keep a long-running job awake through suspend.

## Configuration Map

<!-- markdownlint-disable MD013 -->

| Area | Main files |
| --- | --- |
| Git | `cli/git.nix` |
| GitHub dashboard | `cli/gh-dash.nix` |
| MCP servers | `ai/mcp.nix` |
| Herdr | `ai/herdr-core.nix` (hc), `gui/herdr-app.nix` (window), `headless/herdr-core-service.nix`, `~/.config/herdr-app` (keys, layouts, mods) |
| Neovim | `neovim/nvf.nix`, `doc/neovim-cheatsheet.md` |
| zoxide and shell helpers | `cli/zoxide.nix`, `cli/zsh.nix`, `cli/dotfiles/zsh-named-dirs.zsh` |
| bat | `cli/bat.nix` |
| ast-grep | `cli/development-tools.nix` |
| nix-index and comma | `cli/nix-index.nix` |
| Feature imports and packages | `home.nix`, `<category>/default.nix`, `<category>/packages.nix`, `other.nix` |
| Input pins and special arguments | `flake.nix`, `flake.lock` |

<!-- markdownlint-enable MD013 -->

After changing these modules, format touched Nix files with `nixfmt` and test
with a dry build of the checkout being reviewed. A switch activates changes and
is a separate operation. Interactive switching belongs in a Herdr tab because it
may be long-running and can involve prompts.
