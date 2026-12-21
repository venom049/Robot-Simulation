# ABB IRB 1600 三层货架码垛 · 自编程序与机器人工具箱

在 MATLAB 中打开本文件夹，运行：

```matlab
start_palletizer
```

点击 **规划完整码垛任务 → 播放**。真实开源模型为 **ABB IRB 1600-10/1.45**。默认六箱分布在三层立架上，每层两箱；从正面吸取、水平退出，搬到工作台按每层三箱、两层排列。播放默认 5 倍速，数据仍使用真实规划秒数。

工具箱部分按课件使用 **Peter Corke RVC1 / RTB 9.10**。直接运行：

```matlab
start_toolbox_palletizer
```

也可在界面右上角切换“自编程序”和“机器人工具箱 / RVC1 RTB9”。切换成功后需要重新规划任务。“工具箱对照”页可运行独立 DH 模型、双向逆解、`jtraj`、`ctraj` 和工作空间验证。安装与 DH 推导见 [工具箱建模与验证](docs/工具箱建模与验证.md)。

回归测试覆盖 6/8/12 箱布局、三层取货、运动学对照和 GUI。工具箱结果位于 `output/toolbox/`，原自编结果位于 `output/simulation/`。

[Nuke 双模式项目包](output/ABB_IRB1600_自编与工具箱.zip) · [六箱任务实录](output/nuke/console.mp4) · [工具箱验证说明](docs/工具箱建模与验证.md)

![Nuke 风格工业园区，ABB 机械臂正在搬运第 4 箱](output/nuke/motion.png)

[待机视差](output/nuke/idle.mp4) · [手动关节](output/nuke/manual.png) · [工具箱完成状态](output/nuke/toolbox.png) · [Nuke 工业全景与实机测试](docs/Nuke工业全景.md)

三维仿真打开后自动从本地加载全景。暂停或复位只影响机器人。查看曲线、工作空间或工具箱对照时背景停止绘制，回到三维仿真时按已过时间接续。背景资源缺失时仍可在原浅色底上操作机器人。

早期课程成果包括[自编演示](output/simulation/palletizer_demo.mp4)、[工具箱演示](output/toolbox/palletizer_demo.mp4)、[自编项目包](output/ABB_IRB1600_三层货架_自编程序.zip)和[模型验证记录](docs/ABB改进验证.md)。

[工具箱对照页](output/nuke/verification.png) · [三种 PTP 插补](output/nuke/ptp.png) · [六关节曲线](output/nuke/joints.png) · [工作空间](output/nuke/workspace.png)

## 使用界面

顶部切换计算模式，左侧切换任务参数和手动关节，中央选择三维场景或分析图表。右侧实时显示末端位姿、六关节数据和码放进度。底部可以播放、暂停、复位、调速和拖动时间轴，状态栏会提示规划结果或碰撞原因。

- **码垛任务**：箱体数量、每层行列、长宽高、搬运速度、安全抬升。改变参数后必须重新规划。
- **手动关节**：J1–J6 独立角度输入或滑块，实时更新 TCP 位置、RPY 姿态及关节表。手动移动会清除任务计划。
- **三维仿真**：牛皮纸色表示待取，琥珀色表示吸附中，青绿色表示已码放。虚线表示完整路径，蓝色实线表示已经走过的轨迹。
- **三种 PTP 插补**：相同起终点、相同 4 s 时长，对比三次、五次和七段 S 曲线。
- **六关节曲线 / 工作空间**：检查角度、速度、加速度以及限位下的可达点云。
- **导出数据与图片**：自编模式保存到 `output/simulation/`，工具箱模式保存到 `output/toolbox/`。两者均包含 CSV、MAT、PNG 和 JSON。

箱体尺寸、数量和排列必须同时满足货架尺寸、工作台尺寸及机器人可达性。界面会说明失败原因；失败的计划不会播放。

## 可复现的运行入口

