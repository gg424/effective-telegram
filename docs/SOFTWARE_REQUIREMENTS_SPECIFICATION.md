# 末日方舟 ARK SURVIVAL — 软件需求说明书

## 1. 文档信息

| 项目 | 内容 |
| --- | --- |
| 文档名称 | 软件需求说明书 |
| 项目名称 | 末日方舟 ARK SURVIVAL |
| 文档版本 | 1.0（提交版） |
| 编写日期 | 2026-12-03 |
| 适用版本 | 0.6.0（versionCode 1000005） |
| 运行平台 | HarmonyOS Stage 模型，API 17 |
| 开发工具 | DevEco Studio 5.0.13.240 |
| 开发语言 | ArkTS / ArkUI |

## 2. 项目概述

### 2.1 项目背景

末日方舟是一个面向末日生存场景的基地管理与自动化仿真应用。用户需要在一个资源有限、环境持续变化、设备可能故障、灾害随时发生的基地中，维持生命支持系统运行并尽可能延长生存时间。

### 2.2 项目目标

1. 以可视化页面展示基地设备、环境、资源、事件、统计和生存状态。
2. 用统一仿真引擎驱动环境、设备、资源、自动化和灾害之间的真实联动。
3. 用本地数据库保存业务状态、历史、日志和设置，保证应用重启后可恢复。
4. 提供可解释的生存指数、风险判断、故障诊断和设备运行历史。
5. 保证页面切换、页面销毁、仿真调度、事件和订阅不会产生重复或泄漏。

### 2.3 用户角色

| 角色 | 说明 |
| --- | --- |
| 基地管理员 | 查看状态、启停设备、补充资源、处理事件、调整规则和基地设置 |
| 系统仿真器 | 按固定周期推进环境、设备、资源、规则和事件状态 |
| 诊断与日志模块 | 根据真实状态生成诊断、设备历史、仿真日志和操作记录 |

## 3. 功能模块

| 模块 | 主要功能 | 关键交互 |
| --- | --- | --- |
| 基地总览 | 生存指数、风险等级、设备在线数、资源摘要、活动事件、快捷入口 | 查看、推进周期、跳转模块 |
| 设备中心 | 设备列表、启停、检修/维护、新增设备、状态与健康度 | 开关设备、检修、新增 |
| 自动化规则 | 阈值规则、比较符、优先级、冷却、触发统计、启停/编辑/删除 | 创建、修改、启停、删除 |
| 环境监测 | 温度、湿度、氧气、CO₂、土壤湿度、环境预设、联动设备 | 切换预设、启停联动设备、推进周期 |
| 资源管理 | 电力、水源、食物、燃料的存量、容量、净速率、维持时间 | 单资源补给、一键补满 |
| 事件中心 | 环境异常、资源短缺、设备故障、七类灾害、演练、应急处置 | 触发灾害、处置事件、发起/结束演练 |
| 数据统计 | 设备统计、事件统计、能耗记录、趋势展示 | 查看、推进周期 |
| 我的基地 | 基地名称、运行模式、仿真速度、自动化/通知开关、重置 | 保存设置、启停自动化、重置 |
| 诊断与日志 | 生存分项、风险原因、智能诊断、设备历史、仿真日志、操作记录 | 查看诊断、推进周期、筛选历史 |

### 3.1 七类灾害

1. 主发电机故障
2. 净水系统故障
3. 空气循环故障
4. 水管泄漏
5. 温控失效
6. 能源危机
7. 外部冲击

每类灾害都作用于真实设备、资源或环境，具有等级、发生时间、处理状态、影响对象和处置说明。

## 4. 整体架构

### 4.1 分层架构

```text
Presentation（pages / components）
        ↓ 订阅快照、调用动作
Application Service（MockService）
        ↓ 调用领域引擎、事务写入
Domain（SimulationEngine / HazardEngine / MockAnalytics / DiagnosticsEngine）
        ↓ 读写接口
Persistence（repositories / AppDatabase / DatabaseSchema / SettingsRepository）
        ↓
HarmonyOS RDB（ark_survival.db） + Preferences（ark_settings）
```

### 4.2 模块职责

