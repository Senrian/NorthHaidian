param([string]$Engine=$env:GODOT4,[switch]$Verify,[switch]$UseBakedScene,[switch]$FullRun)
$ErrorActionPreference = "Stop"
if (!$Engine) { $Engine = "godot" }
$engine = (Get-Command $Engine -CommandType Application -ErrorAction Stop).Source
$base = (Resolve-Path "$PSScriptRoot\..").Path
$build = New-Item -ItemType Directory -Force -Path "$base\dist\checks"
$target = "$base\dist\HaidianField.exe"
if (!(Test-Path -LiteralPath "$PSScriptRoot\assets\west_land.bin")) { throw '请先按 docs/build.md 的说明还原资源包。' }

$null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target)
function Invoke-RoamBuildStep {
    param([string]$App,[string]$Name,[string]$Arguments,[string]$Success)
    $log = Join-Path $build ($Name + '.log')
    Write-Host "[$Name] $log"
    $proc = Start-Process -Wait -WindowStyle Hidden -PassThru -FilePath $App -WorkingDirectory $PSScriptRoot -ArgumentList "--log-file ""$log"" $Arguments"
    $logText = Get-Content -LiteralPath $log -Raw -Encoding utf8
    if ($proc.ExitCode -ne 0 -or $logText -match '(?m)^(SCRIPT |SHADER )?ERROR:' -or ($Success -and $logText -notmatch $Success)) {
        throw "检查失败，请查看 $log"
    }
}
Invoke-RoamBuildStep $engine import '--headless --import' ''
Invoke-RoamBuildStep $engine check '--headless --check-only --script scripts/main.gd' ''
if (!$UseBakedScene) {
    Invoke-RoamBuildStep $engine bake '--position -6500,-4200 --script bake.gd' '\[Bake\] scene 0 /'
}
if (!(Test-Path -LiteralPath "$PSScriptRoot\assets\streets.scn")) { throw '缺少烘焙场景' }
Invoke-RoamBuildStep $engine export "--headless --export-release ""Windows Desktop"" ""$target""" ''
if (!(Test-Path -LiteralPath $target)) { throw '缺少导出文件' }
if ($Verify -or $FullRun) {
    $argsPrefix = "--position -6000,-4000 -- ""--shots=$build\shots"" --size=1152x648 --frames=6"
    Invoke-RoamBuildStep $target street "--headless --fixed-fps 60 -- ""--shots=$build\mall"" --city-test --mall-walk" '\[Street\] done \[\]'
    Invoke-RoamBuildStep $target visit "$argsPrefix --visit-test" '\[VisitQA\] done \[\]'
    Invoke-RoamBuildStep $target audit "$argsPrefix --audit" '\[Audit\] done, failures 0'
    Invoke-RoamBuildStep $target climb "$argsPrefix --climb" '\[Climb\] done · failures \[\]'
    Invoke-RoamBuildStep $target physics "$argsPrefix --selftest" '\[selftest\] done · failures 0'
}
if ($FullRun) {
    Invoke-RoamBuildStep $target journey "$argsPrefix --journey" '\[Journey\] done \[\]'
    Invoke-RoamBuildStep $target guided "$argsPrefix --wall-guide" '\[Guided\] done \[\]'
    Invoke-RoamBuildStep $target walls "$argsPrefix --walls" '\[Walls\] done \[\]'
    Invoke-RoamBuildStep $target gates "$argsPrefix --gates" '\[Gates\] done \[\]'
    Invoke-RoamBuildStep $target riding "$argsPrefix --ride --quick" '\[Ride\] done \[\]'
    Invoke-RoamBuildStep $target return_trip "$argsPrefix --ride --quick --reverse" '\[Ride\] done \[\]'
    Invoke-RoamBuildStep $target window "$argsPrefix --window-test" '\[WindowTest\] passes 18'
}
Get-Item -LiteralPath $target | Format-Table Name, Length, LastWriteTime

