# Restore the exact set of shared art. No writes to the Beijing project.
param([string]$SourceDir = (Join-Path $PSScriptRoot '..\..\..\game\assets'))
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath "$PSScriptRoot\..").Path
$assets = Join-Path $root 'game\assets'
if (-not (Test-Path -LiteralPath $SourceDir -PathType Container)) {
    throw 'Restore game/assets at the repository root with tools/restore-assets.ps1 first.'
}
$source = (Resolve-Path -LiteralPath $SourceDir).Path
$table = @(Import-Csv -LiteralPath "$PSScriptRoot\shared.csv")
if ($table.Count -ne 112) { throw "Incomplete shared.csv" }
$queue = @()
foreach ($entry in $table) {
    $from = [IO.Path]::GetFullPath((Join-Path $source $entry.source))
    $to = [IO.Path]::GetFullPath((Join-Path $assets $entry.destination))
    if (!$from.StartsWith($source+'\',[StringComparison]::OrdinalIgnoreCase) -or !$to.StartsWith($assets+'\',[StringComparison]::OrdinalIgnoreCase)) {
        throw 'Asset path outside project'
    }
    if ((Get-FileHash -LiteralPath $from -Algorithm SHA256).Hash -ne $entry.sha256) {
        throw "Source asset differs from v1.1.0, please check $from"
    }
    if (Test-Path -LiteralPath $to) {
        if ((Get-FileHash -LiteralPath $to -Algorithm SHA256).Hash -ne $entry.sha256) {
            throw "Your file differs. It will be left untouched. $to"
        }
    } else {
        $queue += ,@($from,$to)
    }
}
foreach ($pair in $queue) {
    $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($pair[1]))
    [IO.File]::Copy($pair[0],$pair[1],$false)
}
Write-Output "$($table.Count) assets verified, $($queue.Count) copied."
