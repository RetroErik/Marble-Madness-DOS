# Retro Erik using Codex
# Exercise the patched game with Staging's composite renderer.
param(
    [Parameter(Mandatory=$true)][string]$DosboxPath,
    [ValidateSet('cga','tandy','vgaonly','svga_s3')][string]$Machine = 'cga',
    [switch]$ForceTandy,
    [switch]$TandyPalette,
    [switch]$AudioChecks,
    [ValidateSet('C0','1E0','2C0')][string]$SoundPort = 'C0'
)
$ErrorActionPreference='Stop'
$projectRoot=Split-Path -Parent $PSScriptRoot
$gameRoot=Join-Path $projectRoot 'game'
$workRoot=Join-Path $PSScriptRoot ('STAGE-' + $Machine.ToUpperInvariant())
New-Item -ItemType Directory -Path $workRoot -Force | Out-Null
foreach ($file in @('MARBLE.COM','MAIN.PTL','1.PIC','2.PIC','3.PIC','4.PIC','5.PIC','6.PIC')) {
    Copy-Item -LiteralPath (Join-Path $gameRoot $file) -Destination $workRoot
}
$listing=[IO.File]::ReadAllText((Join-Path $projectRoot 'build\CGAOPT.LST'))
$menuFlag=[Convert]::ToInt32([regex]::Match($listing,'(?m)^\s*\d+\s+([0-9A-F]{8})\s+\S+\s+in_menu db').Groups[1].Value,16)+0x100
$pauseFlag=[Convert]::ToInt32([regex]::Match($listing,'(?m)^\s*\d+\s+([0-9A-F]{8})\s+\S+\s+pause_request db').Groups[1].Value,16)+0x100
$extraOption=if ($ForceTandy) { ' /T' } else { '' }
if ($TandyPalette) { $extraOption += ' /P' }
if ($AudioChecks) { $extraOption += ' /S:' + $SoundPort }
$listener=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
$listener.Start()
$port=$listener.LocalEndpoint.Port
$listener.Stop()
$api='http://127.0.0.1:'+$port+'/api/v1'
$configuration=@"
[sdl]
output=texture
texture_renderer=software
[dosbox]
machine=$Machine
[cpu]
core=normal
cpu_cycles=10000
[composite]
composite=on
[mixer]
nosound=true
[speaker]
tandy=on
[joystick]
joysticktype=none
[webserver]
webserver_enabled=on
webserver_bind_address=127.0.0.1
webserver_port=$port
[autoexec]
mount c .
c:
marble /c$extraOption
echo EXITED>DONE.TXT
exit
"@
$configPath=Join-Path $workRoot 'NTSC.CONF'
[IO.File]::WriteAllText($configPath,$configuration,[Text.Encoding]::ASCII)
$donePath=Join-Path $workRoot 'DONE.TXT'
if (Test-Path -LiteralPath $donePath) { Remove-Item -LiteralPath $donePath }
function Read-Bytes([string]$Address,[int]$Count) {
    $result=Invoke-RestMethod -Uri "$api/memory/$Address/$Count" -Headers @{Accept='application/json'} -TimeoutSec 3
    return ,([Convert]::FromBase64String($result.memory.data))
}
function Read-Game([int]$Offset) { return (Read-Bytes "$script:gameSegment/$Offset" 1)[0] }
function Key([byte]$Ascii) {
    Invoke-RestMethod -Method Put -Uri "$api/memory/$script:gameSegment/2303" -ContentType 'application/octet-stream' -Body ([byte[]]@($Ascii)) -TimeoutSec 3 | Out-Null
}
function Wait-Game([int]$Offset,[int]$Expected) {
    $deadline=[DateTime]::UtcNow.AddSeconds(8)
    do {
        if ((Read-Game $Offset) -eq $Expected) { return }
        Start-Sleep -Milliseconds 40
    } while ([DateTime]::UtcNow -lt $deadline)
    throw ('Timed out waiting for game byte {0:X4} = {1}' -f $Offset,$Expected)
}
function Wait-Mode([int]$Expected) {
    $deadline=[DateTime]::UtcNow.AddSeconds(2)
    do {
        if ((Read-Bytes '0x449' 1)[0] -eq $Expected) { return }
        Start-Sleep -Milliseconds 40
    } while ([DateTime]::UtcNow -lt $deadline)
    throw ('Unexpected BIOS video mode; expected '+$Expected)
}
function Enter-Race {
    Key 49
    Wait-Game 0x40e 1
    for ($attempt=0;$attempt -lt 20;$attempt++) {
        Key 13
        Start-Sleep -Milliseconds 100
    }
    if ((Read-Game 0x4311) -eq 0) { throw 'Race did not start' }
}
$oldVideo=$env:SDL_VIDEODRIVER
$oldAudio=$env:SDL_AUDIODRIVER
$process=$null
try {
    $env:SDL_VIDEODRIVER='dummy'
    $env:SDL_AUDIODRIVER='dummy'
    $process=Start-Process -FilePath $DosboxPath -ArgumentList @('--noprimaryconf','--nolocalconf','--conf',('"'+$configPath+'"')) -WorkingDirectory $workRoot -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $workRoot 'NTSC.OUT') -RedirectStandardError (Join-Path $workRoot 'NTSC.ERR')
    $deadline=[DateTime]::UtcNow.AddSeconds(10)
    do {
        try {
            $cpu=Invoke-RestMethod -Uri "$api/cpu/state" -TimeoutSec 3
            $script:gameSegment=$cpu.registers.cs
            $signature=Read-Bytes "$script:gameSegment/1662" 5
            $ready=[BitConverter]::ToString($signature) -eq 'F6-06-FF-06-FF' -and (Read-Game $menuFlag) -eq 1
        } catch { $ready=$false; $lastApiError=$_.Exception.Message }
        if (-not $ready) { Start-Sleep -Milliseconds 100 }
    } while (-not $ready -and [DateTime]::UtcNow -lt $deadline)
    if (-not $ready) { throw ('Composite menu did not start: '+$lastApiError+'; segment='+$script:gameSegment+'; menu flag offset='+$menuFlag) }
    Wait-Game 0x6ff 255
    Wait-Game 0x700 $(if ($Machine -eq 'tandy' -or $ForceTandy) { 255 } else { 0 })
    Wait-Mode 4
    if ($AudioChecks) {
        function Audio-Symbol([string]$Name) {
            return [Convert]::ToInt32([regex]::Match($listing,('(?m)^\s*\d+\s+([0-9A-F]{8})\s+\S+\s+'+$Name+' db')).Groups[1].Value,16)+0x100
        }
        $audioMode=Audio-Symbol 'audio_mode'
        $audioDevice=Audio-Symbol 'audio_device'
        $audioRequest=Audio-Symbol 'audio_request'
        $initialAudio=if ($Machine -eq 'tandy' -or $ForceTandy) { 1 } else { 0 }
        Wait-Game $audioMode $initialAudio
        function Audio-Key([int]$Request,[int]$Expected) {
            Invoke-RestMethod -Method Put -Uri "$api/memory/$script:gameSegment/$audioRequest" -ContentType 'application/octet-stream' -Body ([byte[]]@($Request)) -TimeoutSec 3 | Out-Null
            Key $(if ($Request -eq 1) { 11 } else { 12 })
            Wait-Game $audioMode $Expected
            Wait-Game 0x63f $(if ($Expected -eq 2) { 255 } else { 0 })
        }
        for ($change=1; $change -le 3; $change++) { Audio-Key 1 (($initialAudio+$change)%3) }
        Audio-Key 2 2
        Audio-Key 2 $initialAudio
    }
    if ($Machine -eq 'cga' -and -not $ForceTandy) {
        [IO.File]::WriteAllBytes((Join-Path $PSScriptRoot 'WORK\MENU1.BIN'), (Read-Bytes '0xb8000' 16384))
    }
    Key 67
    Wait-Game 0x6ff 0
    Wait-Mode 5
    Key 67
    Wait-Game 0x6ff 255
    Wait-Mode 4
    if ($Machine -in @('vgaonly','svga_s3')) {
        $colourFlag=[Convert]::ToInt32([regex]::Match($listing,'(?m)^\s*\d+\s+([0-9A-F]{8})\s+\S+\s+tandy_colours db').Groups[1].Value,16)+0x100
        $videoKind=[Convert]::ToInt32([regex]::Match($listing,'(?m)^\s*\d+\s+([0-9A-F]{8})\s+\S+\s+video_kind db').Groups[1].Value,16)+0x100
        Wait-Game $videoKind 1
        Wait-Game $colourFlag $(if ($TandyPalette) { 16 } else { 0 })
        Key 80
        Wait-Game $colourFlag $(if ($TandyPalette) { 0 } else { 16 })
        Key 80
        Wait-Game $colourFlag $(if ($TandyPalette) { 16 } else { 0 })
        Wait-Game 0x700 0
        Wait-Game 0x701 0
        # Capture mode-5 RGB output after testing both composite selections.
        Key 67
        Wait-Game 0x6ff 0
        Wait-Mode 5
        Start-Sleep -Milliseconds 100
        $pixelColours=[Convert]::ToInt32([regex]::Match($listing,'(?m)^\s*\d+\s+([0-9A-F]{8})\s+.+?\s+pixel_colours times').Groups[1].Value,16)+0x100
        [IO.File]::WriteAllBytes((Join-Path $workRoot 'MENU.BIN'), (Read-Bytes '0xb8000' 16384))
        [IO.File]::WriteAllBytes((Join-Path $workRoot 'MENU.PAL'), (Read-Bytes "$script:gameSegment/$pixelColours" 4))
    }
    Key 49
    Wait-Game 0x40e 1
    Key 27
    Wait-Game $menuFlag 1
    Enter-Race
    if ($AudioChecks) {
        # Exercise both drivers and mute while running, then leave Tandy audio
        # selected so Esc tests its independence from VGA/Tandy graphics.
        Audio-Key 1 (($initialAudio+1)%3)
        Audio-Key 1 (($initialAudio+2)%3)
        Audio-Key 1 $initialAudio
        if ($initialAudio -eq 0) { Audio-Key 1 1 }
        Audio-Key 2 2
        Audio-Key 2 1
        Wait-Game 0x701 255
        Wait-Game 0x700 $(if ($Machine -eq 'tandy' -or $ForceTandy) { 255 } else { 0 })
    }
    if ($Machine -in @('vgaonly','svga_s3')) {
        [IO.File]::WriteAllBytes((Join-Path $workRoot 'GAME.BIN'), (Read-Bytes '0xb8000' 16384))
        [IO.File]::WriteAllBytes((Join-Path $workRoot 'GAME.PAL'), (Read-Bytes "$script:gameSegment/$pixelColours" 4))
    }
    if ($Machine -eq 'cga' -and -not $ForceTandy) {
        [IO.File]::WriteAllBytes((Join-Path $PSScriptRoot 'WORK\GAME1.BIN'), (Read-Bytes '0xb8000' 16384))
    }
    $previous=Read-Game 0x432f
    $updates=0
    $timer=[Diagnostics.Stopwatch]::StartNew()
    for ($sample=0;$sample -lt 12;$sample++) {
        Start-Sleep -Milliseconds 100
        $current=Read-Game 0x432f
        $updates+=($current-$previous+32)%32
        $previous=$current
    }
    $fps=$updates/$timer.Elapsed.TotalSeconds
    if ($fps -lt 29 -or $fps -gt 34) { throw ('Unexpected update rate: {0:N2}' -f $fps) }
    # The raw E1 scan sequence is covered by VERIFY.PY. Here, deliver its
    # resulting flag to check a live race freezes, resumes, and accepts Esc.
    function Pause-Key([switch]$WhilePaused) {
        if (-not $WhilePaused) { Key 254 }
        Invoke-RestMethod -Method Put -Uri "$api/memory/$script:gameSegment/$pauseFlag" -ContentType 'application/octet-stream' -Body ([byte[]]@(255)) -TimeoutSec 3 | Out-Null
        if ($WhilePaused) { Key 254 }
    }
    Pause-Key
    Wait-Game $pauseFlag 0
    $pausedCounter=Read-Game 0x432f
    Start-Sleep -Milliseconds 350
    if ((Read-Game 0x432f) -ne $pausedCounter) { throw 'Race kept running while paused' }
    Pause-Key -WhilePaused
    Wait-Game $pauseFlag 0
    Start-Sleep -Milliseconds 150
    if ((Read-Game 0x432f) -eq $pausedCounter) { throw 'Pause did not resume the race' }
    Pause-Key
    Wait-Game $pauseFlag 0
    Key 27
    Wait-Game $menuFlag 1
    if ($AudioChecks) {
        Wait-Game $audioMode 1
        Wait-Game $audioDevice 1
        Wait-Game 0x63f 0
        if ($Machine -in @('vgaonly','svga_s3')) {
            Start-Sleep -Milliseconds 750
            [IO.File]::WriteAllBytes((Join-Path $workRoot 'MENU-V6.BIN'), (Read-Bytes '0xb8000' 16384))
            [IO.File]::WriteAllBytes((Join-Path $workRoot 'MENU-V6.PAL'), (Read-Bytes "$script:gameSegment/$pixelColours" 4))
        }
    }
    if ((Read-Game 0x6ff) -ne $(if ($Machine -in @('vgaonly','svga_s3')) { 0 } else { 255 })) { throw 'Esc lost the composite option' }
    if ($Machine -in @('vgaonly','svga_s3')) { Wait-Game $colourFlag $(if ($TandyPalette) { 16 } else { 0 }) }
    Key 27
    if (-not $process.WaitForExit(5000)) { throw 'Second Esc did not exit' }
    if (-not (Test-Path -LiteralPath $donePath)) { throw 'Did not return to the DOS batch' }
    $renderLog=[IO.File]::ReadAllText((Join-Path $workRoot 'NTSC.ERR'))
    if ($Machine -eq 'cga' -and $renderLog -notmatch '320x200 composite graphics mode 04h') { throw 'Composite renderer was not used' }
    $results=@(('PASS: DOSBox Staging machine={0}; force Tandy={1}.' -f $Machine,$ForceTandy),
        'PASS: /C startup; C off/on changes the actual BIOS video mode.',
        'PASS: Esc abandons name entry; a new game starts successfully.',
        ('PASS: Running race measured {0:N2} updates/sec.' -f $fps),
        'PASS: Pause freezes the race; Pause resumes; Esc works while paused.',
        'PASS: Esc returns to menu; next Esc returns to DOS.',
        'This checks the emulator renderer path, not physical NTSC colour.')
    $resultName=if ($Machine -eq 'cga' -and -not $ForceTandy) { 'NTSC.TXT' } elseif ($ForceTandy) { 'TANDY-FORCED.TXT' } else { 'TANDY-AUTO.TXT' }
    if ($Machine -in @('vgaonly','svga_s3')) {
        $resultName=if ($TandyPalette) { 'V5-VGA-P-LIVE.TXT' } else { 'V5-VGA-LIVE.TXT' }
        $results += 'PASS: automatic VGA detection; /P startup and P off/on; choice survives race/menu; Tandy sound stays disabled.'
    }
    if ($AudioChecks) {
        $resultName='V6-'+$Machine.ToUpperInvariant()+'-AUDIO'+$(if ($TandyPalette) { '-P' } else { '' })+'.TXT'
        $results=$results | Where-Object { $_ -notmatch 'Tandy sound stays disabled' }
        $results += ('PASS: audio default={0}; F2 cycles both drivers/off in menu and race; F3 mute/restores; sound port={1}.' -f $initialAudio,$SoundPort)
        $results += 'PASS: Tandy audio remains selected with graphics unchanged after Pause, Esc and menu return; output unmuted.'
    }
    [IO.File]::WriteAllLines((Join-Path $PSScriptRoot $resultName),$results,[Text.Encoding]::ASCII)
    $results | Write-Output
} finally {
    if ($process -and -not $process.HasExited) { $process.Kill() }
    $env:SDL_VIDEODRIVER=$oldVideo
    $env:SDL_AUDIODRIVER=$oldAudio
}
