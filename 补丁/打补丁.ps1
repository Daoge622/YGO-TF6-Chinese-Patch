param([string]$Source)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$patch = Join-Path $here 'TF6-汉化.tfpatch'

if (-not $Source) {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = '选择 Play 汉化版 ISO（YuGiOh_TF6_By_Play.iso）'
    $dlg.Filter = 'PSP ISO (*.iso)|*.iso'
    if ($dlg.ShowDialog() -ne 'OK') { exit 1 }
    $Source = $dlg.FileName
}
$target = Join-Path (Split-Path -Parent $Source) '游戏王5D卡片力量6-汉化版.iso'

$gz = New-Object System.IO.Compression.GZipStream ([IO.File]::OpenRead($patch)), ([IO.Compression.CompressionMode]::Decompress)
$r = New-Object System.IO.BinaryReader $gz
$magic = [Text.Encoding]::ASCII.GetString($r.ReadBytes(5))
if ($magic -ne 'TF6P1') { throw '补丁文件损坏' }
$srcHash = -join ($r.ReadBytes(32) | ForEach-Object { $_.ToString('x2') })
$dstHash = -join ($r.ReadBytes(32) | ForEach-Object { $_.ToString('x2') })
$size = $r.ReadUInt64()

Write-Host '正在校验原版 ISO……'
if ((Get-FileHash -Algorithm SHA256 $Source).Hash.ToLower() -ne $srcHash) {
    throw '所选 ISO 不是本补丁对应的 Play 汉化版（YuGiOh_TF6_By_Play.iso，SHA256 54c2d75c…）'
}

Write-Host '正在复制……'
Copy-Item $Source $target -Force
$out = [IO.File]::Open($target, 'Open', 'ReadWrite')
try {
    Write-Host '正在打补丁……'
    while ($true) {
        try { $off = $r.ReadUInt64() } catch [IO.EndOfStreamException] { break }
        $len = $r.ReadUInt32()
        $data = $r.ReadBytes($len)
        $out.Position = [long]$off
        $out.Write($data, 0, $len)
    }
} finally { $out.Close(); $r.Close() }

Write-Host '正在校验结果……'
if ((Get-FileHash -Algorithm SHA256 $target).Hash.ToLower() -ne $dstHash) {
    Remove-Item $target
    throw '打补丁后校验失败，已删除输出文件'
}
Write-Host "完成：$target"
