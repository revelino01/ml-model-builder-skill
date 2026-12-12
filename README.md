# ml-model-builder skill

A [Claude Agent Skill](https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview) that turns a use case into a working model: runnable code, an honest evaluation against a baseline, and an exported model file.

It always picks the **lightest kind of model that meets the goal** and says why:

| Tier | What it is | When it's used |
| --- | --- | --- |
| **0. No learning** | Rules, finite state machines, heuristics | The behaviour is fully known and can be written down (protocol parsers, UI or order flows, validation, debounce logic) |
| **1. Classical ML** | Gradient-boosted trees, linear models, SVM, k-NN, clustering, isolation forest, HMM/CRF, ARIMA/ETS | Tabular data, small datasets, engineerable features, explainability, tight compute (the default for these cases) |
| **2. Neural network** | Fine-tuned CNN/ViT, small transformers, audio CNNs, 1D CNN/GRU/LSTM | Raw images, audio, video or free text, lots of data, generation, patterns that resist hand-made features |

Along the way it pins down the task, data, target hardware and success metric, builds a standard project layout (`data.py`, `model.py`, `train.py`, `evaluate.py`, `export.py`), compares against a baseline, and exports for the target (ONNX, TFLite, or plain C for microcontrollers).

The skill itself is [`skills/ml-model-builder/SKILL.md`](skills/ml-model-builder/SKILL.md).

## Install for Claude Code

The installer copies `skills/ml-model-builder` into your Claude Code skills folder:

- **Personal** (all projects): `~/.claude/skills/ml-model-builder` (on Windows, `%USERPROFILE%\.claude\skills\ml-model-builder`)
- **Project** (current folder only, with `--project` / `-Project`): `./.claude/skills/ml-model-builder`

If a copy is already there, it's replaced and the installer says so. Restart Claude Code (or start a new session) afterwards.

### Windows (PowerShell)

From a clone:

```powershell
git clone https://github.com/revelino01/ml-model-builder-skill.git
cd ml-model-builder-skill
powershell -ExecutionPolicy Bypass -File .\install.ps1            # personal
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Project   # current project
```

One line, without cloning:

```powershell
irm https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.ps1 | iex
```

With options (for example, into the current project):

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.ps1))) -Project
```

### macOS / Linux

From a clone:

```bash
git clone https://github.com/revelino01/ml-model-builder-skill.git
cd ml-model-builder-skill
./install.sh              # personal
./install.sh --project    # current project
```

One line, without cloning:

```bash
curl -fsSL https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.sh | bash
curl -fsSL https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.sh | bash -s -- --project
```

### While the repository is private

The one-line installs above only work once the repository is public, because raw GitHub files of a private repo need a sign-in. Until then, either install from a clone, or download with the GitHub CLI and pass a token:

```bash
# macOS / Linux
export GITHUB_TOKEN="$(gh auth token)"
gh api repos/revelino01/ml-model-builder-skill/contents/install.sh -H "Accept: application/vnd.github.raw" | bash
```

```powershell
# Windows
$env:GITHUB_TOKEN = gh auth token
& ([scriptblock]::Create((gh api repos/revelino01/ml-model-builder-skill/contents/install.ps1 -H "Accept: application/vnd.github.raw" | Out-String)))
```

Other options: `ML_SKILL_REF` (or `-Ref` in PowerShell) picks a branch or tag to download.

## Install on claude.ai

1. Download a zip of the skill folder: grab `ml-model-builder.zip` from the [Releases](../../releases) page, or build it yourself so that `ml-model-builder/` is at the top of the zip:
   - macOS / Linux: `cd skills && zip -r ../ml-model-builder.zip ml-model-builder`
   - Windows: `Compress-Archive -Path skills\ml-model-builder -DestinationPath ml-model-builder.zip`
2. On claude.ai, open **Settings > Capabilities > Skills** and upload the zip.
3. Make sure the skill is turned on.

## Uninstall

```bash
./install.sh --uninstall              # personal copy
./install.sh --uninstall --project    # copy in the current project
```

```powershell
.\install.ps1 -Uninstall              # personal copy
.\install.ps1 -Uninstall -Project     # copy in the current project
```

Or just delete the `ml-model-builder` folder from the skills folder. On claude.ai, remove it in **Settings > Capabilities > Skills**.

## Releases

Pushing a tag like `v1.0.0` runs a GitHub Action that attaches `ml-model-builder.zip` (ready for claude.ai) to a new release.

## License

[MIT](LICENSE)
