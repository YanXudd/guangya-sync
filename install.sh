#!/bin/sh
# 光鸭同步助手 1.2.76 成品一键安装（无需 Dockerfile / 源码，直接用预构建镜像）
#   1) docker load -i guangya-sync-1.2.76-image.tar.gz
#   2) 生成 .env（没改默认值，请改 ADMIN_PASSWORD！）
#   3) docker compose up -d
# 注意：在线授权服务器的账号 + 密码已加密内置在镜像里，无需配置授权服务器地址；
#      首次启动后在网页「在线授权」卡片里输入授权码即可激活。
set -eu
cd "$(dirname "$0")"

command -v docker >/dev/null 2>&1 || { echo "找不到 docker，请先安装 Docker + docker compose"; exit 1; }
if docker compose version >/dev/null 2>&1; then DC="docker compose"; elif command -v docker-compose >/dev/null 2>&1; then DC="docker-compose"; else echo "找不到 docker compose"; exit 1; fi

echo "==> 1/3 导入镜像 guangya-sync:1.2.76 ..."
docker load -i guangya-sync-1.2.76-image.tar.gz

echo "==> 2/3 准备 .env ..."
if [ ! -f .env ]; then
  cp .env.example .env
  # 随机生成一个初始登录密码，避免默认 adminadmin 被扫
  NEWPW=$(python3 -c 'import secrets;print(secrets.token_urlsafe(9))' 2>/dev/null || date +%s%N | sha256sum | cut -c1-14)
  sed -i.bak "s/^ADMIN_PASSWORD=.*/ADMIN_PASSWORD=${NEWPW}/" .env && rm -f .env.bak
  echo "   已生成 .env，网页管理员密码：${NEWPW}（账号 admin；请自己改）"
else
  echo "   已存在 .env，保留不动"
fi

echo "==> 3/3 准备同步目录并启动容器 ..."
mkdir -p sync_folder
# 容器以 APP_UID:APP_GID（默认 10001:10001）运行；宿主上刚建的 sync_folder 属主是当前用户，
# 归属不对会报「目录不可写」并拒绝启动（程序不会退回 root）。
UID_RUN=$(sed -n 's/^APP_UID=//p' .env 2>/dev/null | tr -d '\r' | grep -E '^[0-9]+$' || echo 10001)
GID_RUN=$(sed -n 's/^APP_GID=//p' .env 2>/dev/null | tr -d '\r' | grep -E '^[0-9]+$' || echo "$UID_RUN")
if [ "$(id -u)" = "0" ]; then
  chown -R "${UID_RUN}:${GID_RUN}" sync_folder || true
else
  chown -R "${UID_RUN}:${GID_RUN}" sync_folder 2>/dev/null || sudo chown -R "${UID_RUN}:${GID_RUN}" sync_folder 2>/dev/null || true
fi
$DC up -d
echo
echo "完成。打开：http://<宿主机IP>:$(sed -n 's/^WEB_PORT=//p' .env | tr -d '\r' | head -1 | grep . || echo 8080)"
echo "在线授权：设置 → 在线授权，把授权码填进去激活（主备授权服务器已内置，无需配置）。"
