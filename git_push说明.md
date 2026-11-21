# Vault 多远程 Git 工具说明

`git_push.bat` 是本知识库专用的多平台 Git 辅助工具，支持同时管理 **GitHub / Gitee / GitCode** 三个远程仓库。界面为英文（避免 Windows 批处理中文乱码），本文为中文使用说明。

---

## 一、快速开始

1. 双击 **`git_push_zh.bat`**（中文界面）或 `git_push.bat`（英文界面）
2. 在菜单中输入对应选项回车
3. 日常记笔记推荐直接选 **`Q`（一键保存）**

### 当前预设远程

| 平台 | remote 名 | 地址 |
|------|-----------|------|
| GitHub | `github` | `https://github.com/nicepoem/vault.git` |
| Gitee | `gitee` | `https://gitee.com/nicepoem/vault.git` |
| GitCode | `gitcode` | `https://gitcode.com/nicepoem/vault.git` |

如需更换项目，可编辑 bat 文件顶部的三个 `URL_*`，或使用菜单 **`[6] Configure remotes`**。

主菜单在工作区状态下方会显示 **Last**（最近一次操作摘要），例如：`push 2 ok, 1 failed`。

---

## 二、主菜单一览

菜单按分组显示：

### Daily（日常）

| 选项 | 功能 | 说明 |
|------|------|------|
| **1** | Commit + Push | 暂存 → 提交 → 选择平台推送 |
| **2** | Push only | 只推送，不新建提交 |
| **3** | Pull from remotes | 从所选平台拉取 |
| **4** | Sync | 先 Pull 再 Push |
| **5** | Commit only | 只提交，不推送 |
| **Q** | Quick save | 一键：全部暂存 + 时间戳提交 + 推送全部平台 |

### Remotes / Repo（远程与仓库）

| 选项 | 功能 | 说明 |
|------|------|------|
| **6** | Configure remotes | 增删改远程、应用预设、删除多余 origin |
| **7** | Branch tools | 切换 / 创建 / 重命名 / 删除分支 |
| **8** | Status / Log / Diff | 状态、日志、差异、Fetch、对比各远程 |
| **I** | Repo info | 仓库体检：体积、文件数、ahead/behind |
| **U** | Git user config | 查看 / 设置 user.name / user.email |
| **P** | Protocol switch | HTTPS ↔ SSH 一键切换 |

### Tools（工具）

| 选项 | 功能 | 说明 |
|------|------|------|
| **9** | Undo / Reset helpers | 撤销提交、取消暂存、丢弃改动 |
| **S** | Stash tools | 临时搁置 / 恢复未提交修改 |
| **T** | Tag tools | 打标签并推送到所选平台 |
| **Z** | Zip backup | 本地 zip 备份（不含 `.git`） |
| **A** | Open remotes | 浏览器打开仓库页面 |
| **H** | Credential help | 令牌说明与凭据清理指引 |
| **0** | Exit | 退出 |

---

## 三、平台选择规则

推送 / 拉取 / 打标签 / 协议切换时会出现平台选择：

| 输入 | 含义 |
|------|------|
| `1` | 仅 GitHub |
| `2` | 仅 Gitee |
| `3` | 仅 GitCode |
| `12` / `13` / `23` / `123` | 组合选择 |
| `A` 或直接回车 | 全部已配置平台 |
| `0` | 取消 |

某个平台失败**不会中断**其他平台，最后会显示成功 / 失败数量。

---

## 四、常用流程

### 1. 日常保存笔记（推荐）

1. 选 **`Q`**
2. 确认或修改提交说明（默认是时间戳，如 `2026-11-19 01:30:00`）
3. 自动推送到全部已配置平台

### 2. 自定义提交并指定平台

1. 选 **`1`**
2. 选择暂存方式：
   - `A`：全部文件（默认）
   - `S`：按编号挑选文件
3. 输入提交说明（回车 = 时间戳）
4. 选择要推送的平台

### 3. 多平台同步到最新

1. 选 **`4` Sync**
2. 选择平台（回车 = 全部）
3. 先拉取，再推送

