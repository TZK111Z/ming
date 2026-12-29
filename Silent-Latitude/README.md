# 沉默纬线 · Silent Latitude

**第一人称救援冒险**　·　单人离线　·　Windows x64　·　Godot 4.8

![抵达长明站南栈桥，第一项任务是给 07 号门接通岸电](Screenshots/jetty.jpg)

长明海洋工程站已经断电，撤离名单上却有一处对不上。你带着救援工具登上南栈桥，站内的自动机械仍在执行最后一批工单。开启声呐能帮你辨认周围的设备，也会引来附近的机械。

六章、31 个区域。步行穿过机房和住舱，驾驶 K-26 履带车越过冰原，操纵 H-42 潜器下潜，最后驾驶红隼号穿过浮冰。四次选择会改变沿途的回应与任务进程，故事有两个结局。

## 第一次玩

从 [Releases](https://github.com/TZK111Z/ming/releases) 选择对应版本。**只玩主线，下载第一项即可。** 两个压缩包都能独立运行。请将 ZIP 完整解压到可写目录，保留同名的 `.exe` 和 `.pck`，无需另装 Godot。

| v1.0.0 下载文件 | 解压后打开 | 内容 |
| --- | --- | --- |
| `Silent-Latitude-v1.0.0-Windows-x64.zip` | `沉默纬线/沉默纬线.exe` | 主游戏、操作速查、离线手册、领航图册和航迹簿 |
| `Silent-Latitude-v1.0.0-Extras-Windows-x64.zip` | `典藏/长明站展厅.exe` | 独立展厅、海报、预告片和双语通讯台本 |

初次游玩推荐「救援」难度。沿甲板轨道找到 07 号门，走近门左侧的橙色接口按 **E**。进门后，转动右手边压力表下的红色阀轮。

| 想做什么 | 默认操作 |
| --- | --- |
| 移动、冲刺、蹲伏、跳跃 | WASD、Shift、Ctrl、空格 |
| 拾取或操作设备、打开头灯 | E、F |
| 静默定位、声呐扫描 | 鼠标中键、Q |
| 查看终端、重听通讯 | Tab、T |
| 查看维护屏提示、提交解法 | H、Enter |
| 快速保存、读取、拍照 | F5、F9、F6 |

存档和照片分别保存在主程序旁的 `Save/` 和 `Photos/`。更新前请退出游戏并备份这两个目录。查看航程统计时，在浏览器打开 `航迹簿.html`，选择存档目录里的两份 `journal_*.sav` 记录即可。

## 沿途

| 冰脊上的中继塔 | 潜器在海床追踪锚链 |
| :---: | :---: |
| ![冰脊与中继塔](Screenshots/ridge.jpg) | ![潜器机械臂和锚链](Screenshots/below.jpg) |

![从红隼号驾驶舱望向冰海](Screenshots/skiff.jpg)

## 通关之后

典藏包里有一座可独立进入的长明站展厅。按 **Q / E** 轮换 24 件展品，按 **B** 进入试听室，按 **N** 打开音频解谜短篇《第七把椅子》，按 **T** 挑战底片室里的复拍任务。展厅使用自己的进度记录。部分录音和双语台本含主线剧透。

## 看代码

主游戏和展厅是两个独立的 Godot 工程。[构建指南](BUILD.md) 说明了首次导入、运行、Windows 导出和存档位置。

| 模块 | 阅读入口 |
| --- | --- |
| 游戏启动、场景切换与存档 | [main.gd](Source/main.gd) · [profile.gd](Source/app/profile.gd) |
| 关卡、敌人与维护屏 | [expedition.gd](Source/core/expedition.gd) · [automaton.gd](Source/core/automaton.gd) · [puzzle.gd](Source/core/puzzle.gd) |
| 履带车、潜器和救援船 | [冰原](Source/travel/iceway/main.gd) · [潜航](Source/travel/trench/main.gd) · [海面](Source/travel/sea/main.gd) |
| 章节与演出（含剧透） | [journey.gd](Source/story/journey.gd) · [repertory.gd](Source/story/repertory.gd) |
| 展厅、收报台与底片室 | [gallery.gd](Gallery/gallery.gd) · [night.gd](Gallery/seventh/night.gd) · [station.gd](Gallery/proof/station.gd) |

## 许可与署名

Copyright © 2026 TZK111Z。项目采用 [MIT + No Capture License 1.1](../LICENSE)，属于源码可用许可。复制和再分发请保留完整许可与相关声明。Godot 及其第三方组件分别见 [Godot 许可](Notices/Godot-LICENSE.txt) 和 [第三方声明](Notices/Godot-NOTICES.txt)。
