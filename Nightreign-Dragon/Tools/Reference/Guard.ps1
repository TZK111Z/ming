param([ValidateSet('Main','Debug','Wardrobe')][string]$Variant='Main',[switch]$Check,[switch]$Inspect)
$ErrorActionPreference='Stop'
Set-StrictMode -Version 3.0
Set-Location -LiteralPath $PSScriptRoot
$cfg=Get-Content -LiteralPath 'R12O2C-validation.json' -Raw -Encoding UTF8 | ConvertFrom-Json -AsHashtable
if (!$cfg.offline -or $cfg.savefile -cne 'NRDragonR12H3.sl2' -or $cfg.hero -ne 11 -or $cfg.source -ne 5 -or
    $cfg.registration -cne '6898ae26-d6a1-44ce-a97a-e3d9a9470eb7' -or $cfg.framework -cne '1.0.2' -or
    $cfg.version -cne 'R12O2C' -or $cfg.profiles.Count -ne 24 -or $cfg.outfits.Count -ne 6) {throw 'Wrong profile'}
function Test-DragonKit {
    $files=$cfg.files
    foreach ($d in @('Runtime','Gallery')) {
        $dir=Get-Item -LiteralPath $d -Force
        if (!$dir.PSIsContainer -or $dir.LinkType -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) {throw 'Linked folder'}
        foreach ($item in Get-ChildItem -LiteralPath $d -Force -Recurse) {
            if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item.LinkType) {throw 'Linked file'}
            if (!$item.PSIsContainer -and !$files.Contains($item.FullName.Substring($PSScriptRoot.Length+1))) {throw "Unexpected file: $($item.Name)"}
        }
    }
    foreach($pair in $files.GetEnumerator()) {
        $f=Get-Item -LiteralPath $pair.Key -Force -ErrorAction Stop
        if ($f.PSIsContainer -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $f.LinkType -or
            (Get-FileHash -LiteralPath $pair.Key -Algorithm SHA256).Hash -ne $pair.Value) {
            throw "文件与 R12O2C 不符，请完整解压到新文件夹。 $($pair.Key)"
        }
    }
}
Test-DragonKit
$profileFile=@{Main='Dragon-R12O2C.me3';Debug='Dragon-R12O2C-Debug.me3';Wardrobe='Dragon-R12O2C.me3'}[$Variant]
if (!$cfg.files.Contains(('Runtime\'+$profileFile)) -or !$cfg.profiles.Contains($profileFile)) {throw 'Missing profile'}
if ($Check -and $Inspect) {throw '一次只能选择一种检查。'}
if ($Check) {Write-Host "R12O2C $Variant checks OK ($($cfg.files.Count) files, 24 loadouts). No game or save opened.";exit 0}
if ($Variant -eq 'Wardrobe' -and !$Inspect) {
    . "$PSScriptRoot/Wardrobe.ps1"
    $selection=Show-DragonCollection $cfg $PSScriptRoot
    if ($null -eq $selection) {Write-Host '已退出衣装选择。未启动游戏。';exit 0}
    if ($selection -isnot [string] -or !$cfg.profiles.Contains($selection) -or !$cfg.files.Contains(('Runtime\'+$selection))) {throw 'Unrecognized wardrobe choice'}
    $profileFile=$selection
    # Recheck on acceptance. A user can leave the fitting room open for a while.
    Test-DragonKit
}
$selected=$cfg.profiles[$profileFile]
if ($selected.grip -cne 'paired' -or $selected.mounts.motion -cne 'Grip/paired' -or $selected.mounts.numbers -cne 'Numbers' -or $selected.mounts.logic -cne ('Inputs/paired/'+$selected.mode.ToLowerInvariant())) {throw 'Unexpected profile'}
Write-Host '状态条数字为实时估算，其他角色也可见。'
if ($selected.story) {Write-Host '短篇已开启。沿圆桌从出击点走向遗物仪式，留意第二张椅子背后的提示。'}

Write-Host ("R12O2C   " + $profileFile)
# Shared session and mutex follow. The inspection branch is read-only.

. "$PSScriptRoot/Session.ps1"
foreach ($directory in @($env:APPDATA,$env:LOCALAPPDATA)) {
    if (!$directory -or ![IO.Path]::IsPathFullyQualified($directory)) {throw 'Missing AppData'}
}
$root=Join-Path $env:APPDATA 'Nightreign'
$mutex=[Threading.Mutex]::new($false,'Local\NRDragonR10B1_6898ae26')
$held=$false
try {
    try { $held=$mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $held=$true }
    if (!$held) { throw '上一个龙娘测试窗口仍在运行或登记退出结果。' }
    Invoke-DragonSession (Join-Path $PSScriptRoot 'Runtime') $root $env:LOCALAPPDATA $profileFile ([bool]$Inspect)
} finally {
    if ($held) {$mutex.ReleaseMutex()}
    $mutex.Dispose()
}