# Nuke 工业全景与 MATLAB 实机验证

在项目根目录运行 `start_palletizer` 或 `start_toolbox_palletizer`。进入三维仿真后，观察左侧管道和远处冷却塔。背景从启动起向右滚动。可直接点击“规划完整码垛任务”，再点击“播放”。

[六箱搬运实录](../output/nuke/console.mp4) · [待机视差](../output/nuke/idle.mp4) · [待机](../output/nuke/idle.png) · [紧凑窗口](../output/nuke/compact.png) · [手动关节](../output/nuke/manual.png) · [自编完成](../output/nuke/completed.png) · [工具箱完成](../output/nuke/toolbox.png)

## 同一任务的第 99.97 秒

下图来自 1600 × 900 的实际窗口。此时三箱已码放，吸盘夹持第四箱。可在 Git 历史中查看[同一时刻的旧版截图](https://github.com/venom049/Robot-Simulation/blob/6ef152f1a35b2d8799d984ea97dcb578fd3510ad/output/panorama/motion.png)。

![Nuke 工业厂区中的第四箱搬运](../output/nuke/motion.png)

冷白墙板、蓝色厂房、烟囱和冷却塔构成远景。黄色限定在工位边缘、设备编号、当前模式及选中标签等位置。ABB 橙色连杆、蓝色轨迹、琥珀色夹持箱和青绿色已码放箱保持可辨。工位黄线、角部斜纹、阴影属于显示对象，碰撞检测仍读取原场景障碍物。

[三种 PTP 插补](../output/nuke/ptp.png) · [六关节曲线](../output/nuke/joints.png) · [工作空间](../output/nuke/workspace.png) · [工具箱交叉验证](../output/nuke/verification.png)

## 设计与实现

厂区构图参考 [Valve 早期 Nuke 重制说明](https://www.counter-strike.net/reintroducing_nuke) 和 [CS2 Nuke 区域图](https://profilerr.net/nuke-callouts-explanation-for-all-nuke-map-callouts/) 的室外尺度、区域编号与设备配色。墙板接缝、设备组装和工作站前景分别参考 [Kingspan 工业围护板资料](https://damcdn.kingspan.com/assets/product/public/original/ASS_1234228.pdf)、[80 Level 工业环境建模案例](https://80.lv/articles/creating-industrial-environment-in-ue4) 和 [ABB 拆垛工作站资料](https://library.e.abb.com/public/26286594dad049e8a06d1c061fe1aceb/Brochure%20_Robotic%20Depalletizer%20-%20AMENDS%2023.3.23.pdf)。厂房、设备、图标和纹理由本项目自行制作，没有提取游戏资产、拼接截图或复刻地图布局。

[离线绘制程序](../scripts/panorama/) 按 8192 × 1536 构建可水平循环的场景。旋转曲面生成冷却塔和储罐，钢构件、卷帘门、扶梯、风机、百叶窗及管架按区段组合。深度、阳光投影、环境遮蔽和材质噪声共享水平周期。运行资源采用 2 × 2 覆盖采样下采样到 4096 × 768，每层保留透明通道。四层像素解码后约 48 MiB，合成缓存另计。

| 由远到近 | 本地资源 | 高 720 px 时向右速度 | 运行图首尾差 | 相邻列差 P95 |
| --- | --- | ---: | ---: | ---: |
| 天空和云 | `sky.png` | 0.45 px/s | 0.19 | 0.29 |
| 冷却塔、远处厂区 | `ridge.png` | 1.12 px/s | 1.10 | 4.92 |
| 厂房、储罐、装卸口 | `town.png` | 2.48 px/s | 0.62 | 9.17 |
| 管架、钢梁、托盘 | `court.png` | 4.30 px/s | 0.87 | 6.30 |

首尾差是预乘透明度后两端 RGBA 列的平均绝对差，数值范围 0 至 255。主体层将切点移至平整墙面，同时补偿初始偏移。以动画周期前后各 3 毫秒为采样点，扣除一个纹理周期，四层净位移为 0.0010、0.0025、0.0155、0.0196 px，包含正常前进量与浏览器矩阵读数舍入。

- [主题](../+pallet/theme.m)、[主窗口](../palletizer_gui.m) 与 [场景](../+pallet/drawScene.m) 沿用旧版布局、控件、相机、STL、轨迹和数据接口。图表采用同一套主题色。
- [背景挂载](../+pallet/panorama.m) 和 [离线页面](../assets/environment/panorama.html) 仅覆盖三维视口。每层使用两份相邻图片与线性 Web Animations 变换。视口固定遮罩减弱中央对比度，下沿衔接工位地面。播放、暂停和复位均不改背景时钟。切页时暂停绘制，返回后按实际经过时间重算相位。
- MATLAB R2025b 内部画布和滑块样式使用了非公开的 DOM 类名。局部滤镜仅将底色 RGB 各通道相差不超过 1 的像素透明化。升级 MATLAB 后应复测画布、滑块与焦点样式。文件缺失、解码失败或等待画布超过 20 秒时保留浅色背景。关闭页面时取消动画、断开观察器并恢复宿主样式。
- MATLAB 运行只用项目内资源。母版单独存为 `output/nuke/industrial_8192x1536.zip`，未嵌入双模式项目包。需要重绘时可在项目根目录使用 .NET 10 SDK 执行以下命令。第一条重建运行图，第二条输出母版到 `tmp/nuke-masters/`。

```powershell
dotnet run --project scripts/panorama/atlas.csproj -c Release
dotnet run --project scripts/panorama/atlas.csproj -c Release -- --master
```

## 实机测试

- MATLAB R2025b 的 [回归结果](../output/nuke/final_validation.log) 共 43 项通过。自编 32 项包含数学、导出、GUI 和碰撞检查，RTB 9.10 专项 11 项包含交叉验证、6/8/12 箱任务及切换失败恢复。可分别运行 `run_tests` 和 `run_toolbox_tests`。工具箱迭代逆解发出初始关节角接近奇异位形的警告，验证完成。102 个位姿、12001 个工作空间点均通过，正解位置最大误差为 6.84 × 10⁻¹⁶ m。
- [连续运行 180.2 秒](../output/nuke/continuous.log) 跨五个页面、窗口缩放、视角调整、手动 J1 数值和 J2 滑块、模式切换、工具箱规划、四档倍率、暂停、复位、时间轴跳转和任务完成。视口中心两次命中原生 SceneView 画布，关闭后已检查播放定时器与背景组件失效。
- 测试请求 1326 × 658、1366 × 768、1600 × 900、1920 × 1080、2560 × 1440。受桌面可用尺寸和 150% 缩放限制，两个最大尺寸下实测画布均约 1004 × 779，未完成对应物理显示器的逐分辨率全屏验收。
- [窗口录制记录](../output/nuke/final_media.log) 与 [视频逐帧回读](../output/nuke/video_readback.log) 对应两段 2050 × 1152、30 fps 的 H.264 实录。主视频 1222 帧，待机 660 帧。主视频中，规划期间第 3 至 9 秒冷却塔右移 7.37 像素，暂停期间第 18 至 20.5 秒右移 3.14 像素。待机实录中，冷却塔和近处管道平均右移 1.24 和 4.78 录屏像素/秒，储罐前 12 秒右移 2.75 像素/秒。取短区间可避开静止坐标轴和设备遮挡。

## 同机开销

[测量日志](../output/nuke/comparison.log) 依次记录旧版 `6ef152f` 和新版。两次均使用 1366 × 768 窗口、自编模式、默认六箱、5 倍速，各测一次。

| 测量项 | Dust II | Nuke |
| --- | ---: | ---: |
| 六箱规划按钮回调 | 7.453 s | 7.269 s |
| 约 9 秒内观察到的机器人采样索引变化 | 119 次 / 9.060 s | 107 次 / 9.040 s |
| 待机网页帧回调次数/秒 | 239.8 | 239.4 |
| 播放网页帧回调次数/秒 | 148.5 | 125.9 |
| 播放网页帧回调间隔 P95 | 20.9 ms | 29.1 ms |

这次新版规划少用约 0.18 秒，播放时观察到的索引变化较少，网页回调的长间隔有所增加。单次结果会受系统负载影响。索引按约 15 毫秒轮询会漏掉中间状态。日志的 `fps` 来自测试页面的 `requestAnimationFrame` 回调，视频 30 fps 是编码设置。两者都无法保证屏幕持续呈现 30 或 60 个不同画面每秒。
