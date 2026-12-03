# Stage 6 测试工程

该目录是阶段六的可复现测试工程，用于验证应用服务层、数据库迁移、仿真、规则、灾害、生存指数、诊断与持久化。

## 结构

- `src/`：应用模型、数据库、仓储、服务与测试文件的 TypeScript 副本。
- `src/stage3.test.ts`：数据库与持久化回归。
- `src/stage4.test.ts`：核心业务逻辑回归。
- `src/stage5.test.ts`：灾害、生存指数、诊断与设备历史回归。
- `src/stage6.test.ts`：阶段六 A–E 集成测试。
- `stubs/`：测试用的最小 `@kit.AbilityKit`、`@kit.ArkData`、`@kit.PerformanceAnalysisKit` 包。
- `scripts/install-stubs.js`：构建前把 `stubs/` 复制到 `node_modules`，使 TypeScript 与 Node 能解析 `@kit.*` 导入。
- `package.json` / `tsconfig.json`：Node + TypeScript 测试配置。

`src/` 中的业务代码是从应用 `entry/src/main/ets` 复制并改为 `.ts` 的测试副本，便于在 Node 中直接编译运行；应用实际源码仍以 `entry/src/main/ets` 为准。`stubs/@kit.ArkData` 使用 Node 22 内置 `node:sqlite` 执行真实 SQL、事务与迁移，不是 HarmonyOS RDB 运行时。

## 运行

需要 Node.js 22+（使用内置 `node:sqlite`）和 npm：

```powershell
cd tests\stage6-test
npm install
npm run test:all
```

只运行阶段六：

```powershell
npm test
```

预期结果：

```text
STAGE3_TESTS_PASSED scenarios=13 checks=107
STAGE4_TESTS_PASSED scenarios=11 checks=109
STAGE5_TESTS_PASSED scenarios=8 checks=219
STAGE6_TESTS_PASSED scenarios=24 checks=134
```

测试使用 Node SQLite 执行真实 SQL，不等同于 HarmonyOS RDB 运行时验证。UI、HarmonyOS Preferences、前后台调度和真机安装仍需人工验证。
