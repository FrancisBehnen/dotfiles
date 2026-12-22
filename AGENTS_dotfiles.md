# Dotfiles Repository — Claude Code Instructions

This is `FrancisBehnen/dotfiles` — a bare git repo (`$HOME/.dotfiles`) with work tree at `$HOME`. It uses a `config` alias instead of `git` for all dotfile operations.

## Repo Layout

```
.claude/                     — Claude Code config (settings, statusline, permissions)
.zshrc                       — Main shell config (Oh My Zsh, plugins, PATH, aliases)
.gitconfig                   — Git user config + credential helpers (dynamic gh path)
.gitmodules                  — Submodule definitions (Oh My Zsh, p10k, plugins)
.oh-my-zsh/                  — Oh My Zsh (submodule)
.oh-my-zsh_custom/           — Custom plugins/themes as top-level submodules
.p10k.zsh                    — Powerlevel10k config
.tmux.conf                   — tmux config (tpm plugins)
.vimrc                       — Vim config
Brewfile                     — Homebrew packages
myports / requested_ports    — MacPorts snapshots
scripts/
  setup.sh                   — Bootstrap script (admin/non-admin aware, idempotent)
  claude-mv                  — Move project directories + migrate Claude context
  vintage                    — Install pinned Homebrew versions (admin only)
support_and_preference_files_to_migrate/  — App preference files + link script
```

## Key Conventions

- **Bare repo pattern:** All dotfile operations use `config` alias (`/usr/bin/git --git-dir=$HOME/.dotfiles/ --work-tree=$HOME`). Never use plain `git` for dotfile operations on the user's machine.
- **No hardcoded paths:** Use `$HOME` instead of `/Users/francisbehnen/` everywhere. The `.gitconfig` uses dynamic `gh` detection (`!which gh`) instead of a hardcoded path.
- **Conditional plugins:** The `macports` Oh My Zsh plugin loads only if `port` is available (`(( $+commands[port] ))`).
- **Admin vs non-admin:** The `scripts/setup.sh` script detects admin rights and adjusts installation. Homebrew formulas work without admin; some casks require admin. MacPorts works both with admin (system-wide `/opt/local`) and without admin (user-local `$HOME/macports` built from source with `--with-no-root-privileges`).
- **Submodules:** Custom Oh My Zsh plugins/themes go in `.oh-my-zsh_custom/` (not inside `.oh-my-zsh/`) because git doesn't support submodules inside submodules.
- **Package manager:** `CLAUDE_PACKAGE_MANAGER=bun` is set in `.zshrc`. Use `bun` for Claude Code package operations.

## Multi-Agent Support

- **Claude Code:** Config tracked in `.claude/` (settings.local.json, statusline.sh); settings.json is tracked in the private repo
- **GitHub Copilot CLI:** Installed via the native `copilot` CLI installer. `scripts/setup.sh` also accepts an existing legacy `gh copilot` install.
- **Other agents:** See "Adding Other Agents" in README.MD for the pattern

## Claude Code restore architecture (what transfers to a new machine)

The `~/.claude` setup is reproduced from **two bare repos + a Skillfile + a Pluginfile + a CLIfile**. When reasoning about "will X transfer" / "is X tracked", use this map:

