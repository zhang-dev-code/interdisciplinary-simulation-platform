# 跨学科仿真协同平台 (ISCP)

> Interdisciplinary Simulation Collaboration Platform
> 28 个学科 · 406 个真实模型 · 学科交叉耦合引擎 · 智能总结 · 10 语言界面


![ISCP 首页截图](screenshot.png)

[![Download v1.0.0](https://img.shields.io/badge/Download-v1.0.0-blue)](https://github.com/zhang-dev-code/interdisciplinary-simulation-platform/releases/tag/v1.0.0)

## ⬇️ 立即使用（免安装 · Windows 10/11 64 位）

1. 打开 [Releases 页面](https://github.com/zhang-dev-code/interdisciplinary-simulation-platform/releases/tag/v1.0.0)
2. 下载 `ISCP-Portable.exe` 和 `SimulationService.exe`，放同一文件夹
3. 双击 `ISCP-Portable.exe` → SmartScreen 提示选「仍要运行」→ 防火墙选「允许」

**无需安装 Python / Godot**。开发者源码运行方式见下文。

---

## 📖 Get Started (Portable, Windows 10/11 x64)

1. Open the [Releases page](https://github.com/zhang-dev-code/interdisciplinary-simulation-platform/releases/tag/v1.0.0)
2. Download `ISCP-Portable.exe` + `SimulationService.exe` into the same folder
3. Double-click `ISCP-Portable.exe` → "Run anyway" on SmartScreen → "Allow" on firewall

No Python/Godot required. Developer setup below.

---

## ✨ 功能亮点

- **28 学科 / 406 模型**：航天（GMAT 轨道 + NRLMSISE-00 大气）、气候、生态、流体、空气动力、电路、热力学、概率统计、网络科学、运筹学、化学、电磁学、光学、声学、结构力学、材料、控制、信号、量子、人口迁移、博弈论、经济学、社会学、交通、金融、地科、天文、心理学
- **学科交叉耦合引擎**：32 组耦合关系（气候→生态、金融加速器、雷诺-努塞尔类比……）+ 同物理量自动关联（单位换算），运行前可查看**耦合关系可视化**（谁传给谁、当前值、调整量）
- **智能总结**：趋势识别（上升/下降/振荡/收敛）、峰值/终点统计、用途建议、耦合报告
- **10 语言全系统同步**：中文 / English / Français / Deutsch / Español / 日本語 / Português / Italiano / Русский / 한국어——界面、模型名、参数名、单位、总结、耦合报告、坐标轴标签全量同步（含自动化语言审计脚本）
- **现代化交互**：键盘快捷键（Ctrl+S 保存、Ctrl+R 运行、Ctrl+K 命令面板、Esc 返回）、参数撤销/重做、Toast 通知、页面过渡动画、曲线悬停读数/滚轮缩放/拖拽平移/双击复位
- **项目管理**：文件夹管理、项目保存/加载/删除

## 🗂 仓库结构

```
├── godot_project/          # Godot 4.7 前端（GDScript）
│   ├── scripts/main.gd     # 主界面（全部 UI 与交互）
│   ├── assets/             # 学科主题背景
│   ├── shaders/            # 着色器
│   └── project.godot
├── backend/
│   ├── service.py          # Python 仿真服务（406 模型 + 耦合 + 总结 + 多语言）
│   ├── start_service.bat   # 一键启动后端
│   └── audit_i18n.py       # 语言同步自动化审计（3942 项全量回归）
├── docs/ADAPTER-SPEC.md    # 适配器规范
├── packaging/              # 打包脚本与图标
└── LICENSE (MIT)
```

## 🚀 快速开始

1. 启动后端（Python 3.10+，纯标准库无第三方依赖）：
   ```bat
   cd backend
   python service.py
   ```
   服务监听 `http://127.0.0.1:8765`（健康检查：`/health`）
2. 用 Godot 4.7 打开 `godot_project/` 运行（前端自动检测并拉起后端）
3. 或使用打包好的发行版 exe（内置后端自动启动）

## 🔌 后端接口

| 接口 | 说明 |
|---|---|
| `POST /run` | 运行仿真（workflow/parameters/lang/label_map） |
| `POST /couplings` | 当前模型组合的耦合关系与实时计算值 |
| `GET /health` | 健康检查 |
| `GET /models` | 模型元数据 |

## 🧪 语言审计

```bat
cd backend
python audit_i18n.py
```
对 406 模型 × 9 外语 + 32 耦合组合执行 3942 次请求，逐字段扫描中文残留并输出报告。

## 📄 许可

MIT License — 详见 [LICENSE](LICENSE)
