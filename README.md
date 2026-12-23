# 光鸭同步助手（guangya-sync）

把本地文件夹**自动、增量、可靠地**同步到 [光鸭云盘](https://www.guangyapan.com) 的 Docker 应用。
带响应式 Web 控制台（实时进度、任务历史、日志、策略配置），一条 `docker compose up -d` 即可运行。

> 本仓库**只发布成品**（预构建 Docker 镜像 + 部署文件），**不包含源码**。
> 镜像内只有编译产物（Cython 原生扩展 `.so` + `.pyc` 字节码，无 `.py` 源码），
> 授权服务器地址与签名公钥以 AES-256-GCM 密文内置。

---

## 功能特性

- **自动同步**：watchdog/inotify 实时事件 + 定时轮询兜底，本地新增/修改自动上传
- **秒传（零字节入库）**：上传前算 MD5，光鸭资源库命中即直接入库，不传字节
- **断点续传**：分片上传现场落 SQLite，重启后只补缺失分片
- **可靠传输**：指数退避重试、全局限速、并发闸门热调整、上传前体积校验
- **四种同步策略**：本地删→云端保留/同步删、云端删→本地保留/同步删、上传即删本地、冲突覆盖/改名/跳过
- **STRM 生成**：为 Emby/Jellyfin 生成 `.strm` 文件（可选）
- **云端管理**：网盘式界面浏览/搜索/复制/移动/改名/删除/分享/转存
- **通知通道**：钉钉 / 飞书 / 企业微信 / Telegram / Server酱 / 自定义 Webhook
- **多账号与限速**：多光鸭账号、下载/上传限速、限时窗口策略
- **在线授权**：主备授权服务器 + 授权码激活 + 短期运行时令牌门禁

---

## 安装

### 方式一：一键脚本（推荐）

1. 到 [Releases](../../releases) 下载 `guangya-sync-1.2.75-release.tar.gz` 并解压
2. 执行：

```sh
tar xzf guangya-sync-1.2.75-release.tar.gz && cd guangya-sync-1.2.75
sh install.sh
```

### 方式二：手动

```sh
docker load -i guangya-sync-1.2.75-image.tar.gz
cp .env.example .env          # 务必改掉 ADMIN_PASSWORD（默认 adminadmin）
docker compose up -d
```

打开 `http://<宿主机IP>:8080`（端口由 `.env` 的 `WEB_PORT` 决定）。

> 首次登录：账号 `admin`，密码是 `.env` 里的 `ADMIN_PASSWORD`（一键脚本会随机生成并打印）。
> 装好后第一件事请改密码。

---

## 首次使用（三步）

1. **登录光鸭账号** → 「设置 → 光鸭账号」填手机号收验证码登录
2. **新建自动同步** → 「自动同步 → ＋ 新建自动同步」，选本地文件夹 → 选云盘文件夹 → 选同步方式（默认「只上传备份」，最安全）
3. **激活授权** → 「设置 → 在线授权」输入授权码

---

## 在线授权

- 发行版已把**主/备授权服务器地址**与 **Ed25519 签名公钥**以 AES-256-GCM 密文内置，
  正常安装**不需要配置任何授权服务器地址**。
- **故障切换**：主服务器连续不可达满 24 小时才切备用，主恢复后自动切回。
- 需要覆盖时可在 `.env` 里设置 `LICENSE_SERVER` / `LICENSE_BACKUP_SERVER` /
  `LICENSE_KEY` / `LICENSE_PUBLIC_KEY`（环境变量优先于内置值）。
- 授权状态可在界面查看：有效 / 未激活 / 已失效 / 宽限期。

---

## 升级

```sh
docker compose down
docker load -i guangya-sync-<新版本>-image.tar.gz
# 把 .env 的 APP_VERSION 或 docker-compose.yml 的镜像 tag 改成新版本号
docker compose up -d
```

数据在 Docker 命名卷 `guangya-sync_guangya-data`（SQLite + 日志），升级不丢数据。
备份：`docker cp guangya-sync:/app/data ./data-backup`。

---

## 数据与挂载

| 路径 | 说明 |
|---|---|
| `guangya-sync_guangya-data:/app/data` | SQLite 数据库 + 日志（命名卷，持久化） |
| `./sync_folder:/app/sync_folder` | 默认同步目录（把要同步的文件放这里） |
| `/app/sync_folder/<子目录>` | 可再挂载 NAS/其它目录，在界面里为每个挂载点建规则 |

> 容器以非 root（默认 `10001:10001`）运行，宿主机目录属主不对会报「目录不可写」，
> 用 `APP_UID` / `APP_GID` 改成你的 UID/GID，或 `chown` 宿主机目录。

---

## 安全与防破解说明

- 镜像内**没有 `.py` 源码**：授权/门禁模块与核心业务模块编译为 Cython 原生扩展（`.so`），
  其余为 `.pyc` 字节码；构建阶段执行 `find -name '*.py' -delete`。
- 授权服务器地址、备用地址、Ed25519 公钥以 **AES-256-GCM 密文**内置于 `app._sealed`，
  镜像内搜索不到明文域名/IP/公钥。
- 授权校验要求服务端签名的票据 + 短期运行时令牌，客户端本地改配置无法伪造授权。
- ⚠️ 诚实说明：任何纯客户端软件都无法做到「绝对不可破解」——本地解密材料最终在客户端，
  逆向只是难度问题。本项目目标是**提高篡改门槛、避免明文泄露密钥**，而不是绝对防护。
- 请勿将授权码、`.env`、`data/` 目录提交到公开仓库。

---

## 免责声明

- 本项目仅供学习与个人使用，请遵守光鸭云盘的服务条款与当地法律法规。
- 使用本工具产生的任何数据丢失、账号风险或法律问题，由使用者自行承担。
- 本项目与光鸭云盘官方无关，未获官方背书。

---

## 版本历史

- **1.2.75**：加密加固——核心业务模块（main/services/engine/queue/strm/guangya）也编译为 Cython 原生扩展（共 10 个 `.so`）
- **1.2.74**：重复任务去重修复；限额时 auto 模式直接走云添加
- **1.2.73**：在线授权运行时令牌门禁
- **1.2.57**：STRM、云端管理、多账号等
