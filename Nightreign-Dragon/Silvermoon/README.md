# 白龙弦月 · Silvermoon A01

![白色骨环和紫晶](预览/02-月弧.png)

从 [A 款概念稿](../Concepts/A-白龙弦月.png) 发展出的独立静态巨镰。高约 2.37 米，宽约 1.35 米。默认握点一致，便于在多个细节级别之间比较轮廓。此处保留独立美术版本，不包含游戏角色骨骼、武器参数或动作。

[离线交互预览](白龙弦月-交互预览.html) · [全貌](预览/01-全貌.png) · [龙心与白玫瑰](预览/03-龙心与白玫瑰.png) · [背面](预览/05-背面.png) · [尾晶](预览/06-尾晶.png) · [环绕视频](预览/09-白龙弦月-环绕.mp4)

## 选一个模型

| 模型 | 三角面 | 网格 | 内嵌图像 | 适用 |
| --- | ---: | ---: | ---: | --- |
| [Master](GLB/Silvermoon-00-Master.glb) | 187,168 | 40 | 8 | 近景，查看立体鳞片、白角与花冠 |
| [Detail](GLB/Silvermoon-01-Detail.glb) | 36,430 | 36 | 8 | 保留立体装饰的展示视角 |
| [Standard](GLB/Silvermoon-02-Standard.glb) | 12,424 | 33 | 11 | 观察法线贴图对鳞片的替代 |
| [Lite](GLB/Silvermoon-03-Lite.glb) | 5,752 | 26 | 11 | 快速看比例与握持轮廓 |

四份 GLB 都可单独导入。GLB 是常态快照，编辑分层发光请用 [高精 Blender 场景](白龙弦月.blend) 或 [轻量场景](白龙弦月-轻量.blend)。独立贴图存放在 [贴图目录](贴图/)。

## 一次材质实验

1. 在 Blender 5.3 中找到根物体 `白龙弦月  |  Grip pivot`，展开物体自定义属性。
2. 切换至材质预览或渲染模式。把 `moon_charge` 从 0 逐级调到 3。
3. 观察从龙心到刀尖依次点亮的 03、02、01 三段月弧。发光强度从 0.28 变为 3.03。静帧对照见 [0](预览/逆鳞/Layer-0.png) · [1](预览/逆鳞/Layer-1.png) · [2](预览/逆鳞/Layer-2.png) · [3](预览/逆鳞/Layer-3.png)。
4. 切换到轻量场景对照同一机位。纹理使用 `RibbonUV`，重复装饰可能共享 UV 空间。若要烘焙整件武器，先在副本中整理图集。

## 从脚本重建

请在 **Silvermoon 的独立副本** 内执行。生成脚本会覆盖同名成品，渲染还会生成工作帧。保留 UTF-8 中文路径。示例假定 Blender 5.3 已在命令搜索路径中。

```text
blender --background --factory-startup --python-exit-code 1 --python 制作源文件/release.py
blender --background --factory-startup --python-exit-code 1 --python 制作源文件/check_packed.py
blender --background --factory-startup --python-exit-code 1 --python 制作源文件/verify.py
blender --background --factory-startup --python-exit-code 1 --python 制作源文件/gallery.py -- stills
python 制作源文件/make_viewer.py
```

- [looms.py](制作源文件/looms.py) 定义截面与管线网格，[crescent.py](制作源文件/crescent.py) 塑造月弧，[ornament.py](制作源文件/ornament.py) 组织装饰，[compact.py](制作源文件/compact.py) 减少细分。
- 要生成 8 秒无声环绕视频，安装 FFmpeg 后，将静帧命令末尾的 `stills` 换成 `movie`。离线网页由 Python 标准库打包，浏览器测试另需 Playwright 和 Chrome。
- [重新载入报告](校验/Reopen.json) 与 [贴图检查](校验/Packed.json) 对应本包两份 Blender 场景。重新生成后请另做校验并检查本机路径元数据。
- [预览页面](白龙弦月-交互预览.html) 中左键拖动旋转，右键平移，滚轮缩放，双击复位。可切换高精与轻量，或查看三角网格。

[返回项目](../README.md)
