# CHANGELOG

## [Unreleased] - 2026-12-03

交付材料与文档补全：新增《软件需求说明书》、实际运行截图和运行演示录像，补充 GitHub 协作、仓库说明与模拟器验证记录。

### Added

- 新增 `docs/SOFTWARE_REQUIREMENTS_SPECIFICATION.md`：功能模块、整体架构、成员分工、模块接口、核心数据结构和 RDB/Preferences 存储方式。
- 新增 `docs/demo.mp4`：华为 HarmonyOS 模拟器实际运行演示，时长 2 分 43 秒，包含自动化规则创建、应急演练、灾害注入与应急处置、统计/诊断、x2.0 保存和重启恢复；设备端逐帧采集后编码为 H.264。
- 新增 `移动应用开发基础_期末大作业个人报告_姜超.docx`：按课程个人报告模板完成封面、项目信息、架构/流程/运行插图、数据与接口表、核心代码、Git 提交记录、测试结果和个人总结。
- 新增 `docs/screenshot-devices.jpeg`、`screenshot-events.jpeg`、`screenshot-statistics.jpeg`、`screenshot-diagnostics.jpeg`。
- 新增 `tests/stage6-test` 可复现测试工程及运行说明。
- README 增加运行截图、运行演示、软件需求说明书、GitHub 协作和仓库说明。

### Verified

- 华为 HarmonyOS 模拟器（HDC `127.0.0.1:5555`）安装并启动 0.6.0 签名 HAP。
- 演示中完成设备启停、环境预设、资源补给、事件中心、自动化规则启停、数据统计、诊断与日志、仿真速度保存。
- 结束应用进程并重启后，我的基地仍显示 `仿真 x2.0`，验证 Preferences 设置持久化；事件中心中主发电机故障与应急演练均显示已处理。
- 报告经 Word 重新分页并导出 PDF 检查：25 页，目录、页码、表格、插图和代码块均正常。
- GitHub 仓库 `main` 已推送初始提交和文档提交。

### Known Issues

- 本项目为个人作业，提交账号为 `gg424`；成员表已按个人作业填写。
- 演示录像为设备端逐帧采集合成（约 5.8 fps 编码，2 分 43 秒），已剪除采集过程中的短暂黑帧，不是系统级高帧率录屏。
- 《软件需求说明书》按当前实现整理，编写日期为 2026-12-03。

## [0.6.0] - 2026-12-03

阶段六：全系统集成与测试。审计 13 项完整性/稳定性要求，修复重复规则、重复演练、监听器异常与页面销毁竞态，完成 A–E 分类测试和阶段三至五回归。

### Added

- 新增 `TEST_PLAN.md`：A 正常、B 边界、C 异常、D 持久化、E 跨模块联动测试计划；每项包含编号、前置条件、操作步骤、预期结果、实际结果和通过状态。
- 新增阶段六测试工程 `E:\ArkSurvival\stage6-test`：24 个阶段六场景、134 项断言，并保留阶段三/四/五回归。
- 新增监听器通知隔离：单个页面监听器抛错不会中断全局快照通知或其他监听器。
- 新增重复规则校验：拒绝同名规则，或“指标 + 比较符 + 阈值 + 目标设备 + 动作”完全相同的规则；修改时排除自身。
- 新增重复演练保护：已有活动演练时拒绝再次发起。
- 新增根页面销毁竞态保护：`Index.pageActive` 防止页面销毁后晚到的数据库初始化重新启动仿真。
- 新增 `EntryAbility.onWindowStageDestroy()` 停止统一调度，补充窗口销毁清理路径。

### Changed

- 仿真调度启动/停止、页面订阅/取消订阅、统一数据源与模块路由完成全量审计。
- `MockService.rebuild()` 使用监听器列表快照并逐个捕获异常，避免页面生命周期异常影响业务操作。
- 我的基地版本与阶段文案更新为 `v0.6.0` / `阶段六`。
- `AppScope/app.json5` 版本更新为 0.6.0，versionCode 1000005。
- 本阶段未新增业务功能，仅做稳定性修复、集成测试和文档更新。

### Verified

