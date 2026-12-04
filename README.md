# 跨学科仿真协同平台（ISCP）

> Interdisciplinary Simulation Collaboration Platform — 一个桌面级“智能仿真工作台”：
> 28 个学科、406 个真实可算的科学模型，支持学科交叉耦合联合仿真与智能总结，
> 前端为 Godot 4 中文界面，后端为纯标准库 Python 仿真服务。

## ✨ 功能特性

- **28 个学科 / 406 个真实模型**：航天、气候、生态、流体、空气动力、电路、热力学、
  概率统计、网络科学、运筹学、化学、电磁学、光学、声学、结构力学、材料、控制、
  信号、量子、人口迁移、博弈论、经济学、社会学、交通、金融、地球科学、天文学、心理学决策
- **学科交叉耦合引擎**：32 组文献支撑的手工耦合 + 同物理量自动值传递（单位自动换算），
  多模型勾选即联合迭代仿真（如 气候×生态×人口迁移）
- **智能总结**：曲线形态分析（趋势/极值）+ 按学科定制的用途建议 + 耦合报告
- **教科书基准验证**：32 项课本参考值逐点核验全部通过；403 模型 × 3 组边界参数扫描零异常
- **启动动画**：纯黑屏 → 原子标志模糊到清晰浮现 + 电子绕轨旋转（GPU 着色器模糊）
- 搜索引擎式模型检索（回车筛选）、项目保存/加载、三页导航、大字体中文界面
- 航天链路接入真实工程软件 **GMAT R2026a**（轨道→大气→阻力串联）

## 🧱 技术栈

| 层 | 技术 | 说明 |
|---|---|---|
| 前端 | Godot 4.7.2（GDScript） | 纯代码构建 UI，无场景文件依赖 |
| 后端 | Python 3.12（仅标准库） | http.server 多线程服务，端口 8765 |
| 航天 | GMAT R2026a | 轨道传播（可选组件） |
| 打包 | PyInstaller（后端）+ Godot 导出模板（前端） | Windows 独立发行版 |

## 📁 目录结构

```
├── godot_project/            # Godot 前端工程（Godot 4.7.2）
│   ├── project.godot         # 工程配置（图标/启动图/窗口）
│   ├── main.tscn             # 主场景（仅挂载脚本）
│   ├── export_presets.cfg    # Windows 导出预设（已配好图标与输出）
│   ├── icon.svg              # 原子标志
│   ├── boot_splash.png       # 纯黑启动图
│   ├── scripts/main.gd       # 全部前端逻辑（约 3900 行）
│   ├── shaders/splash_blur.gdshader  # 启动页高斯模糊着色器
│   └── assets/bg_multi.jpg   # 统一背景（赛博朋克街景）
├── backend/
│   ├── service.py            # 仿真后端（约 12000 行：406 模型 + 耦合引擎 + 智能总结）
│   └── start_service.bat     # 一键启动后端
├── docs/
│   └── ADAPTER-SPEC.md       # 后端适配器编写规范
├── packaging/
│   ├── 使用说明.txt          # 成品使用说明
│   ├── 启动.ps1              # 可选的标题修正启动器（旧版打包用，新版发行版不需要）
│   └── 图标.ico              # 桌面快捷方式图标
└── README.md
```

## 🚀 开发运行

**后端**（先启动）：
```bat
cd backend
python service.py          # 监听 http://127.0.0.1:8765
```

**前端**：
```bat
godot --path godot_project
```
> 前端启动后自动请求 `/models` 拉取模型元数据；后端不可用时界面回退到内置参数表，
> 但仿真需要后端在线。

**航天链路**（可选）：把 GMAT 放在 `C:/Users/zhang/Documents/仿真平台/GMAT/`，
后端检测到 `GmatConsole.exe` 即启用真实轨道传播。

## 📦 打包发布

1. 安装 Godot 4.7.2 导出模板到 `%APPDATA%\Godot\export_templates\4.7.2.stable\`
2. 导出前端（pck 内嵌，单 exe）：
   ```bat
   godot --headless --path godot_project --export-release "Windows Desktop" 仿真协同平台.exe
   ```
3. 用 PyInstaller 打包后端：
   ```bat
   pyinstaller --onefile --name SimulationService backend/service.py
   ```
4. 成品目录放：`仿真协同平台.exe` + `SimulationService.exe` + `GMAT\`（可选）+ `使用说明.txt`
   - 前端启动时自动拉起同目录的 `SimulationService.exe`（前端负责探测并启动后端）

## 📊 代码规模

| 文件 | 行数（约） |
|---|---|
| scripts/main.gd | 3900+ |
| backend/service.py | 12500+（406 个模型适配器 + 32 组耦合 + 自动关联 + 智能总结） |

## 📝 质量保障记录

- 406 模型全部通过“默认/最小/最大”三组参数边界测试（无崩溃、无 NaN/Inf）
- 32 项教科书基准参考值逐点核验通过（理想气体、卡诺、普朗克、BS 期权、声速、GEO 周期等）
- 历史修复的学术错误：奥肯定律方向、布雷斯悖论不成立、主序星质光关系、视向速度缺周期项、
  修正久期等（详见提交历史）

## ⚠️ 开发注意事项

- `main.gd` 中 `_parameter_label` 字典的键**必须全局唯一**（参数名冲突会导致 Godot 解析错误）
- 两份 `main.gd`（开发副本与本仓库）需保持同步
- 后端模型适配器统一返回 `(points, meta)`，meta 用 `_series_meta()` 生成

## 🔧 首次部署需修改的硬编码路径

`godot_project/scripts/main.gd` 中的以下常量按本机情况修改（搜索即可定位）：

| 常量 | 含义 |
|---|---|
| `SERVICE_SCRIPT` | 后端 service.py 路径（打包模式自动忽略） |
| `PYTHON_PATH` | Python 解释器路径（打包模式自动忽略） |
| GMAT 相关路径 | 航天链路的 GMAT 安装目录 |
| `DEFAULT_PROJECT_DIR` | 项目保存目录（默认 `C:/Users/zhang/Desktop/SimProjects`） |

