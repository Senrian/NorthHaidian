# Requires the .NET Framework compiler on 64-bit Windows.
param([string]$OutputDir = (Join-Path $PSScriptRoot '..\dist\都市漫记'))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$dest = (New-Item -ItemType Directory -Force -Path $OutputDir).FullName
$exe = Join-Path $dest '都市漫记.exe'
$logo = (Resolve-Path -LiteralPath "$PSScriptRoot\..\game\field\emblem.png").Path
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$icon = Join-Path $dest ([guid]::NewGuid().ToString('N') + '.ico')
$source = [Drawing.Bitmap]::FromFile($logo)
$parts = New-Object System.Collections.ArrayList
try {
    $sizes = @(16, 24, 32, 48, 64, 128, 256)
    foreach ($s in $sizes) {
        $bit = New-Object Drawing.Bitmap($s,$s)
        $gr = [Drawing.Graphics]::FromImage($bit)
        $memory = New-Object IO.MemoryStream
        try {
            $gr.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $gr.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $gr.DrawImage($source, 0, 0, $s, $s)
            $bit.Save($memory,[Drawing.Imaging.ImageFormat]::Png)
            $null = $parts.Add($memory.ToArray())
        } finally { $memory.Dispose(); $gr.Dispose(); $bit.Dispose() }
    }
    $writer = [IO.BinaryWriter]::new([IO.File]::Open($icon,[IO.FileMode]::CreateNew))
    try {
        $writer.Write([uint16]0)
        $writer.Write([uint16]1)
        $writer.Write([uint16]$sizes.Count)
        $offset = 6 + 16*$sizes.Count
        for ($i=0; $i -lt $sizes.Count; $i++) {
            $writer.Write([byte]($sizes[$i]%256))
            $writer.Write([byte]($sizes[$i]%256))
            $writer.Write([uint16]0)
            $writer.Write([uint16]1)
            $writer.Write([uint16]32)
            $writer.Write([uint32]$parts[$i].Length)
            $writer.Write([uint32]$offset)
            $offset += $parts[$i].Length
        }
        foreach ($part in $parts) { $writer.Write([byte[]]$part) }
    } finally { $writer.Dispose() }
    & $csc /nologo /optimize+ /target:winexe /platform:x64 /codepage:65001 "/out:$exe" "/win32icon:$icon" /r:System.Drawing.dll /r:System.Windows.Forms.dll "/resource:$logo,mark.png" "/resource:$PSScriptRoot\art\beijing.jpg,beijing.jpg" "/resource:$PSScriptRoot\art\chongqing.jpg,chongqing.jpg" "$PSScriptRoot\Journal.cs"
    if ($LASTEXITCODE -ne 0) { throw "Launcher compilation failed." }
    Get-Item -LiteralPath $exe | Select-Object Name, Length, LastWriteTime
} finally {
    $source.Dispose()
    if (Test-Path -LiteralPath $icon) { Remove-Item -LiteralPath $icon }
}