- 最终 clean build：`BUILD SUCCESSFUL in 13 s 83 ms`。
- `CompileArkTS` 6 s 984 ms、`CompileResource` 218 ms、`PackageHap` 343 ms。
- 未签名产物：`E:\移动应用\build-output\entry-default-unsigned-0.6.0.hap`，1,884,151 字节。
- 未签名 SHA-256：`4955eadde4a9cd1118ef3bc140feab0d463138deab02f44a83206b3f840da0da`。
- 签名产物：`E:\移动应用\build-output\entry-default-signed-0.6.0.hap`，1,934,009 字节。
- 签名 SHA-256：`47cb5b9a9cb4b25de2ecfe7036450f20d90ff8417ec6d432694537c277f908b8`。
- `hap-sign-tool verify-app`：`verify-app success`；摘要校验 `true`；证书链为 OpenHarmony Application Release → Application CA → Application Root CA。
- `pack.info` 校验：`com.ark.survival`、`0.6.0`、`1000005`、API 17。
- 阶段六 A–E：`STAGE6_TESTS_PASSED scenarios=24 checks=134`。
- 阶段三回归：`STAGE3_TESTS_PASSED scenarios=13 checks=107`。
- 阶段四回归：`STAGE4_TESTS_PASSED scenarios=11 checks=109`。
- 阶段五回归：`STAGE5_TESTS_PASSED scenarios=8 checks=219`。
- 静态审计：8 个原始模块 + 诊断与日志二级模块全部接通；9 个页面统一通过 `MockService` 读取数据；页面无直接数据库/仓储/MockData 引用；定时器仅存在于 `SimulationService`；9 个非 Index 页面均有订阅与取消订阅。
- 活动源码未发现 `any`、`@ts-ignore`、`@ts-nocheck`、`as unknown as`。
- 源码与 ASCII 构建镜像 `diff -r` 一致。

### Known Issues

- 阶段六完成时未在真机或模拟器运行 UI、HarmonyOS RDB/Preferences、前后台调度和页面切换；后续已在华为模拟器完成安装与冒烟验证，见 Unreleased。
- 测试使用 Node SQLite 适配器执行实际 SQL，不等同于 HarmonyOS 运行时数据库验证。
- 页面切换/销毁、UI 表单边界和长时间内存稳定性标记为待人工验证。
- 灾害目前由事件页手动触发，仿真不会随机生成新灾害。
- 数据统计页七日趋势仍是展示用模拟曲线；生存指数已实时实算。
- 设备历史、环境/资源/能耗历史与操作日志暂无容量或时间淘汰策略。
- 0.6.0 签名使用 OpenHarmony 默认发布证书，华为商用设备或模拟器可能不信任；真机安装建议使用 DevEco Studio 自动签名。
- 阶段六完成时 `AGENTS.md`、`ARCHITECTURE.md` 不存在，工程不是 Git 仓库；后续已初始化并推送至 GitHub，见 Unreleased。
- 中文源码路径仍需同步到 E 盘 ASCII 镜像构建。

## [0.5.0] - 2026-12-03

阶段五：灾害事件与高级功能。七类灾害接入真实设备/资源/环境状态，新增动态生存指数、生存风险判断、智能故障诊断、设备运行历史、仿真日志与关键操作记录。

### Added

- 新增七类灾害：主发电机故障、净水系统故障、空气循环故障、水管泄漏、温控失效、能源危机、外部冲击。
- 新增 `HazardEngine`：灾害触发造成真实设备故障、资源损失与环境变化；活动灾害按周期持续影响；应急处置执行真实修复并生成处置说明。
- 新增灾害注入 UI 与“应急处置”入口；同一活动灾害拒绝重复触发；基地缺少目标设备时返回明确错误。
- 新增 `SurvivalAssessment` 与动态生存指数：资源 35%、环境 25%、设备 25%、防护 15%，叠加活动事件扣分与八类严重异常降级上限。
- 新增生存风险判断：低风险、需要关注、高风险、极高风险，风险原因来自活动事件、低资源、维持时间、环境越界与降级条件。
- 新增 `DiagnosticsEngine` 与 `DiagnosisItem`：设备故障、健康临界、离线、低资源、即将耗尽、环境异常、活动灾害与规则目标故障诊断，全部基于实际证据。
- 新增 `DeviceHistoryRecord`、`DeviceHistoryRepository` 与 `device_history` 表：记录设备状态、健康度、故障码、运行时长、变更原因与时间。
- 新增设备历史基线、周期变化记录与手动操作记录；支持按设备查询最近历史。
- 新增 `LogSource`：仿真日志与关键操作记录来源分离，分别查询与展示。
- 新增诊断与日志页面：生存指数、风险原因、智能诊断、设备历史、仿真日志与操作记录。
- 新增总览动态风险卡、四项生存分项、降级原因与诊断快捷入口。
- 新增阶段五测试工程 `E:\ArkSurvival\stage5-test`：8 个场景、219 项断言；阶段三/四回归保持通过。

