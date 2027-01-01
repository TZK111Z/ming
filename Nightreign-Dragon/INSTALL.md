# 啥子龙 V1.0 · 安装与使用

**想进游戏玩，下载玩家版就够了。** 想看衣装、读故事或学建模，选分享版。两个包可以单独使用。

| 下载 | 解压后从哪里开始 |
| --- | --- |
| [玩家离线安装版（765 MiB）](https://github.com/TZK111Z/ming/releases/download/nightreign-dragon-v1.0.0/Nightreign-Dragon-Player-v1.0-Windows-Offline.zip) | 打开 `Dragon-V1.0` 文件夹，按下面的步骤操作 |
| [原创内容与技术分享版（115 MiB）](https://github.com/TZK111Z/ming/releases/download/nightreign-dragon-v1.0.0/Nightreign-Dragon-Share-v1.0.zip) | 打开 `Nightreign-Dragon` 文件夹，双击 `index.html`。浏览图鉴无需安装游戏 |

## 第一次玩

1. **准备环境。** 需要 Windows、兼容的 Steam 版《艾尔登法环 黑夜君临》和 [PowerShell 7（微软安装指南）](https://learn.microsoft.com/zh-cn/powershell/scripting/install/installing-powershell-on-windows)。先从 Steam 运行一次原版，确认能进入游戏后完全退出。
2. **解压并备份。** 将玩家版完整解压到新目录，例如 `D:\Mods\Dragon-V1.0`。不要在 ZIP 内运行，也不要合并旧版或覆盖游戏目录。启动前按包内 `00-安装与回退.html` 第 04 节备份存档与登记文件。旧版 R12H3 的进度可能会沿用。
3. **检查文件。** 双击 `Check-Dragon.cmd`，看到 `Dragon V1.0 PASS` 再继续。这一步只检查文件和配置，不启动游戏。游戏版本不同仍可能影响兼容性。
4. **进入游戏。** 双击 `Start-Dragon.cmd`，保留命令窗口。进入圆桌后选择「啥子龙」，无需按 F8。**仅限单人离线，请勿联机。**

## 换装、觉醒与退出

- **切换觉醒**　发动觉醒前，单持白龙弦月可进入紫爪形态，双持可进入巨镰形态。技能与遗物效果见包内 `使用指南.html`。
- **换装或读故事**　用 `Options-Wardrobe.cmd` 选择六套衣装之一，也可勾选《失声的钟》。进入圆桌后，从出击点走向遗物仪式，留意第二把椅背。此入口不附加战吼。
- **关闭附加战吼**　用 `Options-NoRoar.cmd` 启动，只保留原生声音。
- **切换入口或回到原版**　一次只开一个入口。正常退出游戏，等命令窗口完成登记、相关程序全部关闭后，再换入口或从 Steam 启动原版。不要把离线档改名成原版档。

## 启动失败怎么办

检查失败时，保留报错，把原 ZIP 重新解压到空目录再检查。如果提示账号、存档或登记冲突，先停下并保留现有文件，按包内安装手册第 05 节排查。不要删除存档或跳过校验。

[返回龙娘项目](README.md) · [V1.0 发行页](https://github.com/TZK111Z/ming/releases/tag/nightreign-dragon-v1.0.0) · [许可与署名](Notices/README.md)
