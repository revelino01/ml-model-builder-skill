#!/usr/bin/env bash
# Install the ml-model-builder skill for Claude Code (macOS / Linux).
#
# From a local clone:
#   ./install.sh               # personal: ~/.claude/skills/ml-model-builder
#   ./install.sh --project     # this project: ./.claude/skills/ml-model-builder
#   ./install.sh --uninstall   # remove it (add --project for the project copy)
#
# Remote (no clone):
#   curl -fsSL https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.sh | bash -s -- --project
#
# While the repository is private, set GITHUB_TOKEN to a token that can read it.

set -euo pipefail

SKILL_NAME="ml-model-builder"
REPO="${ML_SKILL_REPO:-revelino01/ml-model-builder-skill}"
REF="${ML_SKILL_REF:-main}"

scope="personal"
action="install"

usage() {
  cat <<EOF
Usage: install.sh [--project] [--uninstall] [--help]

  --project    Install into ./.claude/skills of the current directory
               instead of ~/.claude/skills.
  --uninstall  Remove the skill instead of installing it.
  --help       Show this help.

Environment:
  GITHUB_TOKEN    Token for downloading while the repository is private.
  ML_SKILL_REF    Branch or tag to download in remote mode (default: main).
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --project|-p) scope="project" ;;
    --uninstall|-u) action="uninstall" ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

if [ "$scope" = "project" ]; then
  skills_dir="$(pwd)/.claude/skills"
else
  if [ -z "${HOME:-}" ]; then
    echo "HOME is not set, so the personal skills folder can't be found." >&2
    exit 1
  fi
  skills_dir="$HOME/.claude/skills"
fi
dest="$skills_dir/$SKILL_NAME"

if [ "$action" = "uninstall" ]; then
  if [ -d "$dest" ]; then
    rm -rf -- "$dest"
    echo "Removed $dest"
  else
    echo "Nothing to remove: $dest does not exist."
  fi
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

echo "Installed $SKILL_NAME to $dest"
echo "Restart Claude Code (or start a new session) to pick it up."
