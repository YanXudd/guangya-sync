# 版本历史

格式：`版本` — 一句话摘要。破坏性改动与升级注意事项用 **⚠️** 标出。

## 1.2.80

- **修复全新安装后短信登录（人机校验）失败**：页面报
  `无法通过光鸭的人机校验（HTTP 400 /v1/shield/captcha/init: ... x-client-id required）`，
  点「获取验证码」永远收不到短信
  - 根因：出厂默认配置 `default_runtime.json` 的 `guangya.client_id` 被脱敏脚本清成了空串，
    全新库首次启动后请求头 `X-Client-Id` 为空，光鸭风控接口直接拒绝；
  - 修复：出厂默认恢复官方 `client_id`；`GuangyaCreds.client_id` 空值自动回落默认
    （老库/升级用户无需改数据库）；脱敏脚本不再清空该字段

## 1.2.79

- **compose 里只出现 6 个参数**：`docker-compose.yml` 的 `environment:` 段从十几项
  精简为只有 `TZ` 与 `UMASK`；`DATA_DIR`/`SYNC_DIR`/`PORT`/`LOG_LEVEL`/`SESSION_HOURS`/
  `LOGIN_MAX_FAILS`/`LOGIN_LOCK_SECONDS`/`TRUSTED_PROXIES`/`LICENSE_*`/`MALLOC_*` 全部
  移出 compose —— 前三者与内存参数进镜像内置 `ENV`，其余用程序内置默认。
  高级覆盖改为写进 `.env`（compose 用 `env_file: .env` 自动传入），文档见 `docs/CONFIG.md`
- **glibc 内存参数进镜像**：`MALLOC_ARENA_MAX=2`、`MALLOC_TRIM_THRESHOLD_=131072`、
  `MALLOC_MMAP_THRESHOLD_=131072` 改为 Dockerfile 内置 `ENV`，不再需要用户在 compose 里保留
- `.env.example` 同步精简：只有 6 个参数 + `APP_VERSION`，高级覆盖项收进末尾注释区
- `install.sh` / 文档 / 版本号同步到 `1.2.79`

## 1.2.78

- **部署极简化：只需设置 6 个参数**（`WEB_PORT` / `TZ` / `DATA_PATH` / `SYNC_PATH` /
  `STRM_PATH` / `UMASK`），其余全部内置：默认账号 `admin` / `adminadmin`、
  在线授权服务器地址与公钥、校验策略、会话与登录节流、内存参数
- **STRM 目录默认化**：新增标准挂载点 `/app/strm`（`STRM_PATH` → `/app/strm`），
  STRM 任务的「放置目录」默认就是 `/app/strm`（不再用 `/Cloud-Strm`）
- **挂载目录免手工 chown**：新增容器入口脚本 `gy-entrypoint.sh` —— 以 root 启动时
  把 `/app/data`（递归）、`/app/sync_folder`、`/app/strm` 的归属对齐到
  `APP_UID:APP_GID`，随即 `setpriv` 降权；真正的 Python 进程始终以非 root 运行，
  配合 `no-new-privileges:true` 容器内无法提权
- **`UMASK` 默认 `000`**（镜像内置 `ENV UMASK=000`），新建目录 777，Unraid 与容器双方都能写
- `install.sh` 不再随机生成管理员密码（默认 `admin` / `adminadmin`，提示登录后立即改密）
- **公开文档不再披露授权校验策略**：删除具体的校验节奏与重试细节，只保留
  「授权校验自动完成、无需配置」；compose 与 `.env.example` 也不再逐项列出授权校验的
  时间参数（程序内置默认不变）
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
- 授权校验与重试由客户端自动完成，无需配置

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