- **Presentation**：ArkUI 页面和公共组件，只负责展示、输入和调用服务；不直接访问数据库。
- **MockService**：应用统一业务入口，负责初始化、动作校验、事务持久化、内存更新、快照重建和监听通知。
- **SimulationEngine**：无状态领域引擎，按“活动灾害 → 环境 → 设备 → 资源 → 规则 → 事件”计算周期。
- **SimulationService**：应用内唯一调度器，3 秒周期，启动幂等，停止释放定时器。
- **HazardEngine**：七类灾害的真实影响、持续效果和应急处置。
- **MockAnalytics**：动态生存指数、风险等级、资源状态和统计。
- **DiagnosticsEngine**：只根据实际设备、资源、环境、防护和规则状态生成诊断。
- **Repositories**：关系表映射和 CRUD；页面不直接使用。
- **SettingsRepository**：用 Preferences 保存基地名称、运行模式、速度、自动化和通知开关。

### 4.3 统一数据流

1. 页面调用 `MockService` 动作方法。
2. 服务校验输入并在事务中写入数据库。
3. 写入成功后更新内存状态。
4. 服务重建 `MockSnapshot`（生存指数、风险、诊断、统计、趋势）。
5. 服务通知所有已订阅页面。
6. 页面用同一份快照刷新 UI。

## 5. 成员分工

本项目为个人作业，全部代码、文档、测试和演示录像均由本人独立完成，使用 GitHub 账号 `gg424` 提交。

| 成员 | 学号 | GitHub 账号 | 主要职责 | 当前可见提交 |
| --- | --- | --- | --- | --- |
| 姜超 | 20240313137 | `gg424` | 需求整理、架构设计、ArkTS/ArkUI 页面、RDB/Preferences、仿真与灾害引擎、测试、文档与演示录制 | `a42e468`、`3dbf961`、`b3b97df`、`49644b4` |

## 6. 模块接口

### 6.1 页面与统一服务接口

| 接口 | 说明 |
| --- | --- |
| `initialize(context?)` | 打开数据库、初始化设置、首次种子数据、加载状态 |
| `getSnapshot()` | 获取统一只读快照 |
| `subscribe(listener)` | 订阅快照更新；同一监听器重复订阅只保留一次 |
| `unsubscribe(listener)` | 页面销毁时取消订阅 |
| `toggleDevice(deviceId)` | 启停设备并持久化 |
| `repairDevice(deviceId)` | 故障检修或预防性维护 |
| `addDevice(input)` | 新增设备并写入设备历史 |
| `addRule` / `updateRule` / `deleteRule` / `setRuleEnabled` | 自动化规则 CRUD 与启停 |
| `restock` / `restockAll` | 资源补给 |
| `applyEnvironmentPreset` | 应用标准/高温/低氧/高湿环境 |
| `triggerHazard(type)` | 触发七类灾害之一 |
| `resolveEvent(eventId)` | 按事件类型执行真实处置 |
| `createDrillEvent` | 发起应急演练 |
| `runSimulationTick()` / `refresh()` | 推进一个仿真周期 |
| `saveBaseConfig` / `setAutomationEnabled` / `setNotificationsEnabled` | 保存基地设置 |
| `reset()` | 用户主动恢复默认数据 |

### 6.2 领域引擎接口

| 接口 | 说明 |
| --- | --- |
| `SimulationEngine.step(input)` | 纯函数计算一个仿真周期 |
| `SimulationService.start()` / `stop()` / `tickNow()` | 统一调度启动、停止、立即推进 |
| `HazardEngine.trigger(type, ...)` | 应用灾害初始影响并生成事件 |
| `HazardEngine.recover(event, ...)` | 执行应急处置并返回处置说明 |
| `HazardEngine.applyActiveEffects(events, ...)` | 对活动灾害应用逐周期影响 |
| `MockAnalytics.computeSurvival(...)` | 实算生存指数、风险、降级上限 |
| `DiagnosticsEngine.diagnose(...)` | 生成基于实际证据的诊断列表 |

### 6.3 持久化接口

仓储统一采用 `insert`、`update`、`findAll`、`findById`、`findRecent`、`deleteById`、`deleteAll`、`count` 等异步方法；历史仓储使用 `append` 与 `findLatest`；设置仓储使用 `initialize`、`load`、`save`、`hasValues`。

## 7. 数据结构

### 7.1 核心模型

