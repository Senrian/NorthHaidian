param([string]$Archive = "")
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$game = (Resolve-Path -LiteralPath (Join-Path $root 'game')).Path
$target = Join-Path $game 'assets'
$name = 'NorthHaidian-v1.1.0-assets.zip'
$sha = '0ae2d1940cd4b92c0630de7213098b85f04d8a536645ca6e863179afc6ee35a4'
if (Test-Path -LiteralPath $target) {
    throw "已存在 $target 。为保留本地修改，请换用一个新解压的源码目录。"
}
$store = New-Item -ItemType Directory -Force -Path (Join-Path $root '.downloads')
if (!$Archive) {
    $Archive = Join-Path $store.FullName $name
    if (!(Test-Path -LiteralPath $Archive)) {
        $url = "https://github.com/Senrian/NorthHaidian/releases/download/v1.1.0/$name"
        $temporary = Join-Path $store.FullName ([guid]::NewGuid().ToString() + '.part')
        Write-Host '正在从 GitHub 获取模型、贴图和地图资源'
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -Uri $url -OutFile $temporary -UseBasicParsing
        if ((Get-FileHash -LiteralPath $temporary -Algorithm SHA256).Hash -ne $sha) {
            throw '下载文件校验失败，未修改游戏目录。'
        }
        Move-Item -LiteralPath $temporary -Destination $Archive -ErrorAction Stop
    }
}
$file = (Resolve-Path -LiteralPath $Archive).Path
if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $sha) {
    throw "校验失败。请从 v1.1.0 下载 $name 后重试。"
}
$work = Join-Path $store.FullName ([guid]::NewGuid().ToString())
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::ExtractToDirectory($file, $work)
$staged = (Resolve-Path -LiteralPath (Join-Path $work 'assets')).Path
foreach ($item in 'west_land.bin','streets.scn','scenery/115.bin','fonts/NotoSerifSC-VF.ttf') {
    if (!(Test-Path -LiteralPath (Join-Path $staged $item) -PathType Leaf)) { throw "资源缺失 $item" }
}
[System.IO.Directory]::Move($staged,$target)
Write-Host "已还原 $target"
Write-Host '用 Godot 4.8 导入 game/project.godot 即可运行。'
