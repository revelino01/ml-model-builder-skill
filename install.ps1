<#
.SYNOPSIS
  Install the ml-model-builder skill for Claude Code (Windows, or PowerShell anywhere).

.DESCRIPTION
  From a local clone:
    .\install.ps1               # personal: %USERPROFILE%\.claude\skills\ml-model-builder
    .\install.ps1 -Project      # this project: .\.claude\skills\ml-model-builder
    .\install.ps1 -Uninstall    # remove it (add -Project for the project copy)

  If scripts are blocked, run:
    powershell -ExecutionPolicy Bypass -File .\install.ps1

  Remote (no clone):
    irm https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.ps1 | iex
    & ([scriptblock]::Create((irm https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.ps1))) -Project

  While the repository is private, set $env:GITHUB_TOKEN to a token that can read it.

.PARAMETER Project
  Install into .\.claude\skills of the current folder instead of the personal skills folder.

.PARAMETER Uninstall
  Remove the skill instead of installing it.

.PARAMETER Ref
  Branch or tag to download in remote mode (default: main).
#>
[CmdletBinding()]
param(
    [switch]$Project,
    [switch]$Uninstall,
    [string]$Ref = 'main'
)

$ErrorActionPreference = 'Stop'

$SkillName = 'ml-model-builder'
$Repo = 'revelino01/ml-model-builder-skill'
if ($env:ML_SKILL_REPO) { $Repo = $env:ML_SKILL_REPO }
if ($env:ML_SKILL_REF -and -not $PSBoundParameters.ContainsKey('Ref')) { $Ref = $env:ML_SKILL_REF }

if ($Project) {
    $SkillsDir = Join-Path (Get-Location).Path (Join-Path '.claude' 'skills')
} else {
    $UserHome = $env:USERPROFILE
    if (-not $UserHome) { $UserHome = $HOME }
    if (-not $UserHome) { throw 'Could not find your home folder (USERPROFILE / HOME is not set).' }
    $SkillsDir = Join-Path $UserHome (Join-Path '.claude' 'skills')
}
$Dest = Join-Path $SkillsDir $SkillName

if ($Uninstall) {
    if (Test-Path -LiteralPath $Dest) {
        Remove-Item -LiteralPath $Dest -Recurse -Force
        Write-Host "Removed $Dest"
    } else {
        Write-Host "Nothing to remove: $Dest does not exist."
    }
    return
}

$Tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("ml-skill-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $Tmp | Out-Null

try {
    # Find the skill folder: next to this script if run from a clone, else download.
    $Src = $null
    if ($PSScriptRoot) {
        $Local = Join-Path $PSScriptRoot (Join-Path 'skills' $SkillName)
        if (Test-Path -LiteralPath (Join-Path $Local 'SKILL.md')) {
            $Src = $Local
            Write-Host "Installing from local copy: $Src"
        }
    }

    if (-not $Src) {
        # Windows PowerShell 5.1 may default to old TLS versions.
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        } catch { }

        $Zip = Join-Path $Tmp 'src.zip'
        Write-Host "Downloading $Repo@$Ref ..."
        try {
            if ($env:GITHUB_TOKEN) {
                $Headers = @{
                    Authorization = "Bearer $($env:GITHUB_TOKEN)"
                    Accept        = 'application/vnd.github+json'
                    'User-Agent'  = 'ml-model-builder-installer'
                }
                Invoke-WebRequest -UseBasicParsing -Headers $Headers -Uri "https://api.github.com/repos/$Repo/zipball/$Ref" -OutFile $Zip
            } else {
                Invoke-WebRequest -UseBasicParsing -Uri "https://codeload.github.com/$Repo/zip/$Ref" -OutFile $Zip
            }
        } catch {
            throw "Download failed. If the repository is private, set `$env:GITHUB_TOKEN and try again. ($($_.Exception.Message))"
        }

        $Extract = Join-Path $Tmp 'src'
        Expand-Archive -LiteralPath $Zip -DestinationPath $Extract -Force
        $Found = Get-ChildItem -LiteralPath $Extract -Directory | ForEach-Object {
            Join-Path $_.FullName (Join-Path 'skills' $SkillName)
        } | Where-Object { Test-Path -LiteralPath (Join-Path $_ 'SKILL.md') } | Select-Object -First 1
        if (-not $Found) { throw "The download doesn't contain skills/$SkillName/SKILL.md." }
        $Src = $Found
    }

    New-Item -ItemType Directory -Path $SkillsDir -Force | Out-Null

    # Stage next to the destination, then swap, so a failed copy never leaves half a skill.
    $Stage = Join-Path $SkillsDir (".$SkillName.installing." + [guid]::NewGuid().ToString('N'))
    Copy-Item -LiteralPath $Src -Destination $Stage -Recurse

    if (Test-Path -LiteralPath $Dest) {
        Write-Host "An existing copy was found at $Dest and is being replaced."
        Remove-Item -LiteralPath $Dest -Recurse -Force
    }
    Move-Item -LiteralPath $Stage -Destination $Dest

    Write-Host "Installed $SkillName to $Dest"
    Write-Host 'Restart Claude Code (or start a new session) to pick it up.'
}
finally {
    if ($Stage -and (Test-Path -LiteralPath $Stage)) { Remove-Item -LiteralPath $Stage -Recurse -Force }
    Remove-Item -LiteralPath $Tmp -Recurse -Force -ErrorAction SilentlyContinue
}
