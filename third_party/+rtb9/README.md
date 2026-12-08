# RVC1 随包备用逆运动学函数

`ikine.m` 是本机官方 RVC1 / Robotics Toolbox 9.10.0 发行包中
`robot/@SerialLink/ikine.m-new` 的逐字节副本，仅改变磁盘文件名和所在目录。
作者 Peter I. Corke，保留源文件版权及 LGPL-3.0-or-later 声明；许可证见 `LGPL-LICENCE.txt`。

- 官方下载入口：https://petercorke.com/toolboxes/robotics-toolbox/ （RVC 1st edition）。
- SHA-256：`24e757e2344d561a24cb1da18dd17d0acc54c88dcda3c288e0c284e74d3ca750`。
- 本项目调用：`rtb9.ikine(robot,T,seed,'pinv','novarstep',...)`。
- 算法未改写，使用已安装工具箱的 `fkine`、`jacob0`、`tr2delta`、`tb_optparse` 等。
- 只把 `third_party` 加入当前 MATLAB 路径，不把包目录 `+rtb9` 直接加入路径；不会覆盖 `SerialLink.ikine`。

保留此副本是为了绕过 RVC1 随包主 `ikine.m` 的轴角误差处理问题；原版 `ikine6s` 的通用偏置结构分支也未通过本项目 ABB 参数的闭环检查，因此不用于交付。详见 `docs/工具箱建模与验证.md`。
