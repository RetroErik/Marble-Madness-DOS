# Retro Erik using Codex
# https://www.youtube.com/@RetroErik
# Build the 8086 startup patch while retaining the exact original game.

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$gameRoot = Join-Path $projectRoot 'game'
$buildRoot = Join-Path $projectRoot 'build'
$originalHash = '47B7773E66E9862A31711C66FD3EEA9E94D395393C284D8FDED04D027FFF2B75'
$activePath = Join-Path $gameRoot 'MAIN.PTL'
$originalFolder = Join-Path $gameRoot 'ORIGINAL'
$originalPath = Join-Path $originalFolder 'MAIN.PTL'
$newPath = Join-Path $buildRoot 'MAIN.NEW'
$loaderPath = Join-Path $gameRoot 'MARBLE.COM'
$originalLoaderPath = Join-Path $originalFolder 'MARBLE.COM'
$loaderHash = '6E1C0C892A0F0BD3D0B0232362D396F6C0C4572394160DF7B44036E8F3695940'

if (-not (Test-Path -LiteralPath $originalPath)) {
    if ((Get-FileHash -LiteralPath $activePath -Algorithm SHA256).Hash -ne $originalHash) {
        throw 'MAIN.PTL does not match the supported release; no files changed.'
    }
    New-Item -ItemType Directory -Path $originalFolder -Force | Out-Null
    Copy-Item -LiteralPath $activePath -Destination $originalPath
}
if ((Get-FileHash -LiteralPath $originalPath -Algorithm SHA256).Hash -ne $originalHash) {
    throw 'ORIGINAL\MAIN.PTL does not match the supported release.'
}
if (-not (Test-Path -LiteralPath $originalLoaderPath)) {
    if ((Get-FileHash -LiteralPath $loaderPath -Algorithm SHA256).Hash -ne $loaderHash) {
        throw 'MARBLE.COM does not match the supported original loader.'
    }
    Copy-Item -LiteralPath $loaderPath -Destination $originalLoaderPath
}
if ((Get-FileHash -LiteralPath $originalLoaderPath -Algorithm SHA256).Hash -ne $loaderHash) {
    throw 'ORIGINAL\MARBLE.COM does not match the supported release.'
}

New-Item -ItemType Directory -Path $buildRoot -Force | Out-Null
Push-Location -LiteralPath $projectRoot
try {
    & nasm -f bin -w+all -Werror -o build/MAIN.NEW -l build/CGAOPT.LST src/CGAOPT.ASM
    if ($LASTEXITCODE -ne 0) { throw 'NASM failed; active MAIN.PTL was not replaced.' }

    $originalBytes = [System.IO.File]::ReadAllBytes($originalPath)
    $newBytes = [System.IO.File]::ReadAllBytes($newPath)
    if ($newBytes.Length -le $originalBytes.Length -or $newBytes.Length + 0x100 -gt 0xac00) {
        throw 'The assembled image has an unexpected size.'
    }
    if ($newBytes[0x38] -ne 0xe9) { throw 'The entry jump is missing.' }
    $patchRanges = @(@(0x38,0x3b), @(0x500,0x50d), @(0x525,0x535), @(0x540,0x55c), @(0x5a3,0x5a7), @(0x6bf,0x6c2), @(0x6de,0x6e1),
        @(0x705,0x70b), @(0x718,0x71b), @(0x817,0x81b), @(0x837,0x83c), @(0x872,0x882), @(0x8be,0x8c1), @(0x907,0x963),
        @(0x97f,0x982), @(0x988,0x9af), @(0xd1c,0xd1f), @(0xd26,0xd2d), @(0xd44,0xd66), @(0xd70,0xd73),
        @(0xddf,0xde3), @(0x57b4,0x583f))
    for ($byteIndex = 0; $byteIndex -lt $originalBytes.Length; $byteIndex++) {
        $allowed = $false
        foreach ($range in $patchRanges) {
            if ($byteIndex -ge $range[0] -and $byteIndex -lt $range[1]) { $allowed = $true; break }
        }
        if ($allowed) { continue }
        if ($newBytes[$byteIndex] -ne $originalBytes[$byteIndex]) {
            throw ('Unexpected original-code change at file offset {0:X4}.' -f $byteIndex)
        }
    }

    $loaderBytes = [System.IO.File]::ReadAllBytes($originalLoaderPath)
    if ([BitConverter]::ToString($loaderBytes[0xbf9..0xbfb]) -ne 'E9-04-02') {
        throw 'The original intro jump was not found.'
    }
    $loaderBytes[0xbfa] = 0
    $loaderBytes[0xbfb] = 0
    Move-Item -LiteralPath $newPath -Destination $activePath -Force
    [System.IO.File]::WriteAllBytes($loaderPath, $loaderBytes)
    Write-Output ('Built game/MAIN.PTL: {0} bytes; MARBLE.COM intro removed; originals in game/ORIGINAL.' -f $newBytes.Length)
    Write-Output 'MARBLE /C: composite; /T: Tandy hardware; /P: VGA/MCGA Tandy colours. Default: 32 updates/sec.'
    Write-Output 'F2: PC speaker/Tandy/Off; F3: mute/restore. /S:C0, /S:1E0 or /S:2C0 selects the PSG port.'
}
finally {
    Pop-Location
}