### Changed

- `SimulationEngine` 在每个周期开始先应用活动灾害影响，再执行环境、设备、资源、规则与事件检查。
- 设备故障类灾害存在活动事件时，不再生成重复的通用设备故障事件；外部冲击不会在一开始被自动关闭，必须真实处置。
- `MockAnalytics` 的生存指数由固定演示值改为基于资源、环境、设备健康与防御状态实算，并输出基础分、事件扣分、降级上限与原因。
- `MockService` 接入灾害触发/处置、真实设备检修、设备历史、日志来源、诊断与生存指数快照；灾害触发与处置使用事务，失败回滚。
- 事件处理按类型分流：灾害执行应急处置；设备故障真实检修；环境异常需环境恢复；资源短缺需先补充资源；演练只结束演练。
- `DisasterEvent` 增加 `resolution`，`OperationLog` 增加 `source`；事件页展示处置说明。
- `DashboardSummary` 增加风险等级、风险标签与风险原因；`MockSnapshot` 增加生存评估与诊断列表。
- `DatabaseSchema` 版本升到 3：新增 `events.resolution`、`operation_logs.source`、`device_history` 表与索引，保留已有数据。
- `AppScope/app.json5` 版本更新为 0.5.0，versionCode 1000004。
- 我的基地新增诊断与日志入口，版本与阶段文案更新为 0.5.0 / 阶段五。

### Verified

- 最终 clean build：`BUILD SUCCESSFUL in 21 s 847 ms`。
- `CompileArkTS` 12 s 960 ms、`CompileResource` 254 ms、`PackageHap` 366 ms。
- 未签名产物：`E:\移动应用\build-output\entry-default-unsigned-0.5.0.hap`，1,880,222 字节。
- SHA-256：`027f1f099dc06b042b373abdf8591bee0bb250a9ee81d05185921ace81b0183b`。
- `pack.info` 校验：`com.ark.survival`、`0.5.0`、`1000004`、API 17。
- 阶段五测试通过：`STAGE5_TESTS_PASSED scenarios=8 checks=219`。
- 阶段四回归通过：`STAGE4_TESTS_PASSED scenarios=11 checks=109`。
- 阶段三回归通过：`STAGE3_TESTS_PASSED scenarios=13 checks=107`。
- v2 → v3 迁移、七类灾害真实影响与恢复、活动灾害逐周期影响、生存指数降级、诊断证据、服务联动、日志来源分离与重启恢复均有断言覆盖。
- 活动源码未发现 `any`、`@ts-ignore`、`@ts-nocheck`、`as unknown as`。
- 源码与 ASCII 构建镜像 `diff -r` 一致；定时器仅位于 `SimulationService`。

### Known Issues

- 未在真机或模拟器运行 UI、HarmonyOS RDB/Preferences、灾害操作与前后台调度；SDK `hdc list targets` 返回 `[Empty]`。
- 测试使用 Node SQLite 适配器执行真实 SQL，不等同于 HarmonyOS 运行时验证。
- 灾害目前由事件页手动触发；仿真周期不会随机生成新的灾害事件。
- 数据统计页七日趋势仍为展示用模拟曲线，不是历史表聚合结果；生存指数已改为实时实算。
- 设备历史、环境/资源/能耗历史与操作日志暂无容量/时间淘汰策略。
- 重启后资源流量为瞬时空值，预计维持时间需下一周期恢复。
- 规则指标仅覆盖环境与资源，动作仅支持开关，不会直接响应灾害事件；紧急模式暂不改变事件阈值。
- 阶段五 HAP 未签名；阶段一签名 HAP 仍为 0.1.0，不能混用。
- `AGENTS.md`、`ARCHITECTURE.md` 不存在；工程不是 Git 仓库。
- 中文源码路径仍需同步到 E 盘 ASCII 镜像构建。

## [0.4.0] - 2026-12-03

阶段四：核心业务逻辑。统一仿真调度、设备/环境/资源联动、自动化规则执行、运行模式、能耗记录与自动事件全部接入持久化。

