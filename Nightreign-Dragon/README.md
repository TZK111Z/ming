# 啥子龙 · 雪山守钟人

**《黑夜君临》独立角色 Mod　/　原创内容与技术分享版　/　V1.0**

**[安装与使用教程](INSTALL.md)** · [玩家离线安装版 ZIP](https://github.com/TZK111Z/ming/releases/download/nightreign-dragon-v1.0.0/Nightreign-Dragon-Player-v1.0-Windows-Offline.zip) · [原创内容与技术分享版 ZIP](https://github.com/TZK111Z/ming/releases/download/nightreign-dragon-v1.0.0/Nightreign-Dragon-Share-v1.0.zip)

角色形象设计 [ZipZipPipe](https://space.bilibili.com/4168597) · [原作者《龙娘三视图》](https://www.bilibili.com/opus/1238613841710940181)　/　角色建模、衣装适配与 Mod 制作 TZK111Z

![月白衣装与失声的钟](Gallery/cover.png)

> 这一次，换我去接他。

她把一枚逆鳞系进失声的钟里。第三声落下时，雪道上亮起了灯。守钟人却没回来。如今，她用长镰的柄叩地，听雨里有没有人回答。

**分享版完整解压后，双击 [index.html](index.html)。** 可以换衣装、旋转白龙弦月、试两种觉醒的触发顺序，或读四章《失声的钟》。图鉴在本地浏览器运行，不用安装游戏、启动服务或登录账号。网页托管平台上的 HTML 源码预览不会运行交互功能。

## 从哪里开始

| 想看什么 | 建议入口 |
| --- | --- |
| 角色与衣料 | [六套衣装图册](Gallery/README.md) · 每套含正面、背面、细节、龙尾 |
| 专属巨镰 | [创作过程](Silvermoon/README.md) · [离线三维查看器](Silvermoon/白龙弦月-交互预览.html) · [8 秒环绕](Silvermoon/预览/09-白龙弦月-环绕.mp4) |
| 设计取舍 | [白龙弦月](Concepts/A-白龙弦月.png) · [逆鳞龙翼](Concepts/B-逆鳞龙翼.png) · [碎月龙心](Concepts/C-碎月龙心.png) |
| 角色机制 | [两种觉醒、三层逆鳞与四件遗物](Skills/README.md) |
| 角色故事 | [《失声的钟》中英对照与四张插画](Story/README.md) |
| 工程实现 | [制作脚本与参考源码](Tools/README.md) · [版本边界与来源](Notices/README.md) |

## 两种读法

- **看作品**　不支持 WebGL 2 时，直接打开[巨镰全貌](Silvermoon/预览/01-全貌.png)与[月弧细节](Silvermoon/预览/02-月弧.png)。图鉴附有中英双语短篇，点击章节编号即可翻页。
- **学制作**　从 [Blender 高精场景](Silvermoon/白龙弦月.blend) 的 `moon_charge` 属性入手，再对照[四档 GLB](Silvermoon/GLB/)和[生成脚本](Silvermoon/制作源文件/release.py)。用 Python 3.10 或更新版本执行 `python Tools/inspect_share.py` 可检查文件内容与贴图依赖。

## 边界

这里的可编辑三维工程是**白龙弦月武器**。龙娘衣装提供渲染图，不含角色绑定模型、原游戏资源、语音采样、框架二进制、存档或游戏安装程序。技术示例中保留了依赖外部运行环境的源文件，不能用此目录单独启动游戏。

原创图文和模型使用 **CC BY-NC 4.0**，原创软件使用 **PolyForm Noncommercial 1.0.0**。参见[完整授权范围与第三方署名](Notices/README.md)。项目整理署名 **TZK111Z**。非官方创作。