```matlab
run_tests      % 数学、完整任务、GUI 控件回调测试
run_demo       % 运行默认任务并导出数据、曲线、点云和完成场景
record_demo    % 生成约 20 秒的 MP4 码垛动画

run_toolbox_tests % 工具箱专项数学、任务与 GUI 测试
run_toolbox_demo  % 工具箱实际计算任务 + 对照验证，保存 output/toolbox
record_toolbox_demo % 工具箱任务视频
```

环境：Windows、MATLAB R2025b。默认自编模式使用 MATLAB 基础函数及其原生 GUI、单元测试和绘图功能，无需机器人工具箱。工具箱模式额外使用课件指定的 Peter Corke RTB 9.10，不需要 MathWorks Robotics System Toolbox、Optimization Toolbox 或 Symbolic Math Toolbox。

`tests/isolated/startup.m` 仅用于自动测试进程，恢复该进程的默认 MATLAB 路径，避免本机第三方启动脚本影响测试；不修改个人 MATLAB 配置。

## 主要文件

| 文件 | 用途 |
|---|---|
| `start_palletizer.m` / `palletizer_gui.m` | GUI 入口与控件逻辑 |
| `+pallet/theme.m` / `styleAxes.m` / `styleJoints.m` | 控制台配色、字体和图表样式 |
| `assets/ui/` | 原创 SVG 图标与庭院插图 |
| `+pallet/model.m` | ABB 原始关节原点/轴、限位、速度、偏置吸盘 |
| `+pallet/fk.m` / `ik.m` / `jacobian.m` | 正运动学、解析逆解、几何雅可比 |
| `+pallet/timeLaw.m` / `jointTrajectory.m` | 三次、五次、真正七段 S 曲线和 PTP |
| `+pallet/roundedPath.m` / `evalPath.m` | 三维直线与圆弧的弧长路径 |
| `+pallet/scene.m` / `planTask.m` | 箱体布局、抓取/释放状态、连续任务规划 |
| `+pallet/collisionCheck.m` | 采样连杆包围检查、搬运箱体检查 |
| `+pallet/exportResults.m` | 数据与图像导出 |
| `assets/abb_irb1600/` | 原始 Xacro、七个 STL、Apache-2.0 许可证与来源 |
| `docs/算法说明.md` | 建模公式、逆解推导、规划和数值方法 |
| `docs/作业要求对照.md` | 本阶段覆盖范围与后续任务 |

## 输出数据

`simulation.mat` 保存完整模型、场景、任务和对比曲线。`task_trajectory.csv` 包含时间、阶段、夹持/码放状态、六关节角及一二阶导数、TCP 位置速度加速度。角度为 **rad**，长度为 **m**，时间为 **s**；GUI 为便于阅读，角度显示为 **°**。

`cubic_comparison.csv`、`quintic_comparison.csv`、`scurve_comparison.csv` 对应同一个 PTP 任务。几何路径应当重合，差别是经过相同路径的时间规律。

重新导出任务时，已有视频与界面截图会保留在 `previous_exports/` 子目录，防止旧视频与新 CSV 混用。导出后运行 `record_demo`，为当前 `simulation.mat` 重新生成视频。`palletizer_demo.mp4` 为 20 秒压缩演示，画面显示实际规划时间。

## 阶段边界

本项目完成自编运动学、轨迹规划、场景仿真及 GUI。工作空间图是关节限位下的**运动学可达点云**；路径预检是简化几何、离散采样的环境检查，未声称完成连续碰撞证明或完整自碰撞分析。

ABB 标称臂展为 1.45 m。工作空间中的 TCP 还包含本项目的 220 mm 延长、80 mm 下偏置吸盘夹具，不能将其范围直接当作 ABB 标称臂展。正逆运动学和规划由本项目自编，开放模型来源与公式详见 `docs/算法说明.md`。

机器人工具箱阶段已加入独立 DH 建模、正逆运动学对照、轨迹和工作空间验证及同场景 GUI。工具箱输出独立保存在 `output/toolbox/`，自编输出仍在 `output/simulation/`。

课程后续仍需：ADAMS/MATLAB 动力学联合仿真，以及按老师模板整理最终 Word、PPT。当前轨迹 CSV 可作为后续驱动数据，但不等于已完成联合仿真。