### Added

- 新增 `SimulationEngine`：纯函数领域引擎，按“环境 → 设备 → 资源 → 规则 → 事件”顺序计算每个周期，不访问数据库、不启动定时器。
- 新增 `SimulationService`：应用内唯一仿真调度器，3 秒周期、启动幂等、周期重入锁、手动推进、暂停清理与错误状态。
- 新增 `SimulationConstants`：仿真周期、设备健康/供能阈值、磨损恢复速率、低资源阈值、运行模式倍率与资源产耗速率。
- 新增 `EnergyRecord`、`ResourceFlow`、`SimulationStatus`、`SimulationStep` 模型。
- 新增 `EnergyRecordRepository` 与数据库 v2 `energy_records` 表（发电、耗电、净值、电池余量、记录时间及索引）。
- 新增设备健康磨损、低健康故障、离线/恢复供电、燃料停机、故障检修与预防性维护。
- 新增环境动态变化、设备环境影响、阈值判断与环境异常事件。
- 新增资源生产/消耗/非负钳制、净速率、预计维持时间、低资源预警与短缺事件。
- 新增自动化规则执行引擎：优先级、比较运算符、冷却时间、防重复触发、目标故障/缺失/资源不足跳过、触发统计。
- 新增运行模式倍率：节能 ECO、正常 NORMAL、紧急 EMERGENCY。
- 新增系统事件自动创建、去重、级别更新与条件恢复自动关闭。
- 新增仿真周期/累计小时元数据、最近能耗与重启恢复。
- 新增阶段四测试工程 `E:\ArkSurvival\stage4-test`：11 个场景、109 项断言；阶段三回归 13 个场景、107 项断言。

### Changed

- `MockService` 的刷新由“演示数据变化”改为执行一个完整仿真周期，并在事务中持久化设备、规则、事件、历史、能耗、日志与元数据。
- `MockSnapshot` 统一提供资源流量、最近能耗与仿真状态；页面不再维护冲突的业务状态。
- 总览、环境、资源、统计、我的基地接入仿真状态、净速率、维持时间、能耗记录与推进周期操作。
- 设备页接入离线提示与检修入口；自动化页接入规则编辑与冷却时间输入；事件页区分系统自动事件与用户事件。
- `EntryAbility` 与 `Index` 在前后台、启动成功/失败和页面销毁时启停统一调度。
- `DatabaseSchema` 版本升到 2，增加 v1 → v2 迁移，保留已有用户数据。
- `AppScope/app.json5` 版本更新为 0.4.0，versionCode 1000003。

### Verified

- 最终 clean build：`BUILD SUCCESSFUL in 11 s 981 ms`。
- `CompileArkTS` 6 s 82 ms、`CompileResource` 229 ms、`PackageHap` 349 ms。
- 未签名产物：`E:\移动应用\build-output\entry-default-unsigned-0.4.0.hap`，1,562,924 字节。
- SHA-256：`46b17d5d2fc0d8d9a247e38771ed96524dcd4fafaff417fc4e6f34614c7c271b`。
- `pack.info` 校验：`com.ark.survival`、`0.4.0`、`1000003`、API 17。
- 阶段四测试通过：`STAGE4_TESTS_PASSED scenarios=11 checks=109`。
- 阶段三回归通过：`STAGE3_TESTS_PASSED scenarios=13 checks=107`。
- v1 → v2 迁移、首周期能耗、重启恢复、运行模式、环境/设备联动、资源钳制、事件自动关闭、规则引擎、5 周期持久化与统一调度均有断言覆盖。
- 活动源码未发现 `any`、`@ts-ignore`、`@ts-nocheck`、`as unknown`。
- 源码与 ASCII 构建镜像 `diff -r` 一致；页面源码仅 `SimulationService` 含定时器。

### Known Issues

- 未在真机或模拟器运行 UI、HarmonyOS RDB/Preferences 与前后台调度；SDK `hdc list targets` 返回 `[Empty]`。
- 测试使用 Node SQLite 适配器执行真实 SQL，不等同于 HarmonyOS 运行时验证。
- 重启后资源流量为瞬时空值，预计维持时间需下一周期恢复。
- 历史与日志表暂无容量/时间淘汰策略。
- 规则指标仅覆盖环境与资源，动作仅支持开关；紧急模式暂不改变事件阈值。
- 阶段四 HAP 未签名；阶段一签名 HAP 仍为 0.1.0，不能混用。
- `AGENTS.md`、`ARCHITECTURE.md` 不存在；工程不是 Git 仓库。
- 中文源码路径仍需同步到 E 盘 ASCII 镜像构建。

