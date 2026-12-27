param([string]$Engine = $env:GODOT4, [switch]$Verify, [switch]$Visual)
$ErrorActionPreference = 'Stop'
if (!$Engine) { $Engine='godot' }
$engine = (Get-Command $Engine -CommandType Application -ErrorAction Stop).Source
$root = (Resolve-Path -LiteralPath "$PSScriptRoot\..").Path
$game = Join-Path $root 'game'
$checks = (New-Item -ItemType Directory -Force -Path "$root\dist\checks").FullName
$target = Join-Path $root 'dist\Chongqing.exe'
if (!(Test-Path -LiteralPath "$game\assets\sans.ttf")) { & "$PSScriptRoot\restore-shared.ps1" }

function Invoke-JournalCheck([string]$App,[string]$Name,[string]$Arguments,[string]$Success) {
    $log = Join-Path $checks ($Name + '.log')
    Write-Host "[$Name] $log"
    $proc = Start-Process -Wait -WindowStyle Hidden -PassThru -FilePath $App -WorkingDirectory $game -ArgumentList "--log-file ""$log"" $Arguments"
    $logText = Get-Content -LiteralPath $log -Raw -Encoding utf8
    if ($proc.ExitCode -ne 0 -or $logText -match '(?m)^(SCRIPT |SHADER )?ERROR:|^\[FAIL\]' -or ($Success -and $logText -notmatch $Success)) {
        throw "Check failed. $log"
    }
}
Invoke-JournalCheck $engine import '--headless --import' ''
Invoke-JournalCheck $engine script '--headless --check-only --script res://scripts/main.gd' ''
Invoke-JournalCheck $engine export "--headless --export-release ""Windows Desktop"" ""$target""" ''
if ($Verify) {
    Invoke-JournalCheck $target routes "--headless --fixed-fps 60 -- ""--shots=$checks\sample"" --checks --extra --do=routes,hud,events,cable,cruise,life,transit,bike,fishing,weather,arch,shipping --require-cards" '\[City\] auto-check 0 errors'
}
if ($Visual) {
    Invoke-JournalCheck $target visual "--position -6200,-4600 --audio-driver Dummy --resolution 1600x900 -- ""--shots=$checks\frames"" --sites --frames=12 --cover --extra --do=hud,weather,window,controls --test-exit --require-cards" '\[City\] auto-check 0 errors'
}
Get-Item -LiteralPath $target | Format-Table Name, Length, LastWriteTime
