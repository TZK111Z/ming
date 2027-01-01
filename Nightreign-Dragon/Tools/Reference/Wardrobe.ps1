# The fitting room has no file-write or game launch operation. It can return only a sealed profile name.
function Get-DragonImage($Room,[string]$Name,[int]$Width) {
    if ($Name -cnotmatch '^(?:[a-z]+-(?:front|back|detail|tail)|(?:item|selection)-[0-9]{5})\.png$') { throw 'Unknown preview' }
    $file=Join-Path $Room.Dir ('Gallery\'+$Name)
    $bytes=[IO.File]::ReadAllBytes($file)
    $ms=[IO.MemoryStream]::new($bytes,$false)
    try {
        $bmp=[Windows.Media.Imaging.BitmapImage]::new()
        $bmp.BeginInit()
        $bmp.CacheOption='OnLoad'
        $bmp.DecodePixelWidth=$Width
        $bmp.StreamSource=$ms
        $bmp.EndInit()
        $bmp.Freeze()
        return $bmp
    } finally { $ms.Dispose() }
}
function Get-DragonChoice($Room) {
    $code=$Room.Data.outfits[$Room.Outfit].id
    $mode=$Room.Modes[$Room.Mode]
    $want=[bool]$Room.UI.Reading.IsChecked
    $grip=if ($Room.UI.Compare.IsChecked) {'signature'} else {'paired'}
    $found=@(foreach($pair in $Room.Data.profiles.GetEnumerator()){
        $entry=$pair.Value
        if ($entry.outfit -ceq $code -and $entry.mode -ceq $mode -and $entry.story -eq $want -and $entry.grip -ceq $grip) {$pair.Key}
    })
    if ($found.Count -ne 1) {throw '衣装配置不完整，已停止。'}
    return $found[0]
}
function Set-DragonChoice($Room) {
    $look=$Room.Data.outfits[$Room.Outfit]
    $Room.UI.NameCN.Text=$look.cn
    $Room.UI.NameEN.Text=$look.en
    $Room.UI.NameEN.Foreground=$look.color
    $Room.UI.Index.Text=('{0:00}    /    06' -f ($Room.Outfit+1))
    $Room.UI.Motif.Text=$look.motif
    $Room.UI.Line.Text=$look.line
    $Room.UI.Tint.Color=$look.shade
    $key=if ($Room.Kind -eq 4) {$look.selection} else {$look.id+'-'+$Room.Poses[$Room.Kind]+'.png'}
    if ($Room.Last -cne $key) {
        $Room.UI.Preview.Source=& $Room.LoadCard $Room $key 990
        $Room.Last=$key
    }
    $Room.UI.Tagline.Text=if ($Room.Kind -eq 4) {'选角立绘'} else {'离线试衣'}
    $Room.UI.Hint.Text=$Room.Hints[$Room.Mode]
    foreach($p in @('Looks','Modes','Pictures')) {
        $isTab=$p -eq 'Pictures'
        $index=if($p -eq 'Looks'){$Room.Outfit} elseif($isTab){$Room.Kind} else {$Room.Mode}
        $n=0
        foreach($b in $Room.UI[$p].Children){
            if ($index -eq $n) {
                $b.BorderBrush=$look.color
                $b.Foreground='#FFFFFF'
                $b.Background=$look.shade
            } else {
                $b.BorderBrush=if ($isTab){'Transparent'}else{'#343849'}
                $b.Foreground='#C4CADA'
                $b.Background=if ($isTab){'Transparent'}else{'#181D2B'}
            }
            $n++
        }
    }
    $Room.Chosen=& $Room.Pick $Room
    $Room.UI.Final.Text=$look.cn+'   /   '+$Room.ModeNames[$Room.Mode]+$(if ($Room.UI.Reading.IsChecked) {'   /   厅堂短篇'} else {''})+$(if ($Room.UI.Compare.IsChecked){'   /   混持实验'}else{''})
}
function New-DragonFitting($Data,[string]$Directory) {
    if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne [Threading.ApartmentState]::STA) {throw '衣装选择需要 STA 模式。请使用 Start-R12O2C-Wardrobe.cmd。'}
    Add-Type -AssemblyName PresentationFramework
    $markup=[IO.File]::ReadAllText((Join-Path $Directory 'room12.xaml'),[Text.Encoding]::UTF8)
    $win=[Windows.Markup.XamlReader]::Parse($markup)
    $work=[Windows.SystemParameters]::WorkArea
    $scale=[Math]::Min(1,[Math]::Min(($work.Width-24)/1064,($work.Height-24)/700))
    if ($scale -gt 0 -and $scale -lt 1) { $win.Width=[math]::Floor(1064*$scale); $win.Height=[math]::Floor(700*$scale) }
    $q=@{
        Refresh=(Get-Command Set-DragonChoice -CommandType Function).ScriptBlock
        Pick=(Get-Command Get-DragonChoice -CommandType Function).ScriptBlock
        LoadCard=(Get-Command Get-DragonImage -CommandType Function).ScriptBlock
        Dir=$Directory;Win=$win;UI=@{};Data=$Data;Chosen='';Result=$null
        Last='';Outfit=0;Mode=0;Kind=0;Modes=@('Main','Debug');ModeNames=@('主版','诊断版')
        Poses=@('front','back','detail','tail','selection');Labels=@('正面','背面','袖口','后裙','立绘')
        Hints=@('在生命、专注和精力条上叠加读数，所有角色可见。','显示条上数字与啥子龙诊断符号，用于检查技能触发。')
    }
    foreach ($name in @('Handle','Index','Minimize','Close','Tint','Preview','Tagline','Earlier','Later','Pictures','NameCN','NameEN','Motif','Line','Looks','Modes','Hint','Reading','Compare','Final','Go')) {
        $q.UI[$name]=$win.FindName($name)
        if (!$q.UI[$name]) {throw "找不到组件 $name"}
    }
    foreach($look in $Data.outfits) {
        $b=[Windows.Controls.Button]::new()
        $b.Tag=[int]$look.number
        $b.Style=$win.FindResource('Choice')
        $b.Margin='4,4,4,4';$b.Padding='1,1,1,1'
        $b.ToolTip=($look.cn+'   ·   '+$look.motif)
        [Windows.Automation.AutomationProperties]::SetName($b,$look.cn)
        $panel=[Windows.Controls.StackPanel]::new()
        $panel.Orientation='Horizontal'
        $image=[Windows.Controls.Image]::new()
        $image.Width=61;$image.Height=61;$image.Margin='-6,0,2,0'
        $image.Source=Get-DragonImage $q $look.icon 154
        [Windows.Media.RenderOptions]::SetBitmapScalingMode($image,'HighQuality')
        $text=[Windows.Controls.TextBlock]::new()
        $text.Text=$look.cn;$text.FontSize=16;$text.VerticalAlignment='Center'
        [void]$panel.Children.Add($image)
        [void]$panel.Children.Add($text)
        $b.Content=$panel
        $b.Add_Click({param($src,$evt) $q.Outfit=$src.Tag;& $q.Refresh $q}.GetNewClosure())
        [void]$q.UI.Looks.Children.Add($b)
    }
    for ($i=0; $i -lt 5;$i++) {
        $b=[Windows.Controls.Button]::new()
        $b.Tag=$i;$b.Style=$win.FindResource('Minor')
        $b.Content=$q.Labels[$i];$b.Margin='3,0,3,0'
        $b.Add_Click({param($src,$evt) $q.Kind=$src.Tag;& $q.Refresh $q}.GetNewClosure())
        [void]$q.UI.Pictures.Children.Add($b)
    }
    for ($i=0; $i -lt 2;$i++) {
        $b=[Windows.Controls.Button]::new()
        $b.Tag=$i;$b.Style=$win.FindResource('Choice')
        $b.Content=$q.ModeNames[$i];$b.Margin='4,0,4,0'
        $b.Add_Click({param($src,$evt) $q.Mode=$src.Tag;& $q.Refresh $q}.GetNewClosure())
        [void]$q.UI.Modes.Children.Add($b)
    }
    $q.UI.Earlier.Add_Click({$q.Outfit=($q.Outfit+5)%6;& $q.Refresh $q}.GetNewClosure())
    $q.UI.Later.Add_Click({$q.Outfit=($q.Outfit+1)%6;& $q.Refresh $q}.GetNewClosure())
    $q.UI.Compare.Add_Checked({& $q.Refresh $q}.GetNewClosure())
    $q.UI.Compare.Add_Unchecked({& $q.Refresh $q}.GetNewClosure())
    $q.UI.Reading.Add_Checked({& $q.Refresh $q}.GetNewClosure())
    $q.UI.Reading.Add_Unchecked({& $q.Refresh $q}.GetNewClosure())
    $q.UI.Minimize.Add_Click({$q.Win.WindowState='Minimized'}.GetNewClosure())
    $q.UI.Close.Add_Click({$q.Win.Close()}.GetNewClosure())
    $q.UI.Handle.Add_MouseLeftButtonDown({if ([Windows.Input.Mouse]::LeftButton -eq 'Pressed') {$q.Win.DragMove()}}.GetNewClosure())
    $q.UI.Go.Add_Click({$q.Result=& $q.Pick $q;$q.Win.Close()}.GetNewClosure())
    $win.Add_PreviewKeyDown({
        param($src,$e)
        switch ($e.Key.ToString()) {
            'Left' {$q.Outfit=($q.Outfit+5)%6}
            'Right' {$q.Outfit=($q.Outfit+1)%6}
            'PageUp' {$q.Kind=($q.Kind+4)%5}
            'PageDown' {$q.Kind=($q.Kind+1)%5}
            'Escape' {$e.Handled=$true;$q.Win.Close();return}
            default {return}
        }
        $e.Handled=$true
        & $q.Refresh $q
    }.GetNewClosure())
    & $q.Refresh $q
    return $q
}
function Show-DragonCollection($Data,[string]$Directory) {
    $room=New-DragonFitting $Data $Directory
    [void]$room.Win.ShowDialog()
    return $room.Result
}
