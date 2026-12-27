# Run locally on Windows after copying HaidianField.exe to the play folder.
param([Parameter(Mandatory=$true)][string]$InstallDir)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $InstallDir).Path
$app = (Get-Item -LiteralPath (Join-Path $root 'HaidianField.exe')).FullName
$routes = (New-Item -ItemType Directory -Force -Path (Join-Path $root '线路')).FullName
$shell = New-Object -ComObject WScript.Shell

function New-HaidianRoute([string]$Name, [string]$Flags, [string]$Description) {
    $path = Join-Path $routes ($Name + '.lnk')
    $link = $shell.CreateShortcut($path)
    if ((Test-Path -LiteralPath $path) -and $link.TargetPath -ne $app) {
        throw "Existing shortcut belongs to another copy. $path"
    }
    $link.TargetPath = $app
    $link.WorkingDirectory = $root
    $link.Arguments = $Flags
    $link.IconLocation = $app + ',0'
    $link.WindowStyle = 1
    $link.Description = $Description
    $link.Save()
    $saved = $shell.CreateShortcut($path)
    if ($saved.TargetPath -ne $app -or $saved.Arguments -ne $Flags -or $saved.WorkingDirectory -ne $root) {
        throw "Failed to verify shortcut. $path"
    }
    Write-Output $path
}

New-HaidianRoute '01  颐和园 · 长廊' '-- --summer' '从临水画廊出发，沿湖走到排云殿，再上佛香阁。'
New-HaidianRoute '02  圆明园 · 大水法' '-- --ruins' '从大水法遗址出发，近看远瀛观石柱，再去黄花阵。'
New-HaidianRoute '03  槐溪村 · 山间小院' '-- --valley' '进门炒栗子，或沿山路去听泉桥看瀑布。'
New-HaidianRoute '04  太舞小镇 · 步行街' '-- --taiwoo' '沿街向西，经礼堂广场到缆车站。'
New-HaidianRoute '05  海坨小镇 · 湖畔咖啡' '-- --haituo' '从湖岸出发，去草甸山道按回车登山。'
New-HaidianRoute '06  芦雪潭 · 钓鱼' '-- --fish' '按 E 就座，按空格抛竿，漂尖下沉后按住收线。'
New-HaidianRoute '07  西山 · 杏花坞' '-- --west' '从杏花坞出发，沿西山道步行或骑车。'
New-HaidianRoute '08  芦雪潭 · 划船' '-- --lake' '在两根灯桩间按 E 登船，W、A、S、D 控船。'
New-HaidianRoute '09  颐和园 · 高清晨光' '-- --summer --high --dawn' '高清画质，清晨漫步长廊。'
New-HaidianRoute '10  槐溪村 · 轻量窗口' '--rendering-method mobile -- --valley --safe' '低负载画质，保留原生文字，适合边玩边切换窗口。'