## [0.3.0] - 2026-12-03

阶段三：数据库与持久化。设备、规则、事件、环境历史、资源历史、操作日志与基地设置全部落盘，启动时恢复。

### Added

- 新增 `AppDatabase` 与 `DatabaseSchema`：实际使用 `relationalStore.getRdbStore`、`SecurityLevel.S1`、`executeSql`、事务、`version` 与迁移数组。
- 新增 7 张表：`ark_meta`、`devices`、`automation_rules`、`events`、`environment_history`、`resource_history`、`operation_logs`，并建立时间/优先级索引。
- 新增 7 个关系仓储与 `SettingsRepository`：覆盖新增、查询、修改、删除、计数。
- 新增 `EnvironmentHistoryRecord`、`ResourceHistoryRecord`、`OperationLog`、`EnumCodec`、`ErrorUtils`。
- 新增 `ErrorState` 启动失败组件；`Index` 增加数据库加载、失败与重试流程。
- 新增首次启动默认数据初始化、`seed_completed` 标记、重复启动补齐历史/设置。
- 新增数据库版本保护：磁盘版本高于应用支持版本时停止写入，不删库。
- 新增持久化测试工程 `E:\ArkSurvival\stage3-test`：13 个场景、107 项断言，使用 Node SQLite 执行真实 SQL。

### Changed

- `MockService` 从内存单例重写为 RDB/Preferences 驱动的异步服务，保留原类名和页面调用方式。
- 所有业务写操作改为“先写数据库，成功后再更新内存”；失败返回 `ActionResult` 且不改变已有数据。
- 环境与资源当前值改为从最新历史记录恢复；刷新、补给、环境预设均追加历史。
- 基地名称、运行模式、仿真速度、自动化与通知开关改由 `ark_settings` Preferences 保存。
- `EntryAbility` 设置应用上下文并提前触发初始化；8 个页面改用 Promise 结果更新反馈。
- 重置改为仅由用户主动触发，并在事务中清空/重建；事务开启或回滚失败均受控处理。
- 顶栏状态由 Mock 改为“本地持久化”。
- `AppScope/app.json5` 版本更新为 0.3.0，versionCode 1000002。

### Verified

- 最终 clean build：`BUILD SUCCESSFUL in 11 s 641 ms`。
- `CompileArkTS` 5 s 713 ms、`CompileResource` 230 ms、`PackageHap` 354 ms。
- 未签名产物：`E:\移动应用\build-output\entry-default-unsigned-0.3.0.hap`，1,361,523 字节。
- `pack.info` 校验：`com.ark.survival`、`0.3.0`、`1000002`、API 17。
- 持久化测试通过：`STAGE3_TESTS_PASSED scenarios=13 checks=107`。
- SQLite 建表校验通过：`SQLITE_SCHEMA_OK`，7 张业务表及索引可创建。
- 源码与 ASCII 构建镜像 `diff -r` 一致，输出 `SOURCE_MIRROR_MATCH`。
- 活动源码未发现 `any`、`@ts-ignore`、`@ts-nocheck`、`as unknown`。

### Known Issues

- 未在真机或模拟器运行 UI 和 HarmonyOS RDB/Preferences；`hdc list targets` 返回 `[Empty]`。
- 持久化测试使用 Node SQLite 适配器执行实际 SQL，不等同于 HarmonyOS 运行时验证。
- 数据库与 Preferences 跨存储重置不是原子事务；设置保存失败只记录警告。
- 历史与日志表暂无容量/时间淘汰策略。
- 自动化规则仅持久化配置，尚未实现触发执行引擎。
- 阶段三 HAP 未签名；阶段一签名 HAP 仍为 0.1.0，不能混用。
- `AGENTS.md`、`ARCHITECTURE.md` 不存在；工程不是 Git 仓库。
- 中文源码路径仍需同步到 E 盘 ASCII 镜像构建。

## [0.2.0] - 2026-12-03

阶段二：UI 页面与交互。8 个模块页面全部实现，使用本地 Mock 服务驱动可操作交互。

