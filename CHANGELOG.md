# 版本历史

格式：`版本` — 一句话摘要。破坏性改动与升级注意事项用 **⚠️** 标出。

## 1.2.78

- **部署极简化：只需设置 6 个参数**（`WEB_PORT` / `TZ` / `DATA_PATH` / `SYNC_PATH` /
  `STRM_PATH` / `UMASK`），其余全部内置：默认账号 `admin` / `adminadmin`、
  在线授权服务器地址与公钥、验证节奏、会话与登录节流、内存参数
- **STRM 目录默认化**：新增标准挂载点 `/app/strm`（`STRM_PATH` → `/app/strm`），
  STRM 任务的「放置目录」默认就是 `/app/strm`（不再用 `/Cloud-Strm`）
- **挂载目录免手工 chown**：新增容器入口脚本 `gy-entrypoint.sh` —— 以 root 启动时
  把 `/app/data`（递归）、`/app/sync_folder`、`/app/strm` 的归属对齐到
  `APP_UID:APP_GID`，随即 `setpriv` 降权；真正的 Python 进程始终以非 root 运行，
  配合 `no-new-privileges:true` 容器内无法提权
- **`UMASK` 默认 `000`**（镜像内置 `ENV UMASK=000`），新建目录 777，Unraid 与容器双方都能写
- `install.sh` 不再随机生成管理员密码（默认 `admin` / `adminadmin`，提示登录后立即改密）
- 文档重写：README / docs/DOCKER.md / docs/CONFIG.md 增加 **Unraid 等面板的字段对照表**
  （Web 端口、数据目录→/app/data、同步目录→/app/sync_folder、STRM→/app/strm、
  时区 `TZ`、`UMASK=000`），并删除旧的「随机密码 / 手工 chown / `.env` 改密码」说法

## 1.2.77

- **全量原生编译 + 二进制加固（防破解深化）**
  - 全部 **68 个模块**编译为 Cython 原生扩展 `.so`（之前只有 10 个，其余 55 个是 `.pyc`）
  - 构建期 `strip --strip-all` 去掉 DWARF 调试信息与符号表；编译期关闭 docstring 输出
  - 镜像内 **0 个 `.py`、0 个 `.pyc`**；不再含 `app/data` 开发残留与 `scripts/`
  - 授权服务器地址、备用地址、Ed25519 公钥仍以 AES-256-GCM 密文内置
- 修复：`app/core/scraper.py` 中一处 `@staticmethod` 调用漏 `self.`（Cython 编译暴露）
- 修复：`app/core/intake.py` 同函数内类型注解冲突（Cython 编译暴露）
- 首次在 GitHub 公开仓库与 Release 发布成品包

## 1.2.76

- **在线授权**：精简客户端「在线授权」说明，只保留输入激活码激活的提示（不暴露验证方式）
- **验证节奏**：未激活每 300 秒验证一次；已激活每 12 小时验证一次；
  发现无激活码/激活码失效 → 立即停用受限功能（同步/STRM/刮削）
- **主备重试链**：主服务器失效 → 延时 30 秒重试 2 次 → 仍失效则立即转备用验证 2 次
  （每次延时 30 秒）→ 主备均失效 → 1 小时后再次验证 → 连续 24 小时不可达才禁用功能
- 服务端策略新增 `unactivated_check_seconds`（300），默认 `retry_delay_seconds` 30、
  `grace_hours` 24

## 1.2.75

- 加密加固：核心业务模块（`main` / `services` / `engine` / `queue` / `strm` / `guangya`）
  也编译为 Cython 原生扩展（共 10 个 `.so`）

## 1.2.74

- 重复任务去重修复；限额时 auto 模式直接走云添加

## 1.2.73

- 在线授权运行时令牌门禁

## 1.2.57

- STRM 生成、云端管理、多账号等

---

> 更早的版本历史从略。如需某个版本的具体变更，请在仓库 Issues 提问。
