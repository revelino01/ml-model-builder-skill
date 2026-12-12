#!/usr/bin/env bash
# Install the ml-model-builder skill for Claude Code and other agents (macOS / Linux).
#
# From a local clone:
#   ./install.sh                          # Claude Code, personal
#   ./install.sh --agent codex            # another agent
#   ./install.sh --agent codex,pi         # several agents
#   ./install.sh --agent all              # every supported agent
#   ./install.sh --project                # current project instead of personal
#   ./install.sh --uninstall              # remove it (same --agent / --project)
#
# Remote (no clone):
#   curl -fsSL https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.sh | bash -s -- --agent codex --project

set -euo pipefail

SKILL_NAME="ml-model-builder"
REPO="${ML_SKILL_REPO:-revelino01/ml-model-builder-skill}"
REF="${ML_SKILL_REF:-main}"
SUPPORTED="claude agy hermes codex opencode pi"

usage() {
  cat <<EOF
Usage: install.sh [--agent NAME[,NAME...]] [--project] [--uninstall] [--list] [--help]

  --agent, -a   Which agent to install for (default: claude). One of:
                  claude    Claude Code
                  agy       Google Antigravity (alias: antigravity)
                  hermes    Hermes Agent
                  codex     OpenAI Codex
                  opencode  OpenCode
                  pi        Pi coding agent
                  all       every agent above
                Separate several with commas, or repeat the option.
  --project     Install into the current folder's project skills folder
                instead of your personal one.
  --uninstall   Remove the skill instead of installing it.
  --list        Show where the skill would go, then exit.
  --ref NAME    Branch or tag to download in remote mode (default: main).
  --help        Show this help.

Environment:
  ML_SKILL_REF    Branch or tag to download in remote mode (default: main).
  GITHUB_TOKEN    Token for downloading from a private fork.
EOF
}

scope="personal"
action="install"
list_only=0
requested=""

add_agents() {
  local a
  for a in $(printf '%s' "$1" | tr ',' ' '); do
    a="$(printf '%s' "$a" | tr '[:upper:]' '[:lower:]')"
    case "$a" in
      antigravity) a="agy" ;;
      claude-code) a="claude" ;;
    esac
    requested="$requested $a"
  done
}

while [ $# -gt 0 ]; do
  case "$1" in
    --agent|-a)
      [ $# -ge 2 ] || { echo "--agent needs a value." >&2; exit 2; }
      add_agents "$2"; shift ;;
    --agent=*) add_agents "${1#--agent=}" ;;
    --project|-p) scope="project" ;;
    --uninstall|-u) action="uninstall" ;;
    --list) list_only=1 ;;
    --ref)
      [ $# -ge 2 ] || { echo "--ref needs a value." >&2; exit 2; }
      REF="$2"; shift ;;
    --ref=*) REF="${1#--ref=}" ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done
[ -n "$requested" ] || requested="claude"

# Expand "all", check names, drop repeats.
agents=""
has() { case " $agents " in *" $1 "*) return 0 ;; esac; return 1; }
for a in $requested; do
  if [ "$a" = "all" ]; then
    for s in $SUPPORTED; do has "$s" || agents="$agents $s"; done
    continue
  fi
  case " $SUPPORTED " in
    *" $a "*) ;;
    *) echo "Unknown agent: $a (choose from: $SUPPORTED, all)" >&2; exit 2 ;;
  esac
  has "$a" || agents="$agents $a"
done
agents="${agents# }"

if [ "$scope" = "personal" ] && [ -z "${HOME:-}" ]; then
  echo "HOME is not set, so the personal skills folder can't be found." >&2
  exit 1
fi

# Where each agent loads skills from (the folder that holds <skill>/SKILL.md).
skills_dir_for() {
  if [ "$scope" = "project" ]; then
    case "$1" in
      claude)   echo "$PWD/.claude/skills" ;;
      agy)      echo "$PWD/.agents/skills" ;;
      hermes)   echo "$PWD/.agents/skills" ;;
      codex)    echo "$PWD/.agents/skills" ;;
      opencode) echo "$PWD/.opencode/skills" ;;
      pi)       echo "$PWD/.agents/skills" ;;
    esac
  else
    case "$1" in
      claude)   echo "$HOME/.claude/skills" ;;
      agy)      echo "$HOME/.gemini/config/skills" ;;
      hermes)   echo "$HOME/.hermes/skills" ;;
      codex)    echo "$HOME/.agents/skills" ;;
      opencode) echo "${XDG_CONFIG_HOME:-$HOME/.config}/opencode/skills" ;;
      pi)       echo "$HOME/.agents/skills" ;;
    esac
  fi
}