### Added

- 完成 8 个 ArkUI 页面：基地总览、设备中心、自动化规则、环境监测、资源管理、事件中心、数据统计、我的基地。
- 新增 `MockService` 单例与监听器机制：设备启停/检修/新增、规则启停/新增/删除、事件处理/演练、资源补给/补满、环境预设、基地配置保存、自动化/通知开关、数据重置。
- 新增 `MockAnalytics`：生存指数、生存等级、资源状态、设备统计、环境评分、七日趋势。
- 新增模型 `DashboardSummary`、`ResourceStatus`、`DashboardAlert`、`StatisticsSummary`、`TrendPoint`、`MockSnapshot`、`ActionResult`、`AddDeviceInput`、`AddRuleInput`。
- 新增 `StatusPalette` 统一状态配色。
- 新增 10 个公共 UI 组件：`SectionHeader`、`StatTile`、`ActionTile`、`StatusPill`、`ProgressBar`、`SelectorChip`、`SettingsRow`、`EmptyState`、`LoadingState`、`FeedbackBanner`。
- 新增环境异常、设备故障、低资源、活动事件等异常态展示。
- 新增加载反馈、筛选空状态、操作结果提示、两步删除/重置确认。
- 新增四类环境预设（标准、高温、低氧、高湿）与四类资源补给操作。
- 新增“发起应急演练”事件类型与交互。

### Changed

- 底部导航由 8 个标签改为 5 个主入口（总览、设备、环境、资源、我的）；自动化、事件、统计改为二级页面，通过首页快捷入口和“我的基地”进入。
- `Index` 使用 `Stack` 覆盖二级页面，并提供统一返回栏。
- 扩展 `AppTheme` 软背景色和主色描边；`AppCard` 支持 `contentPadding`、`elevated`；`PageHeader` 支持右侧操作。
- `Formatter` 新增事件类型/状态、比较条件、规则动作、相对时间格式化。
- `Enums` 新增 `SurvivalLevel`、`EnvironmentPreset`、`EventType.DRILL`。
- Mock 供暖装置调整为故障初始态（健康 72、故障码 `E-04 点火器异常`），用于展示检修交互。
- `AppScope/app.json5` 版本更新为 0.2.0，versionCode 1000001。

### Removed

- 移除不再引用的 `components/common/ModulePlaceholder.ets`；删除前备份到 `E:\ArkSurvival\backup\stage2-legacy\ModulePlaceholder.ets`。

### Verified

- 最终 clean build：`BUILD SUCCESSFUL in 11 s 41 ms`。
- ArkTS 编译、资源编译、HAP 打包全部通过。
- 未签名产物：`E:\移动应用\build-output\entry-default-unsigned-0.2.0.hap`，1,187,944 字节。
- `pack.info` 校验：`com.ark.survival`、`0.2.0`、`1000001`、API 17。
- 源码与 ASCII 构建镜像 `diff -r` 一致，输出 `SOURCE_MIRROR_MATCH`。
- 活动源码未发现 `any`、`@ts-ignore`、`@ts-nocheck`、`as unknown`。
- 独立服务层冒烟测试通过：`SERVICE_SMOKE_TESTS_PASSED`，覆盖设备、规则、资源、环境、事件、配置与重置。

### Known Issues

- 未在真机或模拟器运行 UI：当前 `hdc list targets` 为空，页面实际布局与点击响应尚未实机验证。
- 未执行 DevEco Previewer 截图或 UI 自动化测试。
- 数据仅保存在内存 Mock 服务中，应用重启后恢复初始数据。
- 七日趋势和环境刷新为展示用 Mock 逻辑，不是真实仿真。
- 阶段二 HAP 未签名；阶段一签名 HAP 仍为 0.1.0，不能混用。
- `AGENTS.md`、`ARCHITECTURE.md` 不存在；工程不是 Git 仓库。
- 中文源码路径仍需同步到 E 盘 ASCII 镜像构建。

## [0.1.0] - 2026-12-03

重启后的阶段一版本。此版本覆盖此前阶段二/三的实验实现；旧实现已完整备份到 `E:\ArkSurvival\backup\pre-restart-20261203`。

### Added

