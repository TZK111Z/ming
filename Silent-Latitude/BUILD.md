# 从源码运行《沉默纬线》

[返回项目首页](README.md) · [主游戏](Source/project.godot) · [长明站展厅](Gallery/project.godot)

两个工程使用 **Godot 4.8 stable 标准版**，采用 Forward+ 渲染。制作时导出的 GLB 模型、纹理、音频和 Godot 资源都在各自的工程目录中。运行项目无需安装 Blender、单独下载素材或打开另一个工程。

## 在编辑器中运行

1. 将仓库解压或克隆到有写入权限的位置，保留目录结构。
2. 打开 Godot 的项目管理器，选择「导入」。主游戏选择 `Source/project.godot`，展厅选择 `Gallery/project.godot`。
3. 首次打开时等资源导入完成。主游戏包含 469 个 GLB 文件，首次导入需要一些时间。请保留素材旁边的 `.import` 和脚本旁边的 `.uid`。
4. 按 **F5** 运行。主游戏从标题画面开始，展厅从第一件展品开始。

若要从头导入，请先关闭编辑器，只清理对应工程下自动生成的 `.godot/` 缓存。不要删除 `project.godot`。

## 导出 Windows x64 程序

通过编辑器的「管理导出模板」安装与编辑器版本匹配的官方模板。两个工程都带有名为 `Windows Desktop` 的导出预设，使用标准 Windows x86_64 发布模板。先在本目录下建好 `build/game/` 和 `build/gallery/`，再选择「项目 → 导出」，选择对应预设，关闭调试导出并导出项目。

| 工程 | 主场景 | 输出文件（相对于本目录） |
| --- | --- | --- |
| [主游戏](Source/) | [main.tscn](Source/main.tscn) | `build/game/沉默纬线.exe` 和 `沉默纬线.pck` |
| [展厅](Gallery/) | [gallery.tscn](Gallery/gallery.tscn) | `build/gallery/长明站展厅.exe` 和 `长明站展厅.pck` |

### 命令行导出

也可以在本目录打开 PowerShell。以下示例假定 `godot` 可从命令行运行。若没有加入 PATH，请把第一行改为指向本机 Godot 控制台版可执行文件的完整路径。

```powershell
$Godot = 'godot'
New-Item -ItemType Directory -Force -Path 'build/game', 'build/gallery' | Out-Null
foreach ($Project in 'Source', 'Gallery') {
    & $Godot --headless --path $Project --import
    if ($LASTEXITCODE -ne 0) { throw "Import failed in $Project" }
    & $Godot --headless --path $Project --export-release 'Windows Desktop'
    if ($LASTEXITCODE -ne 0) { throw "Export failed in $Project" }
}
foreach ($Target in 'build/game', 'build/gallery') {
    Copy-Item -LiteralPath '../LICENSE', 'Notices/Godot-LICENSE.txt', 'Notices/Godot-NOTICES.txt' -Destination $Target
}
```

导出会生成游戏程序和资源包。发行版中的离线手册、海报、预告片和双语台本单独随 ZIP 提供。通过编辑器手动导出后，如需分发，也请附上仓库根目录的 [LICENSE](../LICENSE) 和 [Notices](Notices/) 里的两份声明。

## 本地数据

| 启动方式 | 保存位置 |
| --- | --- |
| 编辑器运行主游戏 | `Studio/Dev/Save/`、`Studio/Dev/Photos/` |
| 编辑器运行展厅 | `Shots/local/` 下的展厅记录与照片 |
| 独立 Windows 程序 | 各自程序旁的存档和照片目录 |

编辑器会在需要时创建数据目录。项目的 [.gitignore](.gitignore) 排除了这些目录、构建产物、导出凭据和本机缓存。重新构建或清理 `build/` 前，先备份在那里游玩产生的存档。