| 模型 | 关键字段 | 用途 |
| --- | --- | --- |
| `Device` | `id`、`name`、`type`、`enabled`、`powerDrawWatts`、`powerOutputWatts`、`health`、`status`、`faultCode`、`runtimeSeconds`、`lastUpdatedAt` | 设备状态与运行参数 |
| `EnvironmentState` | `temperature`、`humidity`、`oxygen`、`co2`、`soilMoisture`、`updatedAt` | 环境实时状态 |
| `ResourceState` | `power`、`water`、`food`、`fuel` 及各自容量、`updatedAt` | 资源实时状态 |
| `AutomationRule` | `metric`、`compareOperator`、`threshold`、`targetDeviceId`、`ruleAction`、`priority`、`cooldownSeconds`、`enabled`、`triggerCount` | 自动化规则 |
| `DisasterEvent` | `type`、`title`、`description`、`severity`、`status`、`startedAt`、`resolvedAt`、`affectedDeviceId`、`resolution` | 灾害与系统事件 |
| `OperationLog` | `category`、`source`、`message`、`detail`、`createdAt` | 仿真日志/操作记录 |
| `DeviceHistoryRecord` | `deviceId`、`deviceName`、`status`、`enabled`、`health`、`faultCode`、`runtimeSeconds`、`reason`、`recordedAt` | 设备运行历史 |
| `SurvivalAssessment` | `index`、`level`、`riskLevel`、四项分项、`eventPenalty`、`degradationCap`、`degradationReasons` | 生存评估 |
| `DiagnosisItem` | `category`、`severity`、`title`、`evidence`、`recommendation`、`affectedDeviceId` | 智能诊断 |

### 7.2 枚举与状态

- 设备类型：发电机、净水、空气循环、冷藏、供暖、照明、水培、防御。
- 设备状态：运行、待机、离线、故障。
- 运行模式：节能 ECO、正常 NORMAL、紧急 EMERGENCY。
- 事件级别：信息、警告、严重。
- 事件状态：活动、已处理。
- 日志来源：仿真日志、操作记录。

## 8. 存储方式

### 8.1 关系型数据库

- 数据库：`ark_survival.db`
- 版本：3
- 使用 HarmonyOS `relationalStore`，安全级别 `S1`。
- 业务写入使用事务；失败回滚，不更新内存。

| 表 | 内容 |
| --- | --- |
| `ark_meta` | 初始化标记、仿真周期、累计小时 |
| `devices` | 设备当前状态 |
| `automation_rules` | 自动化规则 |
| `events` | 灾害与系统事件历史 |
| `environment_history` | 环境历史 |
| `resource_history` | 资源历史 |
| `operation_logs` | 仿真日志与操作记录 |
| `energy_records` | 每周期能耗 |
| `device_history` | 设备状态变化历史 |

迁移保留已有数据：

- v1 → v2：新增 `energy_records`。
- v2 → v3：新增 `events.resolution`、`operation_logs.source`、`device_history` 及索引。

### 8.2 Preferences

`ark_settings` 保存基地名称、运行模式、仿真速度、自动化开关和通知开关。应用重启后重新加载。

## 9. 非功能需求

| 类别 | 要求 |
| --- | --- |
| 稳定性 | 数据库失败返回受控结果，不清空用户数据；事务失败回滚 |
| 一致性 | 页面统一读取 `MockSnapshot`；写操作先数据库后内存 |
| 性能 | 3 秒仿真周期；历史查询使用索引和 limit |
| 可维护性 | 分层架构、显式类型、无 `any`、仓储隔离 |
| 生命周期 | 页面订阅/取消订阅配对；监听器异常隔离；定时器统一管理 |
| 可解释性 | 生存指数、风险原因、诊断证据均来自实际数据 |
| 兼容性 | 中文路径不能直接用 hvigor 构建，使用 ASCII 镜像构建 |

## 10. 测试与验收

- 《TEST_PLAN.md》包含 A 正常、B 边界、C 异常、D 持久化、E 跨模块联动测试。
- 阶段三回归：13 场景、107 断言。
- 阶段四回归：11 场景、109 断言。
- 阶段五回归：8 场景、219 断言。
- 阶段六：24 场景、134 断言。
- 已在华为设备上安装并启动 0.6.0 HAP；UI、HarmonyOS RDB/Preferences、前后台切换和长时间内存稳定性仍需人工验收。

## 11. 运行与提交说明

- 构建环境、命令、运行方式和仓库说明见根目录 `README.md`。
- 测试方法见 `tests/stage6-test/README.md`。
- 构建产物、依赖、本机路径、签名材料和报告模板不纳入源码仓库。
