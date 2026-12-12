<#
  Install the ml-model-builder skill for Claude Code and other agents (Windows, or PowerShell anywhere).

  Takes the same options as install.sh. The PowerShell spellings (-Agent, -Project, ...) work too.

  From a local clone:
    .\install.ps1                         # Claude Code, personal
    .\install.ps1 --agent codex           # another agent
    .\install.ps1 --agent codex,pi        # several agents
    .\install.ps1 --agent all             # every supported agent
    .\install.ps1 --project               # current project instead of personal
    .\install.ps1 --uninstall             # remove it (same --agent / --project)

  If scripts are blocked, run:
    powershell -ExecutionPolicy Bypass -File .\install.ps1 --agent codex

  Remote (no clone):
    irm https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.ps1 | iex
    iex "& { $(irm https://raw.githubusercontent.com/revelino01/ml-model-builder-skill/main/install.ps1) } --agent codex --project"
#>

# A plain script (no param block) so that --agent style options reach $args.
$ErrorActionPreference = 'Stop'

$Usage = @'
Usage: install.ps1 [--agent NAME[,NAME...]] [--project] [--uninstall] [--list] [--help]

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

PowerShell spellings work too: -Agent, -Project, -Uninstall, -List, -Ref.
'@

# PowerShell hands "--agent codex,pi" over as an array; turn it back into "codex,pi".
$Tokens = New-Object System.Collections.Generic.List[string]
foreach ($arg in $args) {
    if ($null -eq $arg) { continue }
    if ($arg -is [array]) { $Tokens.Add((@($arg) -join ',')) } else { $Tokens.Add([string]$arg) }
}

$Agent = New-Object System.Collections.Generic.List[string]
$Project = $false
$Uninstall = $false
$List = $false
$Ref = $null
$Help = $false

$i = 0
while ($i -lt $Tokens.Count) {
    $tok = $Tokens[$i]
    $name = $tok
    $value = $null
    if ($tok -match '^(--?[A-Za-z?]+)[=:](.*)$') { $name = $Matches[1]; $value = $Matches[2] }
    switch ($name.ToLowerInvariant()) {
        { $_ -in '--agent', '-agent', '-a' } {
            if (-not $value) {
                $i++
                if ($i -ge $Tokens.Count) { throw '--agent needs a value.' }
                $value = $Tokens[$i]
                # Also take "codex, pi" written with spaces after commas.
                while ($value.EndsWith(',') -and ($i + 1) -lt $Tokens.Count) { $i++; $value += $Tokens[$i] }
            }
            $Agent.Add($value)
        }
        { $_ -in '--project', '-project', '-p' } { $Project = $true }
        { $_ -in '--uninstall', '-uninstall', '-u' } { $Uninstall = $true }
        { $_ -in '--list', '-list' } { $List = $true }
        { $_ -in '--ref', '-ref' } {
            if (-not $value) {
                $i++
                if ($i -ge $Tokens.Count) { throw '--ref needs a value.' }
                $value = $Tokens[$i]
            }
            $Ref = $value
        }
        { $_ -in '--help', '-help', '-h', '-?', '/?' } { $Help = $true }
        default { Write-Host $Usage; throw "Unknown option: $tok" }
    }
    $i++
}
if ($Help) { Write-Host $Usage; return }
if ($Agent.Count -eq 0) { $Agent.Add('claude') }

$SkillName = 'ml-model-builder'
$Repo = 'revelino01/ml-model-builder-skill'
if ($env:ML_SKILL_REPO) { $Repo = $env:ML_SKILL_REPO }
if (-not $Ref) { $Ref = $env:ML_SKILL_REF }
if (-not $Ref) { $Ref = 'main' }

$Supported = @('claude', 'agy', 'hermes', 'codex', 'opencode', 'pi')
$Labels = @{
    claude = 'Claude Code'; agy = 'Antigravity'; hermes = 'Hermes Agent'
    codex = 'Codex'; opencode = 'OpenCode'; pi = 'Pi'
}

# Expand "all", accept aliases and comma lists, check names, drop repeats.
$Agents = New-Object System.Collections.Generic.List[string]
foreach ($item in $Agent) {
    foreach ($raw in ($item -split ',')) {
        $a = $raw.Trim().ToLowerInvariant()
        if (-not $a) { continue }
        if ($a -eq 'antigravity') { $a = 'agy' }
        if ($a -eq 'claude-code') { $a = 'claude' }
        if ($a -eq 'all') {
            foreach ($s in $Supported) { if (-not $Agents.Contains($s)) { $Agents.Add($s) } }
            continue
        }
        if ($Supported -notcontains $a) { throw "Unknown agent: $a (choose from: $($Supported -join ', '), all)" }
        if (-not $Agents.Contains($a)) { $Agents.Add($a) }
    }
}
if ($Agents.Count -eq 0) { $Agents.Add('claude') }

$UserHome = $env:USERPROFILE
if (-not $UserHome) { $UserHome = $HOME }
if (-not $Project -and -not $UserHome) { throw 'Could not find your home folder (USERPROFILE / HOME is not set).' }
$ConfigHome = $env:XDG_CONFIG_HOME
if (-not $ConfigHome) { $ConfigHome = Join-Path $UserHome '.config' }