### 4. 本地打包备份

1. 选 **`Z`**
2. 确认后生成 zip
3. 默认输出目录：`桌面\vault-backups\`
4. 压缩包**不包含** `.git` 目录

### 5. 反复要令牌时改用 SSH

1. 本机先配置好各平台 SSH 公钥  
2. 选 **`P`** → `[1] HTTPS -> SSH`  
3. 选择平台并转换  
4. 之后 push 一般不再弹 HTTPS 账号密码框  

---

## 五、功能详解

### `[1] Commit + Push`

适合需要挑选文件、挑选平台的场景。

- 无变更时会提示改用 `[2]`
- 提交说明为空时自动使用时间戳

### `[2] Push only`

本地已有提交、只需同步到远程时使用。

### `[3] Pull`

- 优先尝试快进合并（`--ff-only`）
- 失败时再尝试普通 merge pull

### `[5] Commit only`

只做本地提交，例如想先写好几次 commit，再统一 push。

### `[6] Configure remotes`

| 子选项 | 作用 |
|--------|------|
| 1–3 | 配置 / 更新 GitHub、Gitee、GitCode |
| 4 | 按名称删除某个 remote（需输入 `YES`） |
| 5 | 删除与 github 重复的 `origin`（需输入 `YES`） |
| 6 | 查看 `git remote -v` |
| 7 | 按 bat 顶部预设 URL 一键应用 |

### `[7] Branch tools`

- 切换分支
- 创建并切换
- 重命名当前分支
- 删除本地分支（可强制）

### `[8] Status / Log / Diff`

- 查看状态、最近提交、远程列表
- 查看未暂存 / 已暂存差异
- Fetch 全部远程
- 对比本地与各远程的 ahead / behind

### `[I] Repo info`（仓库体检）

一屏查看：

- 仓库路径、当前分支、最近提交
- 工作区状态摘要
- `.git` 体积、工作区文件数与体积
- 各远程 fetch 后的 ahead / behind

### `[U] Git user config`（用户信息）

- 显示当前生效的 `user.name` / `user.email`，并标注来源（local / global）
- `[1]` 设置本仓库 local 配置
- `[2]` 设置全局 global 配置
- `[3]` 列出带来源路径的 user 相关配置
- 输入为空则保留原值；两项都空则取消

### `[P] Protocol switch`（协议切换）

| 子选项 | 作用 |
|--------|------|
| 1 | 所选远程 HTTPS → SSH |
| 2 | 所选远程 SSH → HTTPS |
| 3 | 显示当前 URL |

转换规则示例：

- `https://github.com/owner/repo.git` ↔ `git@github.com:owner/repo.git`
- `https://gitee.com/...` ↔ `git@gitee.com:...`
- `https://gitcode.com/...` ↔ `git@gitcode.com:...`

无法解析的 URL 会提示失败，不影响其他远程。

> 切到 SSH 前请确保本机已添加对应平台公钥，否则 push 仍会失败。

### `[9] Undo / Reset helpers`

| 子选项 | 作用 | 风险 |
|--------|------|------|
| 1 Soft undo | 撤销上次提交，改动仍在暂存区 | 低（会改写本地 HEAD） |
| 2 Mixed undo | 撤销上次提交，改动回到工作区 | 低（会改写本地 HEAD） |
| 3 Unstage all | 取消全部暂存 | 低 |
| 4 Discard all | 丢弃全部本地改动并清理未跟踪文件 | **高**，需输入 `YES` |

### `[Q] Quick save`

最短路径：

```text
git add -A  →  git commit -m "时间戳"  →  push 全部平台
```

若工作区干净，可选择仅 push 全部远程。

### `[S] Stash tools`

| 子选项 | 作用 |
|--------|------|
| 1 | 保存当前改动（含未跟踪文件） |
| 2 | pop：恢复并删除该条 stash |
| 3 | apply：恢复但保留 stash |
| 4 | 删除最新一条 stash |
| 5 | 清空全部 stash（需输入 `YES`） |
| 6 | 查看 stash 内容 |

### `[T] Tag tools`

