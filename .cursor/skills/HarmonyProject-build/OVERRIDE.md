# TachiyomiOH 项目 — HarmonyProject-build 覆盖说明

本文件供 **HarmonyProject-build** skill 在 TachiyomiOH 仓库内同步 README 时使用。

## 目标 SDK

**HarmonyOS 6.1.0 (API 23)** — 文案与 Kit 引用保持一致（见 `build-profile.json5` 中 `6.1.0(23)`）。

## README 必更新段落（TachiyomiOH 专用标题）

1. **`## 功能概览`** → **`### 已实现`** / **`### 规划中`**：新增或完成功能时移动条目、补充实现说明
2. **`## 开发路线图`** → **`### 进度总览`**：阶段状态与概要
3. **`### Phase 6` / `Phase 7` / `Phase 8`** 等对照表：状态列（✅🟡⏳）与 **鸿蒙实现** 列
4. **`## 项目结构`**：新增 `ets/` 子目录或页面路由时补一行
5. **`### 页面路由`** / **`### 数据库`** / **`### 图源机制`**：有结构性变更时同步

若 README 尚无「最近更新」小节，可在 **`## 功能概览`** 上方新增：

```markdown
**最近更新（YYYY-MM-DD）**

- （本会话要点，≤18 条）
```

## 构建前步骤

本工程为 **纯 ArkTS**，无 Native 模块，**无需**预拉取 QuickJS 等第三方 C++ 源码。

常规流程：DevEco 打开根目录 → `assembleHap`。可选资源脚本（非构建必需）：

```powershell
python scripts/generate_sy_icons.py
```

## 项目特有编译陷阱

- **AppStorage**：见 skill 正文；`SafeAreaInsets.ets` 使用全局 `AppStorage`，勿从 `@kit.ArkUI` import
- **HDS 组件**：`HdsTabs` / `HdsNavigation` 来自 `@kit.UIDesignKit`，需 API 23；编译错误时对照 `MaterialEffectHelper.ets`、`Index.ets`
- **ArkTS 严格模式**：禁止 `any`；`relationalStore`、`preferences` 等泛型需显式类型
- **单模块**：仅 `entry` 模块，日志前缀一般为 `entry:`

## 术语

- 上游指 [TachiyomiSY](https://github.com/jobobby04/TachiyomiSY)；鸿蒙端为内置图源（非 APK 扩展）
- 包名：`com.twopudding.tachiyomioh`