function Join-Parts([string]$Base, [string[]]$Parts) {
    $p = $Base
    foreach ($x in $Parts) { $p = Join-Path $p $x }
    return $p
}

# Where each agent loads skills from (the folder that holds <skill>\SKILL.md).
function Get-SkillsDir([string]$Name) {
    if ($Project) {
        $root = (Get-Location).Path
        switch ($Name) {
            'claude'   { return Join-Parts $root @('.claude', 'skills') }
            'agy'      { return Join-Parts $root @('.agents', 'skills') }
            'hermes'   { return Join-Parts $root @('.agents', 'skills') }
            'codex'    { return Join-Parts $root @('.agents', 'skills') }
            'opencode' { return Join-Parts $root @('.opencode', 'skills') }
            'pi'       { return Join-Parts $root @('.agents', 'skills') }
        }
    } else {
        switch ($Name) {
            'claude'   { return Join-Parts $UserHome @('.claude', 'skills') }
            'agy'      { return Join-Parts $UserHome @('.gemini', 'config', 'skills') }
            'hermes'   { return Join-Parts $UserHome @('.hermes', 'skills') }
            'codex'    { return Join-Parts $UserHome @('.agents', 'skills') }
            'opencode' { return Join-Parts $ConfigHome @('opencode', 'skills') }
            'pi'       { return Join-Parts $UserHome @('.agents', 'skills') }
        }
    }
}

# One copy per folder; agents that share a folder share the copy.
$Targets = New-Object System.Collections.ArrayList
function Add-Target([string]$Dir, [string]$Label) {
    foreach ($t in $Targets) {
        if ($t.Dir -eq $Dir) { $t.Label = "$($t.Label), $Label"; return }
    }
    [void]$Targets.Add([pscustomobject]@{ Dir = $Dir; Label = $Label })
}

foreach ($a in $Agents) {
    # OpenCode also reads the Claude Code and .agents skill folders. If one of
    # those is already a target, a second copy would make the skill appear twice.
    if ($a -eq 'opencode' -and -not $Uninstall) {
        $shared = $null
        $readable = @((Get-SkillsDir 'claude'), (Get-SkillsDir 'codex'))
        foreach ($o in $Agents) {
            if ($o -eq 'opencode' -or $shared) { continue }
            $d = Get-SkillsDir $o
            if ($readable -contains $d) { $shared = $d }
        }
        if ($shared) { Add-Target $shared 'OpenCode'; continue }
    }
    Add-Target (Get-SkillsDir $a) $Labels[$a]
}

if ($List) {
    foreach ($t in $Targets) { Write-Host "$($t.Label): $(Join-Path $t.Dir $SkillName)" }
    return
}

if ($Uninstall) {
    foreach ($t in $Targets) {
        $dest = Join-Path $t.Dir $SkillName
        if (Test-Path -LiteralPath $dest) {
            Remove-Item -LiteralPath $dest -Recurse -Force
            Write-Host "Removed for $($t.Label): $dest"
        } else {
            Write-Host "Nothing to remove for $($t.Label): $dest does not exist."
        }
    }
    return
}

$Tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("ml-skill-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $Tmp | Out-Null
$Stage = $null

try {
    # Find the skill folder: next to this script if run from a clone, else download.
    $Src = $null
    if ($PSScriptRoot) {
        $Local = Join-Parts $PSScriptRoot @('skills', $SkillName)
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
            Join-Parts $_.FullName @('skills', $SkillName)
        } | Where-Object { Test-Path -LiteralPath (Join-Path $_ 'SKILL.md') } | Select-Object -First 1
        if (-not $Found) { throw "The download doesn't contain skills/$SkillName/SKILL.md." }
        $Src = $Found
    }

    foreach ($t in $Targets) {
        $dest = Join-Path $t.Dir $SkillName
        New-Item -ItemType Directory -Path $t.Dir -Force | Out-Null

        # Stage next to the destination, then swap, so a failed copy never leaves half a skill.
        $Stage = Join-Path $t.Dir (".$SkillName.installing." + [guid]::NewGuid().ToString('N'))
        Copy-Item -LiteralPath $Src -Destination $Stage -Recurse

        if (Test-Path -LiteralPath $dest) {
            Write-Host "An existing copy was found at $dest and is being replaced."
            Remove-Item -LiteralPath $dest -Recurse -Force
        }
        Move-Item -LiteralPath $Stage -Destination $dest
        $Stage = $null
        Write-Host "Installed for $($t.Label): $dest"
    }

    if ($Project -and $Agents.Contains('hermes')) {
        Write-Host "Hermes Agent loads project skills only after you trust the project: run 'hermes skills trust' in it."
    }
    Write-Host 'Restart your agent (or start a new session) to pick it up.'
}
finally {
    if ($Stage -and (Test-Path -LiteralPath $Stage)) { Remove-Item -LiteralPath $Stage -Recurse -Force }
    Remove-Item -LiteralPath $Tmp -Recurse -Force -ErrorAction SilentlyContinue
}
