# PowerShell 7. Only R12O2C's own local receipt and first private vessel selection are written here.
# The game creates its own new, isolated save on first use. Old saves are never inputs to the launcher.
function Get-DragonKey([string]$Value) {
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($Value)))
}
function Assert-DragonEntry($Entry,[bool]$Directory) {
    if ($Entry.PSIsContainer -ne $Directory -or ($Entry.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $Entry.LinkType) {
        throw '遇到链接或异常路径，已停止。'
    }
}
function Get-DragonRegular([string]$File) {
    # Enumerating the parent also detects an orphaned link.
    $v = @(Get-ChildItem -LiteralPath ([IO.Path]::GetDirectoryName($File)) -Force -Filter ([IO.Path]::GetFileName($File)) -ErrorAction Stop |
        Where-Object { $_.Name -eq [IO.Path]::GetFileName($File) })
    if ($v.Count -eq 0) {return $null}
    if ($v.Count -ne 1) {throw '目录中有多份同名文件。'}
    Assert-DragonEntry $v[0] $false
    return $v[0]
}
function Get-DragonSide([string]$File,[bool]$Private) {
    $v=Get-DragonRegular $File
    if (!$v) {return 'none'}
    if ($v.Length -gt 1048576) {throw '框架状态文件大小异常。'}
    if ($Private) {
        $s=[Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($v.FullName))
        if ($s -cnotmatch '\A11=(5007|2010[0-9]),([0-9]{1,3})(\r?\n)?\z' -or [int]$Matches[2] -gt 255) {
            throw '龙娘专属器皿配置异常。请使用框架生成的原始记录，本次不会覆盖。'
        }
    }
    return (Get-FileHash -LiteralPath $v.FullName -Algorithm SHA256 -ErrorAction Stop).Hash
}
function Get-DragonSession([string]$Root,[string]$Side) {
    Assert-DragonEntry (Get-Item -LiteralPath $Root -Force -ErrorAction Stop) $true
    Assert-DragonEntry (Get-Item -LiteralPath ([IO.Path]::GetDirectoryName($Side)) -Force -ErrorAction Stop) $true
    $accounts = @(Get-ChildItem -LiteralPath $Root -Directory -Force -ErrorAction Stop |
        Where-Object { $_.Name -match '^[0-9]+$' })
    if ($accounts.Count -ne 1) {throw '找不到唯一的测试账号目录，未启动。'}
    Assert-DragonEntry $accounts[0] $true
    $file = Join-Path $accounts[0].FullName 'NRDragonR12H3.sl2'
    $token = Get-DragonKey ($file.ToUpperInvariant()+'|'+$Side.ToUpperInvariant())
    $marks = @()
    [long]$length=0
    foreach ($path in @($file,"$file.bak")) {
        $v=Get-DragonRegular $path
        if (!$v) {$marks += 'none';continue}
        if ($v.Length -le 0) {throw '测试档或备份为空，保留现场。'}
        if ($path -eq $file) {$length=$v.Length}
        elseif ($length -eq 0 -or $length -ne $v.Length) {throw '只找到备份或备份长度异常，保留现场。'}
        $marks += "$($v.Length)/$($v.CreationTimeUtc.Ticks)/$($v.LastWriteTimeUtc.Ticks)"
    }
    $own=Get-DragonSide $Side $true
    $shared=Get-DragonSide (Join-Path $Root 'hero_relics.state') $false
    $session = Get-DragonKey "$token|$($marks -join '|')|$own"
    return [ordered]@{account=$token; snapshot=$session; shared=$shared; own=$own; bytes=$length}
}
function Confirm-DragonSession($Current,[string]$Owner) {
    $v=Get-DragonRegular $Owner
    if (!$v) {
        if ($Current.bytes -ne 0 -or $Current.own -ne 'none') {throw '发现未经登记的 R12O2C 测试进度或器皿记录，保留文件并停止。'}
        return 'first'
    }
    if ($v.Length -gt 65536) {throw '本地登记大小异常。'}
    $known = Get-Content -LiteralPath $Owner -Encoding UTF8 -Raw | ConvertFrom-Json -AsHashtable
    foreach ($field in @('schema','account','snapshot','save','own','shared','phase','bytes')) {
        if ($known -isnot [Collections.IDictionary] -or !$known.Contains($field)) {throw '本地记录结构不符，保留现有文件。'}
    }
    foreach ($stringField in @('schema','account','snapshot','save','own','shared','phase')) {
        if ($known[$stringField] -isnot [string]) {throw '本地记录格式不符，保留现有文件。'}
    }
    if ($known.schema -cne 'Dragon-R12H3.1' -or $known.account -ne $Current.account -or
        $known.save -cne 'NRDragonR12H3.sl2' -or $known.snapshot -notmatch '^[A-F0-9]{64}$' -or
        $known.own -notmatch '^(none|[A-F0-9]{64})$' -or $known.shared -notmatch '^(none|[A-F0-9]{64})$' -or
        ($known.bytes -isnot [long] -and $known.bytes -isnot [int]) -or $known.bytes -lt 0) {
        throw '本地记录与该测试档不符，未切换账号或进度。'
    }
    if ($known.phase -ceq 'complete' -and $Current.own -ne 'none' -and $known.snapshot -eq $Current.snapshot -and
        $known.bytes -eq $Current.bytes -and $known.own -eq $Current.own) {
        if ($Current.bytes -eq 0) {return 'ready'}
        return 'resume'
    }
    if ($known.phase -ceq 'pending') {
        if ($Current.shared -ne $known.shared) {throw '上次退出登记中断且共享器皿配置发生变化。暂停启动，以免误用旧档配置。'}
        if ($Current.own -eq 'none' -and ($known.own -ne 'none' -or $Current.bytes -ne 0)) {throw '专属器皿记录缺失。'}
        if ($known.bytes -eq 0 -or ($known.bytes -eq $Current.bytes -and $Current.own -ne 'none')) {return 'interrupted'}
    }
    throw '两次运行之间 R12O2C 测试档、备份或私有配置发生变化，已保留文件。'
}
function Write-DragonLocal([string]$File,[string]$Text,[bool]$Replace) {
    $bytes=[Text.Encoding]::UTF8.GetBytes($Text)
    $tmp = "$File.$([Guid]::NewGuid().ToString('N')).tmp"
    $s=[IO.File]::Open($tmp,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
    try {$s.Write($bytes,0,$bytes.Length);$s.Flush($true)} finally {$s.Dispose()}
    if ($Replace) {
        Assert-DragonEntry (Get-Item -LiteralPath $File -Force -ErrorAction Stop) $false
        [IO.File]::Move($tmp,$File,$true)
    } else {[IO.File]::Move($tmp,$File)}
}
function Write-DragonReceipt($Current,[string]$Owner,[string]$Phase,[bool]$Replace) {
    if ($Phase -notin 'pending','complete') {throw '登记阶段无效。'}
    $note=[ordered]@{schema='Dragon-R12H3.1';save='NRDragonR12H3.sl2';phase=$Phase;
        account=$Current.account;shared=$Current.shared;own=$Current.own;bytes=$Current.bytes;snapshot=$Current.snapshot}
    Write-DragonLocal $Owner ($note|ConvertTo-Json -Compress) $Replace
}
function Test-DragonRunning {
    return [bool](Get-Process -Name nightreign -ErrorAction SilentlyContinue)
}
function Wait-DragonClosed {
    if (Test-DragonRunning) {
        Write-Host '等待上一次游戏进程退出，最多 15 秒。'
        for ($i=0; $i -lt 30; $i++) {
            Start-Sleep -Milliseconds 500
            if (!(Test-DragonRunning)) {return}
        }
        throw '游戏仍在运行，请完全退出游戏后再试。'
    }
}
function New-DragonProcessInfo([string]$Directory,[string]$Profile,[string]$Side) {
    if ($Profile -cnotin 'Dragon-R12O2C.me3','Dragon-R12O2C-Story.me3','Dragon-R12O2C-Debug.me3','Dragon-R12O2C-Story-Debug.me3','Dragon-R12O2C-eclipse.me3','Dragon-R12O2C-eclipse-Story.me3','Dragon-R12O2C-eclipse-Debug.me3','Dragon-R12O2C-eclipse-Story-Debug.me3','Dragon-R12O2C-dawn.me3','Dragon-R12O2C-dawn-Story.me3','Dragon-R12O2C-dawn-Debug.me3','Dragon-R12O2C-dawn-Story-Debug.me3','Dragon-R12O2C-frost.me3','Dragon-R12O2C-frost-Story.me3','Dragon-R12O2C-frost-Debug.me3','Dragon-R12O2C-frost-Story-Debug.me3','Dragon-R12O2C-ash.me3','Dragon-R12O2C-ash-Story.me3','Dragon-R12O2C-ash-Debug.me3','Dragon-R12O2C-ash-Story-Debug.me3','Dragon-R12O2C-abyss.me3','Dragon-R12O2C-abyss-Story.me3','Dragon-R12O2C-abyss-Debug.me3','Dragon-R12O2C-abyss-Story-Debug.me3') {throw '未知配置。'}
    if (![IO.Path]::IsPathFullyQualified($Side) -or [IO.Path]::GetFileName($Side) -cne 'NRDragon-R12H3-relics.state') {throw '需要独立器皿位置。'}
    $info=[Diagnostics.ProcessStartInfo]::new()
    $info.FileName=Join-Path $Directory 'bin/me3.exe'
    $info.WorkingDirectory=$Directory
    $info.UseShellExecute=$false
    foreach ($disallowed in @('ME3_PROFILE','ME3_SAVEFILE','ME3_START_ONLINE')) {
        [void]$info.Environment.Remove($disallowed)
    }
    $info.Environment['NR_HERO_RELICS_STATE']=$Side
    foreach ($argument in @('launch','-g','nightreign','-p',(Join-Path $Directory $Profile),'--online=false','--savefile','NRDragonR12H3.sl2')) {
        $info.ArgumentList.Add($argument)
    }
    return $info
}
function Start-DragonEngine($Info) {
    return [Diagnostics.Process]::Start($Info)
}
function Wait-DragonGame($Launcher) {
    $clock=[Diagnostics.Stopwatch]::StartNew()
    while (!(Test-DragonRunning)) {
        if ($Launcher.HasExited -and $Launcher.ExitCode -ne 0) {throw "ME3 未完成启动，返回值 $($Launcher.ExitCode)。登记已保留。"}
        if ($clock.Elapsed.TotalSeconds -gt 100) {throw '未观察到游戏启动。已保留本次登记，未操作游戏进程。'}
        Start-Sleep -Milliseconds 300
    }
    Write-Host '已检测到游戏。退出时请保留此窗口数秒。'
    $quiet=0
    while ($quiet -lt 6) {
        Start-Sleep -Milliseconds 400
        if (Test-DragonRunning) {$quiet=0} else {$quiet++}
    }
}

# Only probe the already verified private selection. Opening for write without
# Create or Truncate does not change the selection. Release before the engine.
function Confirm-DragonWritableSelection([string]$Path,[string]$Expected) {
    $item=Get-DragonRegular $Path
    if(!$item){throw '未找到专属器皿记录，已停止。'}
    $probe=$null
    try {
        if ($item.Attributes -band [IO.FileAttributes]::ReadOnly) {throw 'Read-only'}
        $probe=[IO.File]::Open($Path,[IO.FileMode]::Open,[IO.FileAccess]::ReadWrite,[IO.FileShare]::Read)
        $actual=(Get-FileHash -InputStream $probe -Algorithm SHA256 -ErrorAction Stop).Hash
    }catch{
        throw '无法写入啥子龙的专属器皿记录。请检查文件是否只读，或关闭占用该文件的程序后再启动。不会覆盖已有配装。'
    }finally{if($null -ne $probe){$probe.Dispose()}}
    if($actual -cne $Expected){throw '专属器皿记录在检查期间发生了变化。已保留原文件，未启动。'}
}

function Invoke-DragonSession([string]$Directory,[string]$Root,[string]$Local,[string]$Profile,[bool]$Inspect) {
    if (!$Inspect) {Wait-DragonClosed}
    $owner=Join-Path $Local 'NRDragon-R12H3-local.json'
    $side=Join-Path $Local 'NRDragon-R12H3-relics.state'
    $current=Get-DragonSession $Root $side
    $mode=Confirm-DragonSession $current $owner
    $info=New-DragonProcessInfo $Directory $Profile $side
    if ($Inspect) {Write-Host "R12O2C read-only inspection OK ($mode). No launch, no writes.";return}
    if (Test-DragonRunning) {throw '检测到其他游戏进程，取消此次启动。'}
    $lock=$null
    try {
        if ($current.shared -ne 'none') {
            # Prevent an accidental fallback write to the previous version's settings.
            $lock=[IO.File]::Open((Join-Path $Root 'hero_relics.state'),[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        }
        if ($current.own -ne 'none') {Confirm-DragonWritableSelection $side $current.own}
        Write-DragonReceipt $current $owner 'pending' ($mode -ne 'first')
        if ($current.own -eq 'none') {
            Write-DragonLocal $side ("11=5007,255"+[char]10) $false
        }
        $pre=Get-DragonSession $Root $side
        if (($pre.shared -ne $current.shared) -or ($pre.bytes -ne $current.bytes) -or
            ($current.own -ne 'none' -and $current.snapshot -ne $pre.snapshot) -or
            ($current.own -eq 'none' -and $pre.own -ne (Get-DragonKey ("11=5007,255"+[char]10))) -or
            (Confirm-DragonSession $pre $owner) -ne 'interrupted') {throw '启动前登记失败或进度发生变化。'}
        if (Test-DragonRunning) {throw '检测到其他游戏进程，本次没有启动。'}
        Write-Host "R12O2C 仅离线运行。独立测试档 NRDragonR12H3.sl2。请保留本窗口。"
        if (!$pre.bytes) {Write-Host '新测试档首次进入，请按游戏提示建立进度。无需复制任何存档。'}
        if ($mode -eq 'interrupted') {Write-Host '上次运行没有完整登记。已复查独立进度，请等游戏和启动窗口正常关闭。'}
        Confirm-DragonWritableSelection $side $pre.own
        $process=Start-DragonEngine $info
        try { Wait-DragonGame $process } finally { $process.Dispose() }
        $last=''
        for ($i=0;$i -lt 12;$i++) {
            if (Test-DragonRunning) {throw '游戏再次运行中，保留未完成登记。'}
            $post=Get-DragonSession $Root $side
            if ($post.account -ne $pre.account -or ($pre.bytes -gt 0 -and $post.bytes -ne $pre.bytes) -or
                $post.shared -ne $pre.shared -or $post.own -eq 'none') {throw '测试档或框架状态异常，保留文件和启动前登记。'}
            if ($last -eq $post.snapshot) {
                Write-DragonReceipt $post $owner 'complete' $true
                if ((Confirm-DragonSession $post $owner) -notin 'resume','ready') {throw '退出后登记校验失败。'}
                Write-Host '本次退出已登记。'
                return
            }
            $last=$post.snapshot
            Start-Sleep -Milliseconds 500
        }
        throw '等待文件稳定超时，保留启动前登记。'
    } finally {
        if ($null -ne $lock) {$lock.Dispose()}
    }
}