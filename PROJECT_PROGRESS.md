# 末日方舟 ARK SURVIVAL — 项目进度

## 一、项目基本信息

| 项目 | 内容 |
| --- | --- |
| 项目名称 | 末日方舟 ARK SURVIVAL |
| 项目定位 | 智能末日生存基地管理与自动化仿真系统 |
| 源代码目录 | `E:\移动应用` |
| 构建镜像目录 | `E:\ArkSurvival`（E 盘，ASCII 路径，仅用于 hvigor 命令行构建） |
| 旧实现备份 | `E:\ArkSurvival\backup\pre-restart-20261203` |
| 开发平台 | HarmonyOS Stage 模型 |
| 开发语言 / UI 框架 | ArkTS / ArkUI |
| 开发工具 | DevEco Studio 5.0.13.240 |
| SDK | HarmonyOS 5.0.5（API 17） |
| 构建工具 | hvigor 5.17.6；Node.js 18.20.1；JBR 17.0.12 |
| 当前版本 | 0.6.0（阶段六） |
| 数据来源 | 本地关系型数据库 `ark_survival.db` + Preferences `ark_settings` |
| 数据库版本 | 3 |
| 测试工程 | `E:\ArkSurvival\stage6-test`（不属于应用源码） |
| 测试计划 | `E:\移动应用\TEST_PLAN.md` |

## 二、路径、文档与仓库约束

1. 源码与文档的唯一维护位置为 `E:\移动应用`，工程与构建产物不放入 C 盘。
2. hvigor 5.17.6 不接受中文工程路径；命令行构建前将 ETS、资源、`AppScope` 与文档同步到 `E:\ArkSurvival`，再执行 clean build。
3. 工程已于 2026-12-03 初始化 Git 仓库并推送至 `https://github.com/gg424/effective-telegram.git`，主分支 `main`；主要提交包括 `a42e468`（应用源码）、`3dbf961`（SRS）、`b3b97df`（首版演示与截图）、`49644b4`/`a8b312a`（个人作业信息）、`404a37d`（可复现测试工程）、`d31d484`（2 分 43 秒详细演示）。构建产物、依赖、签名材料和未填写的报告模板不纳入仓库，完成后的个人报告已纳入仓库。
4. 阶段六开始前读取了 `PROJECT_PROGRESS.md`、`CHANGELOG.md` 与现有源码；`AGENTS.md`、`ARCHITECTURE.md` 仍不存在，未擅自创建。
5. 阶段一 ETS、文档、`app.json5` 与旧 HAP 保存在 `E:\ArkSurvival\backup\pre-restart-20261203`。
6. 阶段六所有文件均位于 `E:\移动应用` 或 `E:\ArkSurvival`，没有写入 C 盘。

## 三、当前架构

```text
entry/src/main/ets/
├── common/constants/
│   ├── AppConstants.ets
│   ├── AppTheme.ets
│   ├── SimulationConstants.ets
│   └── StatusPalette.ets
├── components/common/           # 13 个统一 UI 组件
├── database/
│   ├── AppDatabase.ets
│   └── DatabaseSchema.ets
├── mock/MockData.ets
├── models/                      # 设备、规则、事件、环境、资源、生存、诊断、历史、日志等模型
├── pages/
│   ├── Index.ets
│   ├── dashboard/DashboardPage.ets
│   ├── devices/DevicesPage.ets
│   ├── automation/AutomationPage.ets
│   ├── environment/EnvironmentPage.ets
│   ├── resources/ResourcesPage.ets
│   ├── events/EventsPage.ets
│   ├── statistics/StatisticsPage.ets
│   ├── diagnostics/DiagnosticsPage.ets
│   └── profile/ProfilePage.ets
├── repositories/                # 10 个仓储：设备、规则、事件、各类历史、日志、设置、设备历史
├── services/
│   ├── DiagnosticsEngine.ets
│   ├── HazardEngine.ets
│   ├── MockAnalytics.ets
│   ├── MockService.ets
│   ├── SimulationEngine.ets
│   └── SimulationService.ets
├── utils/
├── entryability/EntryAbility.ets
└── entrybackupability/EntryBackupAbility.ets
```

### 分层与数据流

- Presentation：`pages`、`components/common`；不直接访问数据库、仓储或 Mock 数据。
- Models：`models`；Persistence：`database`、`repositories`；Business service：`services`、`mock`。
- 所有页面通过 `MockService` 的订阅/快照和动作方法获取状态，不维护独立业务时钟。
- `SimulationEngine` 是无状态领域引擎，按“活动灾害 → 环境 → 设备 → 资源 → 规则 → 事件”计算周期。
- `HazardEngine` 负责七类灾害的真实影响、持续效果与应急处置。
- `DiagnosticsEngine` 只根据实际设备、资源、环境、防护和规则状态生成诊断。
- `SimulationService` 是应用内唯一调度器，3 秒周期，`start()` 幂等，`stop()` 清理定时器。
- `MockService` 负责事务持久化、内存更新、快照重建和监听通知；单个监听器异常已被隔离，不会中断全局服务。

## 四、导航设计

底部导航保留 5 个主入口：总览、设备、环境、资源、我的。自动化规则、事件中心、数据统计、诊断与日志为二级页面，通过首页快捷入口和“我的基地 → 控制模块”进入。

8 个原始模块全部接通：基地总览、设备中心、自动化规则、环境监测、资源管理、事件中心、数据统计、我的基地；诊断与日志作为阶段五新增的二级模块。`Index.ets` 统一管理 `Tabs` 与二级页面 `Stack`。

## 五、阶段计划

| 阶段 | 内容 | 状态 |
| --- | --- | --- |
| 1 | 工程基础与数据模型 | 已完成 |
| 2 | UI 页面与交互 | 已完成 |
| 3 | 数据库与持久化 | 已完成并验收通过 |
| 4 | 核心业务逻辑 | 已完成 |
| 5 | 灾害事件与高级功能 | 已完成 |
| 6 | 全系统集成与测试 | 已完成，待用户确认 |
| 后续 | 按用户逐阶段指令执行 | 未开始 |

## 六、阶段六完成内容

### 1. 集成审计结果

| 检查项 | 结果 |
| --- | --- |
| 八个模块全部接通 | 静态审计通过：`Index.ets` 引用 9 个页面组件，5 个主入口 + 4 个二级入口；8 个原始模块全部可达。UI 点击流程待人工验证。 |
| 页面读取统一数据源 | 9 个页面均引用 `MockService`；未发现页面直接引用 RDB、仓储或 `MockData`。 |
| 设备开关影响资源消耗 | 自动化测试通过：关闭照明后能耗下降，电力余量更高。 |
| 设备运行影响环境 | 自动化测试通过：空气循环运行时氧气更高、CO₂ 更低。 |
| 自动化规则触发设备动作 | 自动化测试通过：低氧环境触发空气循环启动，触发次数持久化。 |
| 灾害真实影响设备与环境 | 自动化测试通过：空气循环故障、净水故障真实造成设备停机、环境/资源变化与生存指数下降。 |
| 生存指数动态变化 | 自动化测试通过：灾害降低指数，应急处置恢复指数；严重低氧触发 35 分上限。 |
| 运行模式改变资源消耗 | 自动化测试通过：ECO 耗电最低，EMERGENCY 耗电最高；燃料消耗同向变化。 |
| 数据正确持久化 | Node SQLite 自动化通过：设备、规则、事件、设置、周期、历史、日志重启恢复；HarmonyOS 运行时待人工验证。 |
| 页面切换不重复启动仿真 | 代码审计与 A09 通过：`SimulationService.start()` 幂等，`Tabs` 切换不调用启动；UI 实机待验证。 |
| 页面销毁不导致全局异常 | 所有页面 `aboutToDisappear` 取消订阅；监听器异常已隔离；根页面销毁增加竞态保护；UI 实机待验证。 |
| 无重复规则/事件/日志 | 自动化测试通过：重复规则、重复演练、重复活动灾害均被拒绝；环境/资源/设备事件按类型去重；同一周期无重复仿真日志。 |
| 内存/定时器/订阅释放 | 定时器仅存在于 `SimulationService`，停止时清理；监听器可重复订阅去重、取消后不再通知；长时间内存曲线待人工验证。 |

### 2. 本阶段修复

- **重复规则**：新增/修改规则时，拒绝同名规则或“指标 + 比较符 + 阈值 + 目标设备 + 动作”完全相同的规则；修改规则时排除自身。
- **重复演练**：已有活动演练时拒绝再次发起，避免重复事件。
- **监听器隔离**：`MockService.rebuild()` 复制监听器列表并逐个捕获异常，单个页面监听器抛错不再中断全局通知或业务操作。
- **根页面生命周期竞态**：`Index` 增加 `pageActive` 标记；页面销毁后即使数据库初始化 Promise 晚到，也不会重新启动仿真。
- **窗口销毁清理**：`EntryAbility.onWindowStageDestroy()` 停止统一调度，补充 `onDestroy()` 之外的释放路径。
- **版本与文案**：版本更新为 0.6.0，我的基地页面显示 `v0.6.0` / `阶段六`。
- 本阶段未新增业务功能，只做稳定性修复和集成测试。

### 3. 自动化测试

测试工程：`E:\ArkSurvival\stage6-test`。复制实际应用源码，使用 TypeScript 5.4.5 编译，使用 Node 内置 `node:sqlite` 实现 `@kit.ArkData` 测试适配器，执行真实 SQL、事务、迁移和业务服务。

| 测试集 | 结果 |
| --- | --- |
| 阶段六 A–E | `STAGE6_TESTS_PASSED scenarios=24 checks=134` |
| 阶段三回归 | `STAGE3_TESTS_PASSED scenarios=13 checks=107` |
| 阶段四回归 | `STAGE4_TESTS_PASSED scenarios=11 checks=109` |
| 阶段五回归 | `STAGE5_TESTS_PASSED scenarios=8 checks=219` |

阶段六 24 个场景：

- A01 首次启动统一数据与诊断
- A02 设备开关影响电力消耗
- A03 设备运行影响环境
- A04 自动化规则触发设备动作
- A05 灾害影响设备/环境/生存指数，事件与日志去重
- A06 灾害应急处置与恢复
- A07 运行模式改变资源消耗
- A08 全量重启恢复
- A09 统一调度启动/停止释放
- B01 资源补给容量边界
- B02 重复灾害拒绝
- B03 生存指数降级上限
- B04 零条数查询
- C01 重复规则/同名规则/重复更新拒绝
- C02 重复演练拒绝
- C03 监听器异常隔离、订阅去重与释放
- C04 并发周期重入拒绝
- C05 灾害目标缺失安全失败
- D01 重复初始化不重复写入
- D02 用户重置恢复默认数据
- E01 低氧 → 规则 → 设备 → 环境改善
- E02 设备开关 → 能耗记录 → 资源状态
- E03 灾害 → 设备 → 诊断 → 生存指数 → 处置
- E04 灾害与处置写入日志和设备历史

完整测试步骤、预期结果和实际结果见 `TEST_PLAN.md`。

### 4. 构建与产物

- 构建方式：源码、资源与 `AppScope` 同步到 `E:\ArkSurvival`，执行 clean + `assembleHap`，debug 模式。
- 最终构建：`BUILD SUCCESSFUL in 13 s 83 ms`。
- `CompileArkTS`：6 s 984 ms；`CompileResource`：218 ms；`PackageHap`：343 ms。
- 未签名产物：`E:\移动应用\build-output\entry-default-unsigned-0.6.0.hap`，1,884,151 字节。
- 未签名 SHA-256：`4955eadde4a9cd1118ef3bc140feab0d463138deab02f44a83206b3f840da0da`。
- 签名产物：`E:\移动应用\build-output\entry-default-signed-0.6.0.hap`，1,934,009 字节。
- 签名 SHA-256：`47cb5b9a9cb4b25de2ecfe7036450f20d90ff8417ec6d432694537c277f908b8`。
- `hap-sign-tool verify-app`：`verify-app success`；摘要校验 `true`；证书链为 OpenHarmony Application Release → Application CA → Application Root CA。
- `pack.info` 校验：`com.ark.survival`、`0.6.0`、`1000005`、API 17。
- 签名使用 OpenHarmony 默认发布证书，华为商用设备或模拟器可能不信任；真机安装建议使用 DevEco Studio 自动签名。

### 5. 静态检查

- 活动源码未发现 `any`、`@ts-ignore`、`@ts-nocheck`、`as unknown as`。
- 页面未直接访问数据库、仓储或 `MockData`；9 个页面均通过 `MockService` 读取统一快照。
- 9 个非 Index 页面均有订阅与取消订阅。
- `setInterval` / `clearInterval` 仅存在于 `SimulationService.ets`。
- `Index.ets` 引用并渲染 9 个页面组件；5 个主入口 + 4 个二级入口。
- 活动源码未发现 `console.` 调试输出。
- `entry/src/main/ets` 与 `E:\ArkSurvival\entry\src\main\ets` 的 `diff -r` 无差异；`AppScope` 与镜像一致。

### 6. 待人工验证

- 真机/模拟器上的页面切换、二级页面返回、页面销毁和前后台切换。
- HarmonyOS RDB、Preferences、进程重启恢复，当前 `hdc list targets` 返回 `[Empty]`。
- UI 表单边界提示、按钮禁用态、滚动和布局。
- 长时间运行的内存、订阅与定时器稳定性；当前只验证逻辑释放，未做内存分析器采样。

## 七、阶段六文件变更

### 新增文件

- `TEST_PLAN.md`：阶段六 A–E 测试计划、用例与实际结果。
- `E:\ArkSurvival\stage6-test`：阶段六测试工程（应用源码副本 + Node SQLite 假 SDK + 阶段三至六测试）。

### 修改文件

- `entry/src/main/ets/services/MockService.ets`：拒绝重复规则/同名规则；拒绝重复活动演练；监听器通知隔离与列表快照。
- `entry/src/main/ets/pages/Index.ets`：新增 `pageActive`，防止页面销毁后异步初始化重新启动仿真。
- `entry/src/main/ets/entryability/EntryAbility.ets`：`onWindowStageDestroy` 停止统一调度。
- `entry/src/main/ets/pages/profile/ProfilePage.ets`：版本与阶段文案更新为 0.6.0 / 阶段六。
- `AppScope/app.json5`：版本更新为 0.6.0，`versionCode` 更新为 1000005。
- `PROJECT_PROGRESS.md`、`CHANGELOG.md`：更新阶段六记录。

### 删除文件

- 无。

## 八、阶段一至五概要

- 阶段一：建立 Stage 工程、ArkTS 数据模型、校验/格式化工具、暗色控制台设计系统、8 模块导航骨架与 Mock 数据。
- 阶段二：完成 8 个 ArkUI 页面与可操作交互，统一卡片、按钮、状态色与异常/空/加载反馈；底部导航调整为 5 个主入口，其他模块使用二级页面。
- 阶段三：使用实际 `relationalStore` 与 Preferences API 完成数据库初始化、7 张业务表、8 个仓储、首次初始化、重复启动保护、重启恢复、事务失败处理与版本保护。
- 阶段四：实现纯函数仿真引擎、统一调度器、设备/环境/资源联动、自动化规则执行、运行模式、能耗记录、自动事件与数据库 v2。
- 阶段五：七类灾害真实影响、应急处置、动态生存指数、风险判断、智能诊断、设备历史、仿真日志/操作记录分离与数据库 v3。
- 更早细节保留在 `CHANGELOG.md`。

## 九、当前遗留问题

1. 已在华为 HarmonyOS 模拟器（HDC `127.0.0.1:5555`）安装并启动 0.6.0 签名 HAP，完成设备启停、环境预设、资源补给、事件中心、规则启停、统计/诊断、设置保存与重启恢复的冒烟验证；长时间运行稳定性仍需观察。
2. Node SQLite 测试验证 SQL 与业务逻辑，不能替代 HarmonyOS RDB 运行时验证。
3. 灾害目前由事件页手动触发；仿真周期不会随机生成新的灾害事件。
4. 数据统计页七日趋势仍是展示用模拟曲线，不是历史表聚合结果；生存指数已实时实算。
5. 设备历史、环境/资源/能耗历史与操作日志暂无容量或时间淘汰策略，长期使用会持续增长。
6. 重启后资源流量为瞬时空值，预计维持时间需下一周期恢复。
7. 自动化规则指标仅覆盖环境与资源，动作仅支持开关，不会直接响应灾害事件。
8. 紧急模式只改变功耗/生产/消耗/环境倍率，尚未改变事件阈值。
9. 数据库与 Preferences 是两个存储，重置时先提交数据库再保存设置，跨存储操作不是原子事务。
10. 0.6.0 签名使用 OpenHarmony 默认发布证书，华为商用设备或模拟器可能不信任；真机安装建议使用 DevEco Studio 自动签名。
11. `AGENTS.md` 与 `ARCHITECTURE.md` 仍不存在；构建产物、签名材料、依赖和未填写的报告模板未纳入仓库，完成后的个人报告已纳入仓库。
12. 中文源码路径与 ASCII 构建镜像仍需手动同步。

## 十、当前状态

阶段六功能已完成。0.6.0 签名 HAP 已在华为 HarmonyOS 模拟器安装运行；运行截图、2 分 43 秒实际运行演示录像、详细个人报告和《软件需求说明书》已加入仓库。本项目为个人作业，成员表已填写，交付材料已齐备。

## 十一、交付材料

- 《软件需求说明书》：`docs/SOFTWARE_REQUIREMENTS_SPECIFICATION.md`
- 实际运行演示：`docs/demo.mp4`（2 分 43 秒，设备端逐帧采集，含规则创建、演练、灾害处置与重启恢复）
- 期末个人报告：`移动应用开发基础_期末大作业个人报告_姜超.docx`（Word，25 页，含架构图、流程图、核心代码、测试记录与运行截图）
- 运行截图：`docs/screenshot-dashboard.jpeg`、`screenshot-devices.jpeg`、`screenshot-events.jpeg`、`screenshot-statistics.jpeg`、`screenshot-diagnostics.jpeg`
- 可复现测试工程：`tests/stage6-test`
- GitHub 仓库：https://github.com/gg424/effective-telegram