label_for() {
  case "$1" in
    claude) echo "Claude Code" ;; agy) echo "Antigravity" ;; hermes) echo "Hermes Agent" ;;
    codex) echo "Codex" ;; opencode) echo "OpenCode" ;; pi) echo "Pi" ;;
  esac
}

# One copy per folder; agents that share a folder share the copy.
dirs=()
labels=()
add_target() {
  local i
  for i in "${!dirs[@]}"; do
    if [ "${dirs[$i]}" = "$1" ]; then labels[$i]="${labels[$i]}, $2"; return; fi
  done
  dirs+=("$1"); labels+=("$2")
}

for a in $agents; do
  # OpenCode also reads the Claude Code and .agents skill folders. If one of
  # those is already a target, a second copy would make the skill appear twice.
  if [ "$a" = "opencode" ] && [ "$action" = "install" ]; then
    shared=""
    for o in $agents; do
      [ "$o" = "opencode" ] && continue
      d="$(skills_dir_for "$o")"
      if [ "$d" = "$(skills_dir_for claude)" ] || [ "$d" = "$(skills_dir_for codex)" ]; then shared="$d"; break; fi
    done
    if [ -n "$shared" ]; then add_target "$shared" "OpenCode"; continue; fi
  fi
  add_target "$(skills_dir_for "$a")" "$(label_for "$a")"
done

if [ $list_only -eq 1 ]; then
  for i in "${!dirs[@]}"; do echo "${labels[$i]}: ${dirs[$i]}/$SKILL_NAME"; done
  exit 0
fi

if [ "$action" = "uninstall" ]; then
  for i in "${!dirs[@]}"; do
    dest="${dirs[$i]}/$SKILL_NAME"
    if [ -d "$dest" ]; then
      rm -rf -- "$dest"
      echo "Removed for ${labels[$i]}: $dest"
    else
      echo "Nothing to remove for ${labels[$i]}: $dest does not exist."
    fi
  done
  exit 0
fi

tmp="$(mktemp -d)"
cleanup() { rm -rf -- "$tmp"; }
trap cleanup EXIT

# Find the skill folder: next to this script if run from a clone, else download.
src=""
script_path="${BASH_SOURCE[0]:-}"
if [ -n "$script_path" ] && [ -f "$script_path" ]; then
  script_dir="$(cd "$(dirname "$script_path")" && pwd)"
  if [ -f "$script_dir/skills/$SKILL_NAME/SKILL.md" ]; then
    src="$script_dir/skills/$SKILL_NAME"
    echo "Installing from local copy: $src"
  fi
fi

if [ -z "$src" ]; then
  command -v curl >/dev/null 2>&1 || { echo "curl is required for a remote install." >&2; exit 1; }
  command -v tar >/dev/null 2>&1 || { echo "tar is required for a remote install." >&2; exit 1; }
  echo "Downloading $REPO@$REF ..."
  if [ -n "${GITHUB_TOKEN:-}" ]; then
    curl -fsSL -H "Authorization: Bearer $GITHUB_TOKEN" -H "Accept: application/vnd.github+json" \
      "https://api.github.com/repos/$REPO/tarball/$REF" -o "$tmp/src.tar.gz" || {
      echo "Download failed. Check that GITHUB_TOKEN can read $REPO." >&2
      exit 1
    }
  else
    curl -fsSL "https://codeload.github.com/$REPO/tar.gz/$REF" -o "$tmp/src.tar.gz" || {
      echo "Download failed. If the repository is private, set GITHUB_TOKEN and try again." >&2
      exit 1
    }
  fi
  mkdir -p "$tmp/src"
  tar -xzf "$tmp/src.tar.gz" -C "$tmp/src"
  src="$(find "$tmp/src" -mindepth 3 -maxdepth 3 -type d -path "*/skills/$SKILL_NAME" | head -n 1)"
  if [ -z "$src" ] || [ ! -f "$src/SKILL.md" ]; then
    echo "The download doesn't contain skills/$SKILL_NAME/SKILL.md." >&2
    exit 1
  fi
fi

for i in "${!dirs[@]}"; do
  skills_dir="${dirs[$i]}"
  dest="$skills_dir/$SKILL_NAME"
  mkdir -p "$skills_dir"
  # Stage next to the destination, then swap, so a failed copy never leaves half a skill.
  stage="$skills_dir/.$SKILL_NAME.installing.$$"
  rm -rf -- "$stage"
  cp -R "$src" "$stage"
  if [ -e "$dest" ]; then
    echo "An existing copy was found at $dest and is being replaced."
    rm -rf -- "$dest"
  fi
  mv "$stage" "$dest"
  echo "Installed for ${labels[$i]}: $dest"
done

if [ "$scope" = "project" ] && has hermes; then
  echo "Hermes Agent loads project skills only after you trust the project: run 'hermes skills trust' in it."
fi
echo "Restart your agent (or start a new session) to pick it up."
