# R12O5 preflight. No game boot, no known-folder lookup, no state read, no file writes.
$ErrorActionPreference='Stop'
Set-StrictMode -Version 3.0
try {
    if ($args.Count) {throw '本工具不接收路径或档位参数。'}
    $pins=[ordered]@{
        'R12O2C-validation.json'='ca85b114ec2f173c2ae8bd19f3f8a30cd0dae484a75df664f1f60fafc486d3a6'
        'Guard.ps1'='c4b208e87a8e89c85569f8d4e1cbcc7d9d73443453cf520c989789058edbea1c'
        'Session.ps1'='18f41395de13765e385810cd9ce34faf789ec70c08da09d4c574bba12dd815df'
    }
    foreach ($pair in $pins.GetEnumerator()) {
        $item=Get-Item -LiteralPath (Join-Path $PSScriptRoot $pair.Key) -Force
        if ($item.LinkType -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
           (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash -ne $pair.Value) {throw "PIN 版本不匹配 $($pair.Key)"}
    }
    Write-Host '【1/4】核对当前目录的离线资源与启动文件'
    & "$PSScriptRoot/Guard.ps1" -Variant Main -Check
    if ($LASTEXITCODE -ne 0) {throw '离线资源未通过。'}
    $c=Get-Content -Raw -LiteralPath "$PSScriptRoot/R12O2C-validation.json" -Encoding UTF8 | ConvertFrom-Json -AsHashtable
    if ($c.hero -ne 11 -or $c.source -ne 5 -or $c.marker -ne 710000 -or $c.offline -ne $true -or $c.game -cne 'nightreign' -or $c.savefile -cne 'NRDragonR12H3.sl2') {throw '角色登记、离线状态或进度档不匹配。'}
    Write-Host '【2/4】检查第十一名角色的器皿分配与无赖器皿过滤'
    $cups=@('11=5') + @((@(5007)+@(20100..20109)) | ForEach-Object {"chalice $_=11"}) + @(19000,19001,19002,19010 | ForEach-Object {"hide $_=11"})
    $map=Get-Content -LiteralPath (Join-Path $PSScriptRoot ($c.package+'\hero_relics.txt')) -Encoding UTF8
    if (($map -join '|') -cne ($cups -join '|') -or $map.Count -ne 16) {throw '器皿分配异常。'}
    Write-Host '【3/4】交叉检查 6 套衣装、主版及诊断版的全部挂载组合'
    . "$PSScriptRoot/Session.ps1"
    $runtime=Join-Path $PSScriptRoot 'Runtime'
    $side=Join-Path $PSScriptRoot 'NRDragon-R12H3-relics.state'
    $seen=@{}
    $metrics=@()
    foreach ($pair in $c.profiles.GetEnumerator()) {
        $cfgName=$pair.Key
        $d=$pair.Value
        $readSuffix=if($d.story){'-story'}else{''}
        $slot=$d.outfit+'|'+$d.mode+'|'+$d.story
        if($seen.Contains($slot) -or $d.mode -cnotin 'Main','Debug' -or $d.story -isnot [bool] -or $d.outfit -cnotin $c.outfits.id -or $d.grip -cne 'paired'){throw "组合重复或未知 $slot"}
        $seen[$slot]=$true
        $lobby='Reading/'+$(if($d.mode -ceq 'Main'){'H3'}else{''})+$(if($d.story){'Story'}else{'Normal'})
        $paths=@('NightreignCharacterMod/characters/Dragon',('Looks/paired/'+$d.outfit+$readSuffix),$lobby,'Grip/paired',('Inputs/paired/'+$d.mode.ToLowerInvariant()),'Numbers')
        if (($paths -join '|') -cne ($d.mounts.Values -join '|')) {throw "资源挂载不匹配 $cfgName"}
        $lines=Get-Content -LiteralPath (Join-Path $runtime $cfgName) -Encoding UTF8
        $found=@($lines | ForEach-Object {if ($_ -cmatch '^path = "([^"]+)"$') {$Matches[1]}})
        if (($found -join '|') -cne (($paths+@('NightreignCharacterMod/natives/hero_select.dll')) -join '|') -or
           'start_online = false' -cnotin $lines -or 'savefile = "NRDragonR12H3.sl2"' -cnotin $lines) {throw "离线配置异常 $cfgName"}
        # Build arguments in memory. Never call Start-DragonEngine or Invoke-DragonSession.
        $info=New-DragonProcessInfo $runtime $cfgName $side
        $want=@('launch','-g','nightreign','-p',(Join-Path $runtime $cfgName),'--online=false','--savefile','NRDragonR12H3.sl2')
        if (($info.ArgumentList -join '|') -cne ($want -join '|') -or $info.Environment['NR_HERO_RELICS_STATE'] -cne $side -or $info.UseShellExecute) {throw "本地进度参数不匹配 $cfgName"}
        foreach ($key in @('ME3_SAVEFILE','ME3_START_ONLINE','ME3_PROFILE')) {if ($info.Environment.ContainsKey($key)) {throw "存在外部覆盖 $key"}}
        $mountBytes=0L
        $used=@{}
        foreach ($path in $paths) {
            $root=Join-Path $runtime $path
            $entries=@(Get-ChildItem -LiteralPath $root -Recurse -File -Force)
            if (!$entries.Count) {throw "空资源目录 $path"}
            foreach ($asset in $entries) {
                $key=$asset.FullName.Substring($root.Length+1)
                if ($used.Contains($key)) {throw "同名资源冲突 $key"}
                $used[$key]=$true
                $mountBytes+=$asset.Length
            }
        }
        $metrics+=$mountBytes
    }
    if ($seen.Count -ne 24) {throw '配置不完整。'}
    Write-Host '【4/4】核对离线启动参数与器皿记录指向，统计单套挂载文件'
    $span=$metrics|Measure-Object -Minimum -Maximum
    Write-Host ('每套挂载文件 {0:N1} 至 {1:N1} MiB。此值只反映磁盘文件大小。' -f ($span.Minimum/1MB),($span.Maximum/1MB))
    Write-Host 'R12O5 PASS  ·  已验证 24 套配置，无同名资源冲突。本检查没有读取存档或启动游戏。' -ForegroundColor Green
    Write-Host '首次实测请打开同目录的「兼容性联测.html」。实际换人、重启和战绩归属以游戏为准。'
    exit 0
} catch {
    Write-Host ("检查中止  "+$_.Exception.Message) -ForegroundColor Red
    Write-Host '保留原有进度和器皿文件，先把完整测试包解压到另一个空目录。'
    exit 1
}
