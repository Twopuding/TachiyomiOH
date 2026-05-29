---
name: HarmonyProject-reference
description: >-
  Clones and uses GitHub, Gitee, or other git reference projects under D:/Project
  when porting to HarmonyOS. Use when implementing or reviewing a port that must
  mirror an upstream repo, when the user mentions 参照、移植、upstream、对照、clone,
  GitHub, Gitee, or a sibling project path under D:/Project.
---

# HarmonyOS 移植 — 上游参照仓库

鸿蒙移植需要参照 GitHub、Gitee 等项目时，通过 **git clone** 将仓库拉到本地，再对照源码做 1:1 或等价移植。

## 存储位置（verbatim）

参照项目统一放在本地 **`D:/Project`** 下（与 `TachiyomiOH` 等工程同级）。

- Windows 根目录：`D:/Project`
- 当前鸿蒙工程示例：`D:/Project/TachiyomiOH`
- 已知的 SY 上游示例：`D:/Project/TachiyomiSY`（见 **TachiyomiSY-port**）

Agent 优先使用 `D:/Project/<仓库目录名>` 的绝对路径读取上游；勿假设在 OH 仓库子目录内。

## When to apply

- 用户给出 GitHub / Gitee / 其他 git URL，要求对照移植
- 实现前需在「真源」仓库里 Grep / Read，但本地尚无 clone
- 用户提到 `D:/Project`、上游、sibling repo、参照项目
- 与 **TachiyomiSY-port** 并行：本 skill 管 **如何拉取与放置参照仓**；SY 专项 1:1 规则仍由 TachiyomiSY-port 负责

## Mandatory workflow

### 1. 确认本地是否已有 clone

```powershell
Test-Path "D:/Project/<RepoName>"
```

- **已存在**：`git -C "D:/Project/<RepoName>" fetch`（可选）→ `git -C "D:/Project/<RepoName>" status`；需要特定分支/tag 再 checkout
- **不存在**：执行 clone（见下）

### 2. Clone 到 D:/Project

目录名默认用 URL 中的仓库名（不含 `.git`），与现有习惯一致（如 `TachiyomiSY`）。

**GitHub（HTTPS）**

```powershell
git clone <repo-url> "D:/Project/<RepoName>"
```

**Gitee（HTTPS）**

```powershell
git clone <gitee-url> "D:/Project/<RepoName>"
```

**浅克隆**（仓库很大、只需当前默认分支时）

```powershell
git clone --depth 1 <repo-url> "D:/Project/<RepoName>"
```

**指定分支**

```powershell
git clone -b <branch> <repo-url> "D:/Project/<RepoName>"
```

Clone 完成后，在上游目录定位实现（Grep / Read / `git log`），再改 `TachiyomiOH` 内 ArkTS。

### 3. 移植时使用参照仓

| 步骤 | 动作 |
|------|------|
| 定位 | 在上游找到对应类、函数、SQL、偏好 key、UI 流程 |
| 映射 | 对照 `entry/src/main/ets/`；SY 专项见 [TachiyomiSY-port mapping](../TachiyomiSY-port/mapping.md) |
| 标注 | 大段移植处注释 `@see <RepoName> <相对路径>` |
| 验证 | **HarmonyProject-build** 编译；**HarmonyProject-API** 遵守 API 上限 |

### 4. 多上游并存

`D:/Project` 下可有多个参照仓（例如 `TachiyomiSY` + 某图源扩展仓）。每个 URL 对应**独立目录**，不要嵌套 clone 到 OH 仓库内。

## 与 TachiyomiSY 的关系

| 参照对象 | 路径 | 专项 skill |
|----------|------|------------|
| TachiyomiSY | `D:/Project/TachiyomiSY` | **TachiyomiSY-port** |
| 其他 Android/Kotlin 或任意上游 | `D:/Project/<RepoName>` | 本 skill + 用户说明的对照范围 |

若任务明确是 SY 1:1，clone 后仍按 **TachiyomiSY-port** 的 mandatory workflow 执行。

## 项目级 override

路径约定与已知 clone 列表见 [OVERRIDE.md](OVERRIDE.md)。

## 注意

- 仅 **clone / fetch / checkout** 用于只读参照；除非用户要求，勿在上游仓提交或改 remote
- 私有仓需用户本机已配置凭据；clone 失败时说明原因并给出 URL + 目标路径
- 使用正斜杠路径 `D:/Project/...`（与仓库内其他 skill 一致）