- 新增统一业务常量 `AppConstants` 与 `AppLimits`：应用信息、名称长度、仿真速度范围，以及温度、湿度、氧气、二氧化碳、土壤湿度、电力、水、食物、燃料的合法范围。
- 新增统一输入校验 `Validator` 与 `ValidationResult`：必填文本、长度、数值范围、设备名称、基地名称、仿真速度、指标阈值校验。
- 新增统一格式化 `Formatter`：数字、百分比、资源容量、环境单位、指标标签、设备类型/状态、运行模式、事件级别、日期时间与时长。
- 新增 ArkTS 数据模型：设备、环境、资源、自动化规则、灾害事件、基地配置、导航项。
- 新增业务枚举：设备类型、设备状态、运行模式、指标类型、比较运算符、规则动作、事件类型、事件级别、事件状态。
- 新增内存 Mock 数据：8 台设备、4 条自动化规则、2 条灾害事件、资源状态、环境状态与基地默认配置。
- 新增 `MockDataBundle` 与 `createMockDataBundle`，一次性提供后续阶段所需的初始数据。
- 新增 8 模块底部导航壳：基地总览、设备、自动化、环境、资源、事件、统计、我的。
- 新增统一暗色控制台 UI 规范与基础组件 `AppCard`、`PageHeader`、`ModulePlaceholder`。
- 新增 `Logger` 日志工具与 `EntryAbility` 页面加载、深色模式、窗口系统栏配置。

### Changed

- `AppScope/app.json5` 版本重置为 0.1.0，versionCode 1000000。
- `EntryAbility` 简化为仅加载主页面，不再初始化数据库、仓储或仿真服务。
- 8 个模块页面的阶段标签统一改为“后续阶段”。
- `Index` 顶部状态标签改为“阶段一”。
- `ModulePlaceholder` 说明文字更新为阶段一基线。
- `Enums` 精简为阶段一所需枚举；`BaseConfig` 移除重复默认配置常量。

### Removed

以下阶段二/三实现已从活动源码移除，旧版本保留在备份目录：

- Preferences 封装 `AppPreferences`。
- 数据库 `AppDatabase`、`DatabaseSchema`、`SeedData`。
- 7 个仓储类。
- 数据服务 `AppDataService`。
- 仿真引擎 `SimulationEngine` 与仿真服务 `SimulationService`。
- 模型 `EnumCodec`、`HistoryPoint`、`OperationLog`、`SimulationSnapshot`。

### Verified

- 最终从零构建：`clean` + `assembleHap`，`BUILD SUCCESSFUL in 1 min 26 s 352 ms`。
- ArkTS 编译、资源编译、HAP 打包全部通过。
- 产物：`entry-default-unsigned.hap`（218,554 字节，约 213 KB）。
- 签名产物：`entry-default-signed.hap`（253,376 字节），使用 SDK `hap-sign-tool.jar` 完成本地签名与代码签名。
- `verify-app` 校验通过：签名块版本 3，摘要校验为 true，证书链为 OpenHarmony Application Release → Application CA → Application Root CA。
- 签名 Profile 校验通过：bundle 为 `com.ark.survival`，类型 release，有效期 2025-12-01 至 2031-01-01，`verifiedPassed` 为 true。
- 签名材料位于 `E:\ArkSurvival\signing`；项目输出目录只保留构建产物，不存放密钥。
- `pack.info` 版本校验：`0.1.0`，versionCode `1000000`。
- 源码与 ASCII 构建镜像 `diff` 一致。
- 活动源码未发现 `any`、`as unknown`、`@ts-ignore`、`@ts-nocheck`。
- 活动源码未发现阶段二/三服务、仓储、数据库或仿真模型引用。

### Known Issues

- `AGENTS.md` 不存在，未能按用户要求读取。
- 当前工程不是 Git 仓库，未执行 Git 状态检查或提交。
- 已生成签名 HAP，但尚未在模拟器或真机安装运行：当前 `hdc list targets` 为空，没有已连接设备或已部署的 HarmonyOS 模拟器。
- 签名使用 OpenHarmony 默认证书链，华为商用设备或模拟器可能不信任；真机运行建议在 DevEco Studio 使用自动签名。
- 8 个模块页面仍为占位，尚未展示 Mock 数据。
- 数据库、持久化、仿真、自动化执行等业务逻辑未实现，属于后续阶段范围。
- hvigor 不接受中文工程路径，命令行构建仍需通过 E 盘 ASCII 镜像完成。
- 本阶段未建立单元测试或 UI 测试工程。
