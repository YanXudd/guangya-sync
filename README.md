# 光鸭同步助手（guangya-sync）

把本地文件夹**自动、增量、可靠地**同步到 [光鸭云盘](https://www.guangyapan.com) 的 Docker 应用。
自带响应式 Web 控制台（实时进度、任务历史、日志、策略配置、在线授权），
导入镜像 + 一条 `docker compose up -d` 即可运行。

**当前版本：`1.2.77`**

> 本仓库**只发布成品**（预构建 Docker 镜像 + 部署文件），**不包含源码**。
> 镜像内只有编译产物（全部 68 个模块为已 `strip` 的 Cython 原生扩展 `.so`，
> 无 `.py` 源码、无 `.pyc` 字节码），授权服务器地址与签名公钥以 AES-256-GCM 密文内置。

**文档导航**

| 文档 | 内容 |
|---|---|
| 本文件 | 功能总览、快速开始、首次使用、在线授权、升级、常见问题 |
| [docs/DOCKER.md](docs/DOCKER.md) | **Docker 详细使用说明**：安装、目录挂载、权限与 UID/GID、反向代理、备份恢复、排错、卸载 |
| [docs/CONFIG.md](docs/CONFIG.md) | **配置说明**：全部环境变量逐项说明（默认值/取值/影响）、Web 界面内的运行期设置 |
| [CHANGELOG.md](CHANGELOG.md) | 版本历史 |

---

## 目录

- [功能特性](#功能特性)
- [系统要求](#系统要求)
- [安装](#安装)
- [首次使用（三步）](#首次使用三步)
- [界面导览](#界面导览)
- [在线授权](#在线授权)
- [升级与回滚](#升级与回滚)
- [备份与迁移](#备份与迁移)
- [安全与防破解说明](#安全与防破解说明)
- [常见问题（FAQ）](#常见问题faq)
- [免责声明](#免责声明)

---

## 功能特性

### 同步与上传

- **自动同步**：watchdog/inotify 实时事件 + 定时轮询兜底，本地新增/修改自动上传
- **秒传（零字节入库）**：上传前算 MD5，光鸭资源库命中即直接入库，不传字节
- **断点续传**：分片上传现场落 SQLite，重启后只补缺失分片
- **可靠传输**：指数退避重试、全局限速（可多时段）、并发闸门热调整、上传前体积校验
- **四种同步策略**：`只上传备份`（默认，最安全）/ `镜像` / `移动`（上传成功后删本地）/ `上传即删本地`
- **上传通道选择**：直传 / 云添加（远控抓取）/ 秒传，按策略自动择优
- **多账号与限速**：主账号 + 备用光鸭账号 + 123 盘，下载/上传限速、月额度、限时窗口

### 媒体库与云端

- **STRM 生成**：为 Emby/Jellyfin 生成 `.strm` 文件（播放链路检测、直链缓存、直链寿命探测）
- **刮削 + Emby 入库**：TMDB 元数据、海报/背景图、NFO、Emby API 通知与刷新，AI 辅助识别
- **云端管理**：网盘式界面浏览/搜索/复制/移动/改名/删除/分享/转存
- **123 盘转存**：123 盘秒传与跨盘转存
- **网盘音乐**：在线播放云盘里的音乐（歌单、播放队列）

### 运维与通知

- **通知通道**：钉钉 / 飞书 / 企业微信 / Telegram / Server酱 / 自定义 Webhook
- **定时任务**：每日日报、每晚云盘索引重建、定时全量刮削
- **备份**：设置页导出 `.gybk`（AES-256-GCM 加密的单文件备份）
- **在线授权**：主备授权服务器 + 授权码激活 + 短期运行时令牌门禁

---

## 系统要求

| 项 | 要求 |
|---|---|
| 宿主 | Linux（x86_64）/ macOS / Windows（WSL2 推荐）；Unraid、群晖等 NAS 均可 |
| Docker | Docker 20.10+ 与 Compose v2（`docker compose` 子命令；旧版 `docker-compose` 也可） |
| 内存 | 建议 2GB 以上可用（compose 默认 `mem_limit: 3g`） |
| 磁盘 | 镜像约 291MB（解压后）；数据卷随任务记录增长，同步目录按你的文件量 |
| 网络 | 能访问光鸭云盘接口；授权校验需能连到内置授权服务器 |
| 端口 | 默认 8080（可用 `.env` 的 `WEB_PORT` 改） |

---

## 安装

### 方式一：一键脚本（推荐）

1. 到 [Releases](https://github.com/YanXudd/guangya-sync/releases) 下载
   `guangya-sync-1.2.77-release.tar.gz` 并解压
2. 执行：

```sh
tar xzf guangya-sync-1.2.77-release.tar.gz && cd guangya-sync-1.2.77
sh install.sh
```

脚本会：`docker load` 导入镜像 → 生成 `.env`（**随机生成管理员密码并打印出来**）→
创建 `sync_folder` 并修正属主 → `docker compose up -d`。

### 方式二：手动（本仓库源码目录直接跑）

```sh
# 1) 导入镜像（Release 里的 guangya-sync-1.2.77-image.tar.gz）
docker load -i guangya-sync-1.2.77-image.tar.gz

# 2) 准备配置
cp .env.example .env
#    ⚠️ 务必改掉 ADMIN_PASSWORD（默认 adminadmin 是已知口令）

# 3) 启动
docker compose up -d
```

打开 `http://<宿主机IP>:8080`（端口由 `.env` 的 `WEB_PORT` 决定）。

> 首次登录：账号 `admin`，密码是 `.env` 里的 `ADMIN_PASSWORD`（一键脚本会随机生成并打印）。
> **装好后第一件事请改密码**（「设置 → 账号与角色」）。

查看状态：

```sh
docker compose ps
docker compose logs -f --tail=50
curl -s http://127.0.0.1:8080/api/version      # 免登录，返回版本号
curl -s http://127.0.0.1:8080/healthz          # 存活探针
curl -s http://127.0.0.1:8080/api/readiness    # 就绪探针（DB/目录/worker）
```

---

## 首次使用（三步）

1. **登录光鸭账号** → 「设置 → 账号与角色 → 主盘」，填手机号收验证码登录
2. **新建自动同步** → 「同步传输 → ＋ 新建同步」，选本地来源（如 `/app/sync_folder/movies`）
   → 选云盘目的地 → 选同步方式（默认「只上传备份」，最安全）
3. **激活授权** → 「设置 → 安全与日志 → 在线授权」，输入授权码激活

---

## 界面导览

顶部六个导航区 + 右上角设置/使用说明：

| 导航 | 管什么 |
|---|---|
| **状态** | 总览与今日指标 |
| **我的云盘** | 主账号文件浏览/上传/云添加/分享导入 |
| **秒传云盘** | 备用账号与 123 盘秒传 |
| **同步传输** | 同步任务 + 传输记录 |
| **STRM** | STRM 任务与刮削任务 |
| **网盘音乐** | 在线听云盘里的歌 |
| **设置**（右上角齿轮） | 账号与角色 / 传输与扫描 / AI / 通知与代理 / 界面与皮肤 / 安全与日志 / 版本与备份 |

右上角 **「使用说明」** 按钮内置完整中文文档（可搜索，覆盖同步 / 刮削 / 秒传 / 云添加 /
备份 / 并发 / TMDB / 123 等）。

---

## 在线授权

- 发行版已把**主/备授权服务器地址**与 **Ed25519 签名公钥**以 AES-256-GCM 密文内置，
  正常安装**不需要配置任何授权服务器地址**。
- 首次使用：登录后进入「设置 → 安全与日志 → 在线授权」，输入授权码激活即可。
- 验证节奏（客户端自动执行，无需配置）：
  - 未激活时每 **5 分钟**验证一次；已激活后每 **12 小时**验证一次
  - 发现没有激活码 / 激活码失效（被删、吊销、过期、停用）→ 立即停用受限功能
    （同步 / STRM / 刮削；「我的云盘」仍可用）
  - 主服务器验证失败 → 延时 30 秒重试 2 次 → 仍失败则转备用服务器验证 2 次（每次延时 30 秒）
  - 主备均因服务器问题不可达 → 1 小时后再次验证；连续 24 小时不可达才禁用功能
- 授权受限的功能接口：`/api/rules`、`/api/tasks`、`/api/strm`、`/api/scrape`、
  `/api/intake`、`/__play`。
- 需要覆盖时可在 `.env` 里设置 `LICENSE_SERVER` / `LICENSE_BACKUP_SERVER` /
  `LICENSE_KEY` / `LICENSE_PUBLIC_KEY`（环境变量优先于内置值）。
- 授权状态可在界面查看：有效 / 未激活 / 已失效 / 服务器不可达 / 宽限期。

---

## 升级与回滚

```sh
cd guangya-sync-1.2.77
docker compose down
docker load -i guangya-sync-<新版本>-image.tar.gz
# 把 .env 的 APP_VERSION 改成新版本号（或直接改 docker-compose.yml 的镜像 tag）
docker compose up -d
```

数据在 Docker 命名卷里（`<项目名>_guangya-data`，默认 `guangya-sync_guangya-data`），
升级不会丢数据。

**回滚**：把 `.env` 的 `APP_VERSION` 改回旧版本号，`docker compose up -d`
（旧镜像还在本机 `docker images` 里即可）。

---

## 备份与迁移

- **应用内备份（推荐）**：「设置 → 版本与备份 → 备份」，导出 `guangya-backup-YYYYMMDD-HHMMSS.gybk`
  （单个文件，AES-256-GCM 加密，含数据库与配置）。
- **整卷备份**：

```sh
docker run --rm -v guangya-sync_guangya-data:/data -v "$PWD":/backup alpine \
  tar czf /backup/guangya-data-$(date +%F).tar.gz -C /data .
```

- **恢复**：解压回卷，或在「设置 → 版本与备份」里导入 `.gybk`。

---

## 安全与防破解说明

- 镜像内**没有 `.py` 源码、没有 `.pyc`**：全部 68 个模块编译为 Cython 原生扩展（`.so`），
  构建期 `strip --strip-all` 去掉调试信息与符号表、编译期关闭 docstring 输出；
  构建阶段 `find -name '*.py' -delete`。
- 授权服务器地址、备用地址、Ed25519 公钥以 **AES-256-GCM 密文**内置于 `app._sealed`，
  镜像内搜索不到明文域名/IP/公钥；源码/仓库里也 grep 不到。
- 授权校验要求服务端签名的票据 + 短期运行时令牌，客户端本地改配置无法伪造授权。
- 容器以非 root（默认 `10001:10001`）运行，`no-new-privileges:true`，镜像内没有提权入口。
- 接口文档默认关闭（`/api/docs` 需 `ENABLE_API_DOCS=1` 才开）。
- ⚠️ 诚实说明：任何纯客户端软件都无法做到「绝对不可破解」——本地解密材料最终在客户端，
  逆向只是难度问题。本项目目标是**提高篡改门槛、避免明文泄露密钥**，而不是绝对防护。
- 请勿将授权码、`.env`、`data/` 目录提交到公开仓库。

---

## 常见问题（FAQ）

**Q：容器起不来，日志说「目录不可写」/ `unable to open database file`？**
容器以非 root 运行（默认 `10001:10001`）。宿主机上的 `./sync_folder` 属主不对就会被拒。
处理：`sudo chown -R 10001:10001 ./sync_folder`，或在 `.env` 里把 `APP_UID` / `APP_GID`
改成你的 uid/gid（`id -u` / `id -g`），再 `docker compose up -d`。

**Q：Unraid 上 STRM 目录「有时候」Permission denied？**
Unraid 共享归属是 `nobody:users(99:100)`。在 `.env` 设 `APP_UID=99`、`APP_GID=100`、
`UMASK=000`（或 `002`），然后 `docker compose up -d --force-recreate`。

**Q：8080 被占用了？**
改 `.env` 的 `WEB_PORT=18080`，`docker compose up -d`。

**Q：容器内存涨到 3G 被杀 / 重启？**
compose 默认限制 `mem_limit: 3g`（防止拖垮宿主）。同步大文件时可适当调高（改 compose 的
`mem_limit`/`memswap_limit`）。限制后 docker 会回收而不是让内核 OOM 杀宿主机服务。

**Q：升级后所有任务/设置没了？**
数据在命名卷里，升级只换镜像。确认没有误删卷：`docker volume ls | grep guangya`。
若你要换机器：先按「备份与迁移」备份。

**Q：授权显示「授权服务器不可达」？**
主备均连续 24 小时不可达才会禁用功能；期间业务不受影响。检查宿主网络/代理后，
在「设置 → 在线授权」点重新校验，或等下一次自动验证。

**Q：怎么改密码 / 账号？**
「设置 → 账号与角色」。首次启动用 `.env` 里的 `ADMIN_USERNAME`/`ADMIN_PASSWORD`。

**Q：能否不装 Docker 直接跑？**
本仓库只发布 Docker 成品（无可运行源码）。如需源码构建请联系作者。

---

## 免责声明

- 本项目仅供学习与个人使用，请遵守光鸭云盘的服务条款与当地法律法规。
- 使用本工具产生的任何数据丢失、账号风险或法律问题，由使用者自行承担。
- 本项目与光鸭云盘官方无关，未获官方背书。

---

## 版本历史

见 [CHANGELOG.md](CHANGELOG.md)。
