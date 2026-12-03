# 末日方舟 ARK SURVIVAL

智能末日生存基地管理与自动化仿真系统，基于 HarmonyOS Stage 模型、ArkTS / ArkUI 开发。

![基地总览](docs/screenshot-dashboard.jpeg)

## 当前版本

- 版本：`0.6.0`
- versionCode：`1000005`
- 目标 SDK：HarmonyOS 5.0.5（API 17）
- 开发工具：DevEco Studio 5.0.13.240
- 构建工具：hvigor 5.17.6
- 当前阶段：阶段六「全系统集成与测试」已完成，等待最终确认

## 软件需求说明书

完整的功能模块、整体架构、成员分工、模块接口、数据结构和存储方式见：

- [《软件需求说明书》](docs/SOFTWARE_REQUIREMENTS_SPECIFICATION.md)

## 功能模块

1. 基地总览：生存指数、风险等级、设备在线数、资源状态、事件与诊断入口。
2. 设备中心：设备启停、检修、维护、新增设备、运行状态与健康度。
3. 自动化规则：阈值规则、优先级、冷却、触发次数、规则增删改停用。
4. 环境监测：温度、湿度、氧气、CO₂、土壤湿度与预设环境。
5. 资源管理：电力、水源、食物、燃料的消耗、生产、补给与预计维持时间。
6. 事件中心：环境异常、资源短缺、设备故障、七类灾害、演练和应急处置。
7. 数据统计：设备统计、事件统计、能耗记录与趋势展示。
8. 我的基地：基地设置、运行模式、仿真速度、通知开关、数据重置。
9. 诊断与日志：动态生存评估、风险原因、智能诊断、设备历史、仿真日志与操作记录。

## 运行截图

| 设备中心 | 事件中心 |
| --- | --- |
| ![设备中心](docs/screenshot-devices.jpeg) | ![事件中心](docs/screenshot-events.jpeg) |
| **数据统计** | **诊断与日志** |
| ![数据统计](docs/screenshot-statistics.jpeg) | ![诊断与日志](docs/screenshot-diagnostics.jpeg) |

## 运行演示

实际在 HarmonyOS 模拟器上运行的屏幕录像（设备端逐帧采集，时长约 2 分 43 秒）：

- [观看运行演示（MP4，约 23 MB）](docs/demo.mp4)

录像包含基地总览、设备启停、环境预设、资源补给、自动化规则创建、发起与结束应急演练、灾害注入与应急处置、数据统计、诊断与日志、仿真速度保存，以及强制结束进程重启后仿真速度仍保持 `x2.0`、事件处置状态保留。

## 期末报告

个人报告（Word，含系统架构图、业务流程图、核心代码、测试记录和运行截图）：

- [移动应用开发基础_期末大作业个人报告_姜超.docx](移动应用开发基础_期末大作业个人报告_姜超.docx)

## 核心技术

- 统一 `MockService` 数据服务：页面不直接访问数据库，通过订阅快照获取状态。
- `SimulationEngine`：纯函数领域引擎，按「活动灾害 → 环境 → 设备 → 资源 → 规则 → 事件」计算周期。
- `SimulationService`：应用内唯一调度器，3 秒周期，启动幂等，停止释放定时器。
- `HazardEngine`：七类灾害的设备/资源/环境真实影响、持续效果与应急处置。
- `MockAnalytics`：基于资源、环境、设备健康和防御能力的动态生存指数与风险判断。
- `DiagnosticsEngine`：仅基于实际设备、资源、环境、防护和规则数据生成诊断。
- `relationalStore` + Preferences：业务数据、历史、日志和设备设置本地持久化。
- 数据库版本 3：支持 v1 → v2 → v3 迁移，保留已有用户数据。

## 目录结构

```text
AppScope/                         应用级配置与版本
entry/src/main/ets/
├── common/                       主题、常量、状态色
├── components/common/            公共 ArkUI 组件
├── database/                     RDB 初始化、Schema 与迁移
├── mock/                         首次启动预置数据
├── models/                       领域模型、枚举与快照
├── pages/                        9 个页面组件
├── repositories/                 10 个关系仓储
├── services/                     仿真、灾害、诊断、分析与统一服务
├── utils/                        校验、格式化、错误与日志工具
├── entryability/                 应用入口
└── entrybackupability/           备份扩展
tests/stage6-test/                阶段三至六 Node SQLite 测试工程
docs/                             运行截图、软件需求说明书与运行演示
PROJECT_PROGRESS.md               阶段进度与架构说明
CHANGELOG.md                      版本变更记录
TEST_PLAN.md                      阶段六 A–E 测试计划
```

## 构建

hvigor 命令行不接受中文工程路径。若工程位于中文目录，需要先同步到 ASCII 路径再构建：

```powershell
robocopy "E:\移动应用" "E:\ArkSurvival" /E /XD .git .hvigor build-output node_modules oh_modules
```

然后在 ASCII 工程目录执行：

```powershell
hvigorw clean
hvigorw --mode module -p product=default -p module=entry@default -p buildMode=debug assembleHap
```

本项目实际构建使用 DevEco Studio 自带的 Node、JBR 与 hvigor，未提交本机 `local.properties`。

## 测试

测试工程位于 `tests/stage6-test`，使用 Node 内置 `node:sqlite` 模拟 `@kit.ArkData`，执行真实 SQL、事务、迁移和业务服务测试。

环境要求：Node.js 22+、npm。

```powershell
cd tests\stage6-test
npm install
npm run test:all
```

预期结果：

```text
STAGE3_TESTS_PASSED scenarios=13 checks=107
STAGE4_TESTS_PASSED scenarios=11 checks=109
STAGE5_TESTS_PASSED scenarios=8 checks=219
STAGE6_TESTS_PASSED scenarios=24 checks=134
```

详细用例、前置条件、步骤、预期结果、实际结果和待人工验证项见 `TEST_PLAN.md`。

## 构建产物与安装

本项目是 HarmonyOS 应用，安装包格式为 **HAP**，不是 Android APK。构建产物、依赖、本机配置、签名材料和签名私钥不纳入源码仓库。

0.6.0 签名 HAP 已单独生成，SHA-256 为：

```text
47cb5b9a9cb4b25de2ecfe7036450f20d90ff8417ec6d432694537c277f908b8
```

签名使用 OpenHarmony 默认发布证书，华为商用手机或模拟器可能需要在 DevEco Studio 中使用华为开发者账号重新自动签名。

## 文档

- [项目进度](PROJECT_PROGRESS.md)
- [变更日志](CHANGELOG.md)
- [阶段六测试计划](TEST_PLAN.md)
- [软件需求说明书](docs/SOFTWARE_REQUIREMENTS_SPECIFICATION.md)

## GitHub 协作

- 本项目为个人作业，全部代码、文档、测试和演示录像由本人完成，提交账号为 `gg424`。
- 主分支：`main`
- Commit 说明需描述实际修改内容，不以“更新”“修改”等空泛描述代替。
- 姓名和学号见《软件需求说明书》成员分工。

## 仓库说明

本仓库不包含：

- `local.properties` 与其他本机路径配置；
- `.hvigor`、`build`、`build-output` 等构建缓存与产物；
- `node_modules`、`oh_modules` 等依赖目录；
- 签名私钥、证书材料和本地签名脚本；
- 个人报告模板等与源码无关的本地文件。
