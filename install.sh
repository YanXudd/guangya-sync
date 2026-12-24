#!/bin/sh
# 光鸭同步助手 1.2.80 成品一键安装（无需 Dockerfile / 源码，直接用预构建镜像）
#   1) docker load -i guangya-sync-1.2.80-image.tar.gz
#   2) 生成 .env（默认参数即可直接跑，按需改 6 个参数）
#   3) docker compose up -d
#
# 默认登录账号：admin   默认密码：adminadmin（装好后请第一时间在界面里改掉）
# 在线授权服务器地址/备用地址/公钥已密文内置，无需配置；
# 首次启动后在网页「设置 → 安全与日志 → 在线授权」输入授权码即可激活。
set -eu
cd "$(dirname "$0")"

VER=1.2.80
IMG="guangya-sync-${VER}-image.tar.gz"

command -v docker >/dev/null 2>&1 || { echo "找不到 docker，请先安装 Docker + docker compose"; exit 1; }
if docker compose version >/dev/null 2>&1; then DC="docker compose"; elif command -v docker-compose >/dev/null 2>&1; then DC="docker-compose"; else echo "找不到 docker compose"; exit 1; fi

if [ ! -f "$IMG" ]; then
  echo "找不到镜像文件 $IMG —— 请先在 Releases 页面下载 guangya-sync-${VER}-release.tar.gz 并解压到当前目录"
  exit 1
fi

echo "==> 1/3 导入镜像 guangya-sync:${VER} ..."
docker load -i "$IMG"

echo "==> 2/3 准备 .env ..."
if [ ! -f .env ]; then
  cp .env.example .env
  sed -i.bak "s/^APP_VERSION=.*/APP_VERSION=${VER}/" .env 2>/dev/null || true
  rm -f .env.bak
  echo "   已生成 .env（默认参数即可用；可按需改 WEB_PORT / TZ / DATA_PATH / SYNC_PATH / STRM_PATH / UMASK）"
else
  echo "   已存在 .env，保留不动"
fi

echo "==> 3/3 准备目录并启动容器 ..."
# 三个挂载目录（.env 里的 DATA_PATH / SYNC_PATH / STRM_PATH，缺省用 ./data 等）
_envval() { sed -n "s/^$1=//p" .env 2>/dev/null | tr -d '\r' | head -1; }
for key in DATA_PATH SYNC_PATH STRM_PATH; do
  val=$(_envval "$key")
  [ -n "$val" ] || continue
  mkdir -p "$val" 2>/dev/null || echo "   提示：$val 无法自动创建，请确认它存在且可访问"
done
# 宿主机目录归属由容器入口脚本自动对齐到 APP_UID:APP_GID（默认 10001:10001），
# 不需要手工 chown。
$DC up -d
echo
echo "完成。打开：http://<宿主机IP>:$(sed -n 's/^WEB_PORT=//p' .env | tr -d '\r' | head -1 | grep . || echo 8080)"
echo "默认登录账号：admin    默认密码：adminadmin（请登录后第一时间在「设置 → 账号与角色」改掉）"
echo "在线授权：设置 → 安全与日志 → 在线授权，把授权码填进去激活（主备授权服务器已内置，无需配置）。"
echo "详细说明：README.md、docs/DOCKER.md、docs/CONFIG.md"