- 创建附注标签 / 轻量标签
- 推送单个标签或全部标签到所选平台
- 删除本地标签
- 删除远程标签（需输入 `YES`）

### `[Z] Zip backup`

- 递归打包仓库文件
- 自动排除 `.git`
- 文件名示例：`vault-20261119-013000.zip`

### `[A] Open remotes`

用默认浏览器打开所选平台仓库页。

### `[H] Credential help`

令牌说明、凭据管理器入口、已保存 Git 凭据列表。

---

## 六、身份验证（重要）

三个平台的 HTTPS 推送都**不能使用网页登录密码**，必须使用 **个人访问令牌（Token）**。

### 弹窗怎么填

| 字段 | 填什么 |
|------|--------|
| Username | 平台用户名（如 `nicepoem`） |
| Password | **个人访问令牌**，不是登录密码 |

### 令牌获取地址

- **GitHub**：https://github.com/settings/tokens
- **Gitee**：https://gitee.com/profile/personal_access_tokens
- **GitCode**：网站右上角头像 → 设置 → 访问令牌  
  文档：https://docs.gitcode.com/docs/help/home/user_center/security_management/

### 一直反复要求输入？

1. 打开：控制面板 → 凭据管理器 → Windows 凭据  
2. 删除 `github.com` / `gitee.com` / `gitcode.com` 相关项  
3. 重新 push，用「用户名 + 令牌」保存一次  
4. 或使用 **`P`** 切到 SSH（需已配置公钥）  

也可在工具中选 **`H`** 打开凭据管理器。

### 常见报错

```text
HTTP Basic: Access denied
The password-based authentication of Git has been removed.
Please use your personal access token instead of the password.
```

含义：你填的是登录密码。请改用令牌。

---

## 七、危险操作确认

以下操作统一要求输入精确的 **`YES`** 才会继续：

- 删除 remote / 删除 origin
- 清空全部 stash
- 删除远程 tag
- Discard all（丢弃全部本地改动）

其他撤销提交操作会有轻提示：`This rewrites local HEAD history.`

---

## 八、换到其他项目使用

1. 复制 `git_push.bat` 到目标仓库根目录  
2. 修改文件顶部：

```bat
set "URL_GITHUB=https://github.com/你的用户/仓库.git"
set "URL_GITEE=https://gitee.com/你的用户/仓库.git"
set "URL_GITCODE=https://gitcode.com/你的用户/仓库.git"
```

3. 运行 bat，选 **`[6] → [7]`** 应用预设，或逐个配置  
4. 之后即可按同样菜单操作  

> 工具会自动识别当前 Git 仓库根目录，不依赖固定路径。

---

## 九、推荐日常习惯

1. 写完笔记 → **`Q`** 一键保存  
2. 换电脑前 → **`4` Sync** 或 **`3` Pull**  
3. 重要节点 → **`T`** 打标签（如 `notes-2026-11`）  
4. 额外保险 → **`Z`** 打一份本地 zip  
5. 反复弹登录框 → **`P`** 切 SSH，或按第六节配置令牌  

---

## 十、注意事项

1. 界面是英文，避免批处理编码乱码；请以本文为准理解功能。  
2. 推送前请确认三个远程地址没有配错（可用 `[8]`、`[I]` 或 `[6]→[6]` 查看）。  
3. `Discard all`、删除远程标签等操作不可轻易恢复，请看清提示并输入 `YES`。  
4. 本工具是批处理封装，底层仍是标准 Git 命令，可用普通 `git` 命令并行操作同一仓库。  

---

## 十一、文件说明

| 文件 | 说明 |
|------|------|
| `git_push.bat` | 英文界面版（批处理，兼容性最好） |
| `git_push_zh.bat` | 中文界面启动器（推荐日常使用） |
| `git_push_zh.ps1` | 中文界面逻辑（由 `_zh.bat` 调用） |
| `git_push说明.md` | 本中文说明文档 |

> Windows 批处理直接写中文容易乱码/解析失败，因此中文版用 PowerShell 实现，功能与英文版对齐。日常可双击 `git_push_zh.bat`。
