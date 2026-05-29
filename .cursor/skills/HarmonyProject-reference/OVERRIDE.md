# TachiyomiOH — HarmonyProject-reference 覆盖说明

## 参照仓根目录

| 环境 | 路径 |
|------|------|
| Windows（默认） | `D:/Project` |
| 鸿蒙本仓库 | `D:/Project/TachiyomiOH` |

所有为移植而 clone 的 git 仓库放在 `D:/Project/<RepoName>`，与 `TachiyomiOH` **同级**，不要放在 `TachiyomiOH/` 子目录内。

## 已知本地 clone（维护时更新）

| 目录 | 远程（示例） | 用途 |
|------|----------------|------|
| `TachiyomiSY` | `https://github.com/jobobby04/TachiyomiSY` | SY → OH 1:1 上游（**TachiyomiSY-port**） |
| `TachiyomiOH` | 本仓库 | 鸿蒙目标工程 |

其它参照仓由会话中用户提供的 URL 决定；clone 后在本表追加一行便于后续 Agent 复用。

## 常用命令模板

```powershell
# 检查
Test-Path "D:/Project/MyUpstream"

# 首次 clone
git clone https://github.com/org/repo.git "D:/Project/MyUpstream"

# 更新已有 clone
git -C "D:/Project/MyUpstream" pull --ff-only
```

## Gitee

与 GitHub 相同，仅 URL 不同：

```powershell
git clone https://gitee.com/<owner>/<repo>.git "D:/Project/<RepoName>"
```
