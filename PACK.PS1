# Retro Erik using Codex
# Package and verify the complete DOS download and GitHub release assets.
param([string]$Python = 'python')
$ErrorActionPreference = 'Stop'
& $Python (Join-Path $PSScriptRoot 'tools\release.py')
if ($LASTEXITCODE -ne 0) { throw 'Release packaging failed; inspect the Python error above.' }
