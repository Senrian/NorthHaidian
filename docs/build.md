# 构建都市漫记

本次发布使用 Godot 4.8 stable。北京与重庆各有一份主场景。Windows 启动器负责选择城市和参数，进入游戏后自动退出。运行时无需 GitHub 登录和网络连接。安装包与附带说明可从 [Releases](https://github.com/Senrian/NorthHaidian/releases) 获取。

## 获取工程

1. 克隆仓库并进入工程根目录。
2. 资源独立发布。在源码根目录打开 PowerShell 执行下方命令。脚本从 v1.1.0 的 GitHub Release 下载资源并核对 SHA-256。如果发现已有的 game/assets，会停下以保留你的修改。

```powershell
.\tools\restore-assets.ps1
```

也可自行下载 [NorthHaidian-v1.1.0-assets.zip](https://github.com/Senrian/NorthHaidian/releases/download/v1.1.0/NorthHaidian-v1.1.0-assets.zip)，把压缩包里的 assets 目录放进 game。使用本地已下载的包时，以下命令也能完成校验和还原。

```powershell
.\tools\restore-assets.ps1 -Archive .\NorthHaidian-v1.1.0-assets.zip
```

3. 对照目录结构，确认 `game/assets/streets.scn`、`game/assets/west_land.bin` 与 `game/assets/scenery/115.bin` 都存在。资源包的 SHA-256 为 `0ae2d1940cd4b92c0630de7213098b85f04d8a536645ca6e863179afc6ee35a4`。
4. 在 Godot 项目管理器导入 [game/project.godot](../game/project.godot)，等首次导入模型和贴图结束。按 F5 运行。Godot 会自行创建 .godot 缓存。完整导入耗用的磁盘空间和内存高于试玩包。
5. 北京篇保留「海淀北部漫游 · 湖畔小院」的存档目录，窗口显示「都市漫记 · 北京海淀」和版本号。重庆篇的目录独立，两个工程都可单独运行。

## 双城版 Windows 快速构建

在仓库根目录运行。先把上文的资源包还原到 game/assets，再准备 Godot 4.8 stable 和同版本的 Windows x64 导出模板。PowerShell 5.1 或更新版和 Windows 的 .NET Framework 4.x 编译器可构建城市选择程序。Python 3.10 或更新版用于生成手册。

```powershell
$env:GODOT4 = 'D:\Godot\Godot_v4.8-stable_win64.exe'
.\game\重建.ps1 -Engine $env:GODOT4 -UseBakedScene
.\cities\chongqing\tools\restore-shared.ps1
.\cities\chongqing\tools\build.ps1 -Engine $env:GODOT4 -Verify
.\launcher\build.ps1
New-Item -ItemType Directory -Path '.\dist\都市漫记\北京海淀','.\dist\都市漫记\重庆' -Force
Copy-Item .\dist\HaidianField.exe '.\dist\都市漫记\北京海淀\'
Copy-Item .\cities\chongqing\dist\Chongqing.exe '.\dist\都市漫记\重庆\'
python .\cities\chongqing\tools\guide.py '.\dist\都市漫记\重庆'
```

北京篇的手册需要先拍摄实际帧，见下文「生成离线漫游手册」。两个城市的手册均命名为「漫游手册.html」。分发时附上 docs/credits、地图数据说明和重庆项目内的许可文件。快捷方式含本地绝对路径，仅在安装目录运行 tools/make-routes.ps1 生成。正式 ZIP 不含快捷方式或存档。

重庆工程复用已校验的 112 份原素材。用 [restore-shared.ps1](../cities/chongqing/tools/restore-shared.ps1) 还原第二份工程所需的文件，无需再次下载。源文件和目标文件名、散列在 [shared.csv](../cities/chongqing/tools/shared.csv)。新图集、手记照片、四段 Ogg 音频和着色器随源码入库。

## 程序入口

| 路径 | 用途 |
| --- | --- |
| [launcher/Journal.cs](../launcher/Journal.cs) | Windows 城市选择、地点快捷方式与画质参数 |
| [cities/chongqing/game/scripts/main.gd](../cities/chongqing/game/scripts/main.gd) | 重庆城市场景、步行、交通、窗口与交互 |
| [cities/chongqing/game/scripts/hud.gd](../cities/chongqing/game/scripts/hud.gd) | 重庆地图、手记和暂停菜单 |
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

### 新增场景与互动

[山谷地图](../game/scripts/ne_sites.gd)与[园林地图](../game/scripts/palace_sites.gd)追加目的地，原 124 个 ID 沿用。园林在旧街景加载后由 [garden_restore](../game/scripts/garden_restore.gd) 清理旧碰撞和重复建筑，再由 [palace_district](../game/scripts/palace_district.gd) 加载新场景。钓鱼纪录单独写入本机的 angling-v1.json，测试模式只在内存中记录。

## 导出北京篇 macOS 通用版

在 Mac 上安装 Godot 4.8 stable 和同版本官方 macOS 导出模板。在仓库根目录运行下列命令，脚本会在缺少资源目录时下载并核对共用的 v1.1.0 资源包。已有压缩包时，可通过环境变量 `ASSETS` 指向它。

```bash
GODOT="/Applications/Godot.app/Contents/MacOS/Godot" bash tools/build-macos.sh
```

脚本依次导入、导出、核对 arm64 和 x86_64 架构、执行本地签名、运行成包测试，并将程序、操作说明和素材署名一起压入 `dist/NorthHaidian-v1.3.0-macOS-Universal.zip`。本地签名未经过 Apple 公证。归档同目录包含 SHA-256 文件。

Windows 使用 Vulkan 与 Forward+。Mac 默认使用 Metal 的 Forward Mobile 路径，保留水面倒影、阴影和植被分级。若要比较体积雾和屏幕空间效果，使用引擎参数 `--rendering-method forward_plus`，放在分隔符 `--` 之前。首次编译耗时可能较长。实机采样可在图形巡览参数末尾加 `--lake-bench --frames=60`，读取日志中的 `LakeBench` 行。帧间隔中位数和第 95 百分位按真实时钟计算。

## 离线配置与存档

[山湖配置](../game/field/apollo.json) 使用 Apollo 发布包的 `configurations` 字段。启动时先加载内置值，再用 `user://mountain-lake.json` 中同一应用、同一命名空间的配置覆盖。可只下发部分键。应用为 `NorthHaidian`，命名空间为 `mountain-lake`，游戏不连接远端服务。取值边界见 [lake_rules.gd](../game/scripts/lake_rules.gd)。无效的覆盖值会跳过，重启后生效。距离用米，速度用米每秒，画面高度用像素，刷新间隔用毫秒。

画质切换只影响三维画面，文字保留原生分辨率。旧版账本首次读取时会补齐巡湖进度和个人纪录。测试命令带上 `--shots`，避免使用游玩存档。

## 导出 Windows 版本

为 Godot 4.8 安装相同版本的官方导出模板。下面的示例假设命令行能找到 godot，可将第一行换为本机 Godot 控制台程序的完整路径。

```powershell
$engine = (Get-Command godot -CommandType Application).Source
.\game\重建.ps1 -Engine $engine -UseBakedScene
```

结果在 `dist/HaidianField.exe`，日志在 `dist/checks`。不传 `-UseBakedScene` 会重新创建静态街区缓存。如果改了道路、旧楼或其他写入 streets.scn 的对象，请执行一次完整构建。烘焙使用桌面图形设备保留 MultiMesh 变换，不能用无图形设备的 headless 模式代替。日常修改山路、商场、服饰和界面可直接复用现有缓存。

## 验证

在仓库根目录运行下面的脚本，直接测试已导出的 Windows 游戏。它会依次检查地图、三座商场的通行和交易、西山道与北岭的往返、五处码头、两条划船赛道和三条骑行线路。每项都要求功能检查通过且游戏进程正常退出。测试以无图形窗口模式运行，不能验证屏幕画面。默认程序路径为 `dist/HaidianField.exe`。使用已下载的试玩版时，加上 `-Executable` 和实际路径。

```powershell
.\tools\test-game.ps1
.\tools\test-game.ps1 -Executable '.\都市漫记\北京海淀\HaidianField.exe' -Cases Stores
```

若要从源码测试，在仓库根目录使用下列命令。每项都把临时记录和截图留在 dist/checks 下。

```powershell
$engine = (Get-Command godot -CommandType Application).Source
Set-Location .\game
& $engine --headless --fixed-fps 60 -- --shots=../dist/checks/lake --lake --lake-test --drive
& $engine --headless --fixed-fps 60 -- --shots=../dist/checks/west --west-test
& $engine --headless --fixed-fps 60 -- --shots=../dist/checks/map --map-test
& $engine --headless --fixed-fps 60 -- --shots=../dist/checks/shops --city-test --mall-walk
& $engine -- --shots=../dist/checks/photos --city-test --postcard --street --retail --stats
```

最后一项需要图形窗口。用 `-- --shots=../dist/checks/tarn --lake --lake-test --balanced --stats` 可拍摄码头和计时赛的实机画面。默认进入槐溪村地图。用 `-- --summer` 直达长廊，`-- --ruins` 前往大水法，`-- --taiwoo`、`-- --haituo`、`-- --fish`、`-- --lake` 分别打开太舞、海坨、钓鱼和山湖地图。可以通过 `-- --west` 进入西山页面，`-- --city` 打开商场，`-- --places` 回到湖畔小院行记，`-- --safe --west` 以轻量窗口进入西山。控制台下用 `--` 隔开引擎参数与游戏参数。

### 山谷、园林与长时间测试

在 game 目录中运行以下 PowerShell 命令。最后一项按真实时间运行，途中检查步道往返、缆车、画舫、离开再切回窗口、地图和垂钓。若需要提前结束，可在其截图目录中新建 finish.txt。测试记录与个人存档分开。

```powershell
& $engine --headless --script ../tools/check_angling.gd
& $engine --headless --fixed-fps 60 -- --shots=../dist/checks/valley --valley --valley-test --fish-book
& $engine --headless --fixed-fps 60 -- --shots=../dist/checks/gardens --summer --gardens-test
& $engine --headless --max-fps 18 -- --shots=../dist/checks/soak --valley --travel-soak=1 --pace=18
```

## 生成离线漫游手册

Windows 试玩目录内放置程序与 `按键与玩法.txt`。用以下命令从程序直接拍摄所需的 PNG，生成一张封面和六组图文路线。图片和 HTML 均留在本地，不需要外部字体或网络连接。脚本会更新同名画册文件。

```powershell
$folder = (New-Item -ItemType Directory -Force -Path .\dist\checks).FullName
$target = (New-Item -ItemType Directory -Force -Path .\dist\local).FullName
Copy-Item .\docs\controls.txt "$target\按键与玩法.txt"
Copy-Item .\dist\HaidianField.exe $target
& .\tools\make-routes.ps1 -InstallDir $target
$views = [ordered]@{
    day = '--size=2304x1296 --gardens-test --photos --summer --high --angles --parks=15,18,153,159'
    dusk = '--size=2048x1152 --gardens-test --photos --summer --high --sunset --angles --parks=142'
    valley = '--size=2048x1152 --valley-test --photos --valley --high --fish-book'
}
foreach ($key in $views.Keys) {
    $options = "--audio-driver Dummy --log-file ""$folder\$key.log"" -- ""--shots=$folder\$key"" --frames=12 " + $views[$key]
    $process = Start-Process .\dist\HaidianField.exe -ArgumentList $options -PassThru -Wait
    if ($process.ExitCode -ne 0) { throw "Failed $key" }
}
python .\tools\build_routebook.py $target --day "$folder\day" --dusk "$folder\dusk" --valley "$folder\valley"
```

## 打包双城版

先按“双城版 Windows 快速构建”生成两个可执行程序、启动器和重庆手册，再执行上方北京手册拍摄命令。将两地手册与署名放回分发目录，然后运行校验和打包脚本。

```powershell
$root = (Resolve-Path '.\dist\都市漫记').Path
$bj = Join-Path $root '北京海淀'
$cq = Join-Path $root '重庆'
Copy-Item -LiteralPath '.\docs\开始漫游.txt' -Destination $root
Copy-Item -LiteralPath '.\dist\local\漫游手册.html','.\dist\local\按键与玩法.txt' -Destination $bj
Copy-Item -LiteralPath '.\dist\local\资料' -Destination $bj -Recurse -Force
Copy-Item -LiteralPath '.\docs\credits' -Destination "$bj\资料" -Recurse -Force
Copy-Item -LiteralPath '.\docs\map-data.md' -Destination "$bj\资料"
Get-ChildItem '.\cities\chongqing\docs' -File | Where-Object {
    $_.Extension -in '.txt','.md'
} | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination "$cq\资料" }
Copy-Item -LiteralPath '.\cities\chongqing\game\assets\people\CREDITS.txt' -Destination "$cq\资料\行人来源.txt"
Copy-Item -LiteralPath '.\docs\credits\沿用场景与地图.txt','.\docs\credits\湖畔小院与山林.txt' -Destination "$cq\资料"
Copy-Item -LiteralPath '.\cities\chongqing\tools\shared.csv' -Destination "$cq\资料"
python .\tools\package_journal.py $root .\dist\release --list
python .\tools\package_journal.py $root .\dist\release
```

[打包脚本](../tools/package_journal.py)从两份手册取得画册图片路径，检查相对链接、版本、素材和许可。只打包指定文件。压缩后会重新读取每一个文件，比较压缩前后的 SHA-256。已有同名包时脚本会停止，请改用新的输出目录。不同时间构建的游戏和截图会导致校验值变化。

### 渲染与窗口测试

在 game 目录运行 `& $engine --script ../tools/batch_check.gd`。脚本比对 CPU 缓存和直接拼接五类网格得到的所有通道，并检查不同长宽高的箱体和运行中发生变化的自定义模型。两地的 `scripts/geo.gd` 相同，改动时请同步。

Windows 启动器只在北京轻量档向引擎传递 `--rendering-method mobile`。在第二项命令的引擎参数部分加上该选项并把 `--balanced` 改成 `--safe`，可以复测轻量模式的切屏。示例从仓库根目录运行，测试时使用单独的输出目录。第一项加速模拟路线，第二项测试窗口恢复，两项都需要显卡。请依次运行。

```powershell
$folder = (New-Item -ItemType Directory -Force -Path '.\dist\checks').FullName
$test = '.\dist\HaidianField.exe'
$first = "--rendering-method mobile --audio-driver Dummy --fixed-fps 10 --log-file ""$folder\stability.log"" -- ""--shots=$folder\stability"" --safe --valley --travel-soak=2 --pace=32 --size=1280x720"
$second = "--audio-driver Dummy --log-file ""$folder\recover.log"" -- ""--shots=$folder\recover"" --window-test --recovery-test --balanced --interval=5"
foreach ($flags in $first, $second) {
    $proc = Start-Process $test -ArgumentList $flags -PassThru -Wait
    if ($proc.ExitCode -ne 0) { throw 'Check failed' }
}
```

重庆窗口恢复、手记操作、切屏和地图截图测试由 `cities/chongqing/tools/build.ps1 -Verify -Visual` 运行。详见[重庆工程](../cities/chongqing/README.md)。

## 重建雕刻和庭院

仓库已包含生成的网格和贴图。只有修改造型时才需要 Python 依赖。在根目录安装 tools/requirements.txt，再运行 tools/garden_carvings.py 生成石狮与铜牛。庭院按 ymy_stone_bake.py、ymy_gallery_bake.py、ymy_hanjing_bake.py 的顺序生成，三项共用同一套切角石板。海坨等山区的数据由 tools/valley.py 与 tools/alpine_ridges.py 生成。改动数据文件后要重新导出成品，检查日志中有 [Carvings] 6 meshes 且没有脚本、渲染或内存错误。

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
