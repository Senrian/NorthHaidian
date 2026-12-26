# 打开并构建西山篇

本次发布使用 Godot 4.8 stable，渲染方式为 Forward+。主场景是 [game/main.tscn](../game/main.tscn)。运行时无需 GitHub 登录和网络连接。若只想游玩，请直接下载 [Windows x64 试玩包](https://github.com/Senrian/NorthHaidian/releases/download/v1.1.0/NorthHaidian-v1.1.0-Windows-x64.zip)，完整解压后双击 HaidianField.exe。

## 获取工程

1. 下载 [v1.1.0 的源码](https://github.com/Senrian/NorthHaidian/archive/refs/tags/v1.1.0.zip) 并解压。也可以克隆仓库并切换到 v1.1.0。
2. 资源独立发布。在源码根目录打开 PowerShell 执行下方命令。脚本从同一版本的 GitHub Release 下载资源并核对 SHA-256。如果发现已有的 game/assets，会停下以保留你的修改。

```powershell
.\tools\restore-assets.ps1
```

也可自行下载 [NorthHaidian-v1.1.0-assets.zip](https://github.com/Senrian/NorthHaidian/releases/download/v1.1.0/NorthHaidian-v1.1.0-assets.zip)，把压缩包里的 assets 目录放进 game。使用本地已下载的包时，以下命令也能完成校验和还原。

```powershell
.\tools\restore-assets.ps1 -Archive .\NorthHaidian-v1.1.0-assets.zip
```

3. 对照目录结构，确认 `game/assets/streets.scn`、`game/assets/west_land.bin` 与 `game/assets/scenery/115.bin` 都存在。资源包的 SHA-256 为 `0ae2d1940cd4b92c0630de7213098b85f04d8a536645ca6e863179afc6ee35a4`。
4. 在 Godot 项目管理器导入 [game/project.godot](../game/project.godot)，等首次导入模型和贴图结束。按 F5 运行。Godot 会自行创建 .godot 缓存。完整导入耗用的磁盘空间和内存高于试玩包。
5. 引擎保留“海淀北部漫游 · 湖畔小院”的应用目录名以兼容原存档，窗口标题会显示西山篇。

## 程序入口

| 路径 | 用途 |
| --- | --- |
| [game/scripts/main.gd](../game/scripts/main.gd) | 载入场景、绑定输入、地图预览和确认前往 |
| [game/scripts/life.gd](../game/scripts/life.gd) | 互动、室内、音效、街区接入 |
| [game/scripts/west_ground.gd](../game/scripts/west_ground.gd) | 地形块、碰撞、树林和西山各景点 |
| [game/scripts/west_sites.gd](../game/scripts/west_sites.gd) | 12 个地点的落脚点、方向和介绍 |
| [game/scripts/city_district.gd](../game/scripts/city_district.gd) | 三处商场入口、客流和墙体遮挡 |
| [game/scripts/city_people.gd](../game/scripts/city_people.gd) | 行人路线、穿搭、配件和分时出勤 |
| [game/scripts/player.gd](../game/scripts/player.gd) | 徒步、登山、电动车、自动巡游 |
| [game/scripts/map_book.gd](../game/scripts/map_book.gd) | 分类、相册、搜索、足迹 |
| [game/shaders](../game/shaders) | 地形材质、植被、人物、玻璃与水面 |
| [game/bake.gd](../game/bake.gd) | 将静态道路和城区保存为可复用的街景缓存 |

## 导出 Windows 版本

为 Godot 4.8 安装相同版本的官方导出模板。下面的示例假设命令行能找到 godot，可将第一行换为本机 Godot 控制台程序的完整路径。

```powershell
$engine = (Get-Command godot -CommandType Application).Source
.\game\重建.ps1 -Engine $engine -UseBakedScene
```

结果在 `dist/HaidianField.exe`，日志在 `dist/checks`。不传 `-UseBakedScene` 会重新创建静态街区缓存。如果改了道路、旧楼或其他写入 streets.scn 的对象，请执行一次完整构建。烘焙使用桌面图形设备保留 MultiMesh 变换，不能用无图形设备的 headless 模式代替。日常修改山路、商场、服饰和界面可直接复用现有缓存。

## 验证

在仓库根目录运行下面的脚本，直接测试已导出的 Windows 游戏。它会依次检查地图、三座商场的通行和交易、西山道与北岭的往返。每项都要求功能检查通过且游戏进程正常退出。测试以无图形窗口模式运行，不能验证屏幕画面。默认程序路径为 `dist/HaidianField.exe`。使用已下载的试玩版时，加上 `-Executable` 和实际路径。

```powershell
.\tools\test-game.ps1
.\tools\test-game.ps1 -Executable .\NorthHaidian\HaidianField.exe -Cases Stores
```

若要从源码测试，在仓库根目录使用下列命令。每项都把临时记录和截图留在 dist/checks 下。

```powershell
$engine = (Get-Command godot -CommandType Application).Source
Set-Location .\game
& $engine --headless --fixed-fps 60 -- --shots=../dist/checks/west --west-test
& $engine --headless --fixed-fps 60 -- --shots=../dist/checks/map --map-test
& $engine --headless --fixed-fps 60 -- --shots=../dist/checks/shops --city-test --mall-walk
& $engine -- --shots=../dist/checks/photos --city-test --postcard --street --retail --stats
```

最后一项需要图形窗口。可以通过 `-- --west` 进入西山页面，`-- --city` 打开商场，`-- --places` 回到湖畔小院行记，`-- --safe --west` 以轻量窗口进入西山。控制台下用 `--` 隔开引擎参数与游戏参数。

## 地形与素材

资源包已含生成好的山路、树林和北岭步道。仅当调整地貌时才需要 Python。下列命令从 **game** 目录执行，会重新写入四份 west 数据，按需先保存自己的改动。

```powershell
python -m pip install -r ../tools/requirements.txt
python ../tools/生成西山.py
python ../tools/打包西山.py
python ../tools/北岭.py
```

中间文件存放在 .terrain。脚本从既有的 relief.bin 和 north_terrain.bin 读取底图，生成 west_land.bin、west_woods.bin、west_map.bin、west_ridge.bin。生成脚本的输出不含每个地标的手工建筑和互动，这些在游戏运行时由 GDScript 添加。若修改山中景点的位置，还要同步地图名录、落脚点和预览照片。

[材质、模型及字体来源](credits/) · [街区与山路的创作说明](credits/西山篇与街区.md) · [画面生成提示词](credits/图像提示词.md) · [原有地图数据格式及署名](map-data.md)

项目中不同来源的素材和地图数据适用各自的许可，详见随附说明。
