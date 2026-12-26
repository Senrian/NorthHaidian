param(
    [string]$Executable = (Join-Path $PSScriptRoot '..\dist\HaidianField.exe'),
    [ValidateSet('Map','Stores','Trail','Lake')][string[]]$Cases = @('Map','Stores','Trail','Lake'),
    [string]$LogDirectory = (Join-Path $PSScriptRoot '..\dist\checks')
)
$ErrorActionPreference = 'Stop'
$app = (Resolve-Path -LiteralPath $Executable).Path
$folder = Split-Path -Path $app -Parent
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$output = (New-Item -ItemType Directory -Force -Path (Join-Path $LogDirectory $stamp)).FullName
$tests = @{
    Lake = @('--lake --lake-test --drive', '\[LakeCheck\].*errors \[\]')
    Map = @('--map-test', '\[MapCheck\] 125 sites,.*failures \[\]')
    Stores = @('--city-test --mall-walk', '\[Street\] done \[\]')
    Trail = @('--west-test', '\[West\] failures \[\]')
}
foreach ($name in $Cases) {
    $log = Join-Path $output "$name.log"
    $shots = Join-Path $output $name
    $flags = $tests[$name][0]
    $argsText = "--headless --fixed-fps 60 --log-file ""$log"" -- ""--shots=$shots"" $flags"
    Write-Host "[$name] $log"
    $proc = Start-Process -FilePath $app -WorkingDirectory $folder -WindowStyle Hidden -PassThru -ArgumentList $argsText
    if (!$proc.HasExited) { $proc.PriorityClass = 'BelowNormal' }
    $proc.WaitForExit()
    $data = Get-Content -LiteralPath $log -Raw -Encoding utf8
    # The game can reach the last checkpoint and still fail during engine shutdown.
    if ($proc.ExitCode -ne 0 -or !$data -or $data -match '(?m)^(SCRIPT |SHADER )?ERROR:' -or $data -notmatch $tests[$name][1]) {
        throw "Test $name failed (exit $($proc.ExitCode)). Check $log"
    }
    Write-Host "[$name] Passed (exit 0)"
}
