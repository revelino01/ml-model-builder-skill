# ml-model-builder skill

An [Agent Skill](https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview) for Claude Code, claude.ai, Antigravity, Hermes Agent, Codex, OpenCode and Pi that turns a use case into a working model: runnable code, an honest evaluation against a baseline, and an exported model file.

It always picks the **lightest kind of model that meets the goal** and says why:

| Tier | What it is | When it's used |
| --- | --- | --- |
| **0. No learning** | Rules, finite state machines, heuristics | The behaviour is fully known and can be written down (protocol parsers, UI or order flows, validation, debounce logic) |
| **1. Classical ML** | Gradient-boosted trees, linear models, SVM, k-NN, clustering, isolation forest, HMM/CRF, ARIMA/ETS | Tabular data, small datasets, engineerable features, explainability, tight compute (the default for these cases) |
| **2. Neural network** | Fine-tuned CNN/ViT, small transformers, audio CNNs, 1D CNN/GRU/LSTM | Raw images, audio, video or free text, lots of data, generation, patterns that resist hand-made features |

Along the way it pins down the task, data, target hardware and success metric, builds a standard project layout (`data.py`, `model.py`, `train.py`, `evaluate.py`, `export.py`), compares against a baseline, and exports for the target (ONNX, TFLite, or plain C for microcontrollers).

The skill itself is [`skills/ml-model-builder/SKILL.md`](skills/ml-model-builder/SKILL.md).

## Install for Claude Code and other agents

The installer copies `skills/ml-model-builder` into the skills folder of the agent you pick. Claude Code is the default. Every supported agent reads `SKILL.md` skills natively, so the same file is installed for all of them with no changes.

| `--agent` | Agent | Personal folder | Project folder (`--project`) |
| --- | --- | --- | --- |
| `claude` (default) | Claude Code | `~/.claude/skills` | `.claude/skills` |
| `agy` (or `antigravity`) | Google Antigravity | `~/.gemini/config/skills` | `.agents/skills` |
| `hermes` | Hermes Agent | `~/.hermes/skills` | `.agents/skills` |
| `codex` | OpenAI Codex | `~/.agents/skills` | `.agents/skills` |
| `opencode` | OpenCode | `~/.config/opencode/skills` | `.opencode/skills` |
| `pi` | Pi coding agent | `~/.agents/skills` | `.agents/skills` |
| `all` | Every agent above | | |

On Windows, `~` is `%USERPROFILE%`. Pick several agents with a comma list, such as `--agent codex,pi`.

Notes:

- **Shared folders:** Codex and Pi both read `~/.agents/skills`, so they share one copy. In a project, Antigravity, Hermes Agent, Codex and Pi all read `.agents/skills`.
- **OpenCode** also reads the Claude Code and `.agents` skill folders. When you install for OpenCode together with an agent that uses one of those folders, the installer doesn't make a separate OpenCode copy, so the skill isn't listed twice.
- **Hermes Agent** only loads project skills after you trust the project: run `hermes skills trust` in it. On Windows, Hermes usually runs inside WSL, so run `install.sh` there.
- `--list` shows where the skill would go without installing anything.

If a copy is already there, it's replaced and the installer says so. Restart the agent (or start a new session) afterwards.

### Windows (PowerShell)

`install.ps1` takes the same options as `install.sh` (`--agent`, `--project`, `--uninstall`, `--list`). The PowerShell spellings (`-Agent`, `-Project`, ...) work too.

One line, without cloning (Claude Code, personal):

```powershell
irm https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.ps1 | iex
```

One line with options (works in Windows PowerShell 5.1 and PowerShell 7):

```powershell
iex "& { $(irm https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.ps1) } --agent codex,agy"
```

From a clone:

```powershell
git clone https://github.com/revelino01/ml-model-builder-skill.git
cd ml-model-builder-skill
.\install.ps1                         # Claude Code, personal
.\install.ps1 --agent codex           # another agent
.\install.ps1 --agent all --project   # every agent, current project
```

If Windows blocks the script, run it as `powershell -ExecutionPolicy Bypass -File .\install.ps1 --agent codex`.

### macOS / Linux

From a clone:

```bash
git clone https://github.com/revelino01/ml-model-builder-skill.git
cd ml-model-builder-skill
./install.sh                          # Claude Code, personal
./install.sh --agent codex            # another agent
./install.sh --agent all --project    # every agent, current project
```

One line, without cloning:

```bash
curl -fsSL https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.sh | bash
curl -fsSL https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.sh | bash -s -- --agent codex,agy
```

### Options

- `--ref NAME` (or the `ML_SKILL_REF` environment variable) picks a branch or tag to download in a one-line install.
- If you fork this repo and keep the fork private, set `GITHUB_TOKEN` (or `$env:GITHUB_TOKEN`) to a token that can read it, and `ML_SKILL_REPO` to `owner/name`.

## Install on claude.ai

1. Download a zip of the skill folder: grab `ml-model-builder.zip` from the [Releases](../../releases) page, or build it yourself so that `ml-model-builder/` is at the top of the zip:
   - macOS / Linux: `cd skills && zip -r ../ml-model-builder.zip ml-model-builder`
   - Windows: `Compress-Archive -Path skills\ml-model-builder -DestinationPath ml-model-builder.zip`
2. On claude.ai, open **Settings > Capabilities > Skills** and upload the zip.
3. Make sure the skill is turned on.

## Uninstall

Use the same `--agent` and `--project` options you installed with:

```bash
./install.sh --uninstall                       # Claude Code, personal
./install.sh --agent all --uninstall           # every agent, personal
./install.sh --agent codex --project --uninstall
```

```powershell
.\install.ps1 --uninstall                      # Claude Code, personal
.\install.ps1 --agent all --uninstall          # every agent, personal
.\install.ps1 --agent codex --project --uninstall
```

Or delete the `ml-model-builder` folder from the agent's skills folder. On claude.ai, remove it in **Settings > Capabilities > Skills**.

## Releases

Pushing a tag like `v1.0.0` runs a GitHub Action that attaches `ml-model-builder.zip` (ready for claude.ai) to a new release.

## License

[MIT](LICENSE)