- **`~/.dotfiles`** (public repo, alias `config`) — tracks `.claude/settings*.json`, `statusline.sh`, `bin/`, `.claude/CLAUDE.md`; **`Skillfile`** (agent skills); **`Pluginfile`** (public marketplaces + plugins); `scripts/setup.sh`. Custom skills live in `~/.agents/skills/<name>` (real content, tracked) and are symlinked into `~/.claude/skills/` (symlink, tracked) — e.g. `caffeinate`, `fellow`, `nlm-skill`, `find-docs`, `render-and-inspect`.
- **`~/.dotfiles-private`** (private repo) — `.claude/CLAUDE.private.md`, `DOTFILES-PRIVATE.md`, `.guardrail/`, `.claude/projects/` (**auto-memory**), `.config/slack-mcp/` (the Slack MCP launcher, its setup script and `SLACK-HEADLESS.private.md`, the headless Slack doc that sat in `project-context-sync` until 2026-11-08), and **`Pluginfile.private`** (the internal Coolblue marketplace — kept out of the public repo; `.gitignore`d there).
- **Retired skills** are archived in `~/.claude/skills-archive/<date>/`, not loaded, and kept by whichever repo tracked them: `project-pulse` in `20261008/` (private); `align-projects`, `onboard-project` and `project-context-sync` in `20261108/` (private); `resume-session-project` and `save-session-project` in `20261108/` (public; they were public `~/.agents/skills` skills). `start-pulse-cron` was deleted outright. The pulse and the session skills that replaced them live in their own project repo, not in these dotfiles. The generic `/save-session` and `/resume-session` commands stay.
- **`Skillfile`** → `skills` CLI (`bunx skills add`). Restored by `setup.sh` (word-splits each line, so a line may carry flags like `jacob-bd/notebooklm-mcp-cli --copy` for PromptScript skills that can't be symlinked globally). Big packs: `mattpocock/skills`, `kepano/obsidian-skills`, `anthropics`-sourced skills via plugins.
- **`Pluginfile`** → `claude plugin marketplace add` + `claude plugin install`, restored by `setup.sh` (`install_claude_plugins`). **Plugins provide most of the surface** — `plannotator` (the plannotator-* skills), `frontend-design`, `playwright`, `skill-creator`, `context7` (an MCP), `claude-obsidian` (obsidian suite), `hookify`, `commit-commands`, `feature-dev`, `pr-review-toolkit`, `claude-md-management`, and the `pyright`/`typescript` LSPs. So these are **not** file-tracked — they return with their plugin.
  - ⚠️ **Untested on a clean machine:** `install_claude_plugins` (the `claude plugin marketplace add` / `claude plugin install` step) was written but never run through a fresh `setup.sh`. The commands and idempotency look right, but validate this step on the next real bootstrap before trusting it.
- **`CLIfile`** → `install_cli_tools` in `setup.sh`. Agent-facing **CLI binaries** that skills shell out to but that Brewfile/Skillfile/Pluginfile don't cover: `nlm` (NotebookLM, `uv tool install notebooklm-mcp-cli`), `playwright-cli` + Chromium browsers, `ctx7` (Context7 CLI, backs `find-docs`), `defuddle`, `mcp2cli`. Pipe-delimited `name | verify-cmd | install-cmd`; each line's verify-cmd makes it idempotent. One-time interactive **auth** (`nlm auth`, etc.) is never scripted. Note: `glean`/`fellow`/`slack` CLIs are handled by `setup_pulse_sources` (the pulse's sources), **not** the CLIfile — don't duplicate them. Unlike plugins/skills, `install_cli_tools` **has** been run for real (on the primary machine, 2026-07-13) and is confirmed idempotent; the fresh-bootstrap ordering (needs `node`/`bun`/`uv` first) is still unvalidated end-to-end.
- **Work-only (`*.work` files)** — `Skillfile.work`, `Pluginfile.work`, `CLIfile.work` (public repo) hold tools wanted only on the work machine: `glean-cli` skill, `glean-vnext` plugin, `twg` CLI (which writes the `twg-*` skills). `setup.sh` reads them only when `~/.config/dotfiles/profile` (untracked; asked once) says `work`; on `home` it also skips the Glean CLI (`HOMEBREW_BUNDLE_BREW_SKIP` + `setup_pulse_sources`).
- **Local voice (VoiceMode STT/TTS)** → `install_voice` in `setup.sh`, opt-in (asked in Phase 1). The VoiceMode CLI comes from the Brewfile (`uv "voice-mode"`), and the plugin from the Pluginfile. `install_voice` runs `voicemode service install`/`enable` for whisper (:2022) and kokoro (:8880). It then fetches the Whisper model named in `~/.voicemode/voicemode.env` and loads the tracked `kokoro-memwatch` LaunchAgent. It also checks the macOS Dutch voices that `scripts/dutch-tts` (:8893) needs; `/talk` starts that server on demand. `voicemode.env` is tracked in the **private** repo, because its STT prompt contains colleague names. `install_voice` restores it if the VoiceMode installers overwrite it. The `/talk` skill depends on the `TTS_BASE_URLS` order (Kokoro first, then 8893) and on `KOKORO_MAX_REQUESTS=500`, which memwatch needs.
- **Plannotator** comes from three places: the `plannotator` plugin (Pluginfile; hooks + review UI, no skills), the `plannotator` binary (CLIfile; writes the core `plannotator`, `-annotate`, `-inbox`, `-last`, `-review` skills), and `bunx skills add backnotprop/plannotator` (the other `plannotator-*` skills; deliberately not in Skillfile).
- **MCP servers**: almost all are **claude.ai account connectors** (`mcp__claude_ai_*`) — re-auth per machine, not in any repo. The only local MCP configured in `~/.claude.json` is **`pencil`** (`context7` comes from its plugin). `~/.claude.json` is account/session state, tracked by neither repo.
- **ECC** (`everything-claude-code`, `affaan-m/ECC`) was fully removed 2026-07 — do not reintroduce its agents/commands/hooks/AGENTS.md/mcp-configs. If leftover ECC artifacts reappear, they are `~/.claude/{AGENTS.md,hooks,scripts,mcp-configs,plugin.json,marketplace.json}` and any skill with `origin: ECC`.

When asked "what transfers", answer against this map, not a raw `.claude/` file listing.

## Maintenance Tasks

When asked to do periodic maintenance in `~/`:

1. `brew upgrade`, then `brew bundle dump --force --file=~/Brewfile` — upgrade, then sync Brewfile (the dump only snapshots)
2. `port installed > ~/myports` — snapshot MacPorts (if available)
3. `port echo requested | awk '{print $1}' | sort -u > ~/requested_ports` — sync requested ports (if available)
4. `config submodule update --remote` — update plugins/themes
5. Update agent tooling — re-running `setup.sh` never upgrades (it skips what's installed). Run the **ROUTINE** commands in README.MD → Periodic Maintenance (they cover Skillfile.private / Pluginfile.private too). Gotchas: `bunx skills update` needs **`-g`** (from `~` it otherwise updates only `~/skills-lock.json`); `claude plugin update` takes one plugin id, no update-all; refresh the upstream playwright-cli skill from its package after an upgrade (README command). Never edit that copy: it is untracked upstream content, and our playwright additions belong in the tracked `render-and-inspect` skill. **GATED** tools — mcp2cli, nlm, and the Slack stdio MCP server — hold live credentials and are pinned to audited versions (CLIfile; the Slack server in dotfiles-private). Never upgrade them on this cycle, never `uv tool upgrade --all`, and never run `nlm skill update` on nlm 0.8.2 (it downgrades a newer nlm-skill). A bump is a re-audit first: ask the user.
6. Check preference symlinks are intact
7. `config diff` → review, commit, push. After step 5 expect content changes under `.agents/skills/nlm-skill/` (and any other tracked skill dir an update touched) — review them; confirm `.claude/skills/*` entries are still symlinks. `Skillfile` is hand-maintained and not rewritten by updates; `~/skills-lock.json` and `~/.agents/.skill-lock.json` do change but are tracked by neither repo, so they won't appear.

## Rules

- Do NOT add hardcoded username paths — always use `$HOME` or `~`
- Do NOT assume admin rights — check or make operations conditional. MacPorts commands should use `sudo port` only when `$IS_ADMIN` is true; non-admin installs in `$HOME/macports` need no sudo.
- Do NOT modify `.p10k.zsh` unless explicitly asked (it's auto-generated by `p10k configure`)
- Keep the `vintage` and BTT preference migration scripts as-is (admin-only tools)
- The `scripts/setup.sh` must remain idempotent (safe to re-run)
