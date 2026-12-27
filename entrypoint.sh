#!/bin/sh
set -e

# 首次启动自动补全 plugins、data、config 目录中的内置文件（适合宿主机空目录挂载）
for base in plugins data config; do
  mkdir -p "/app/$base"
  if [ -d "/app/${base}_builtin" ]; then
    for item in "/app/${base}_builtin"/* "/app/${base}_builtin"/.[!.]* "/app/${base}_builtin"/..?*; do
      [ -e "$item" ] || continue
      name=$(basename "$item")
      if [ ! -e "/app/$base/$name" ]; then
        cp -a "$item" "/app/$base/$name"
      fi
    done
  fi
done

# miao-plugin 体积较大，改为运行时检测挂载目录不存在时再从 Git 拉取
if [ "${INSTALL_MIAO:-true}" = "true" ] && [ ! -d "/app/plugins/miao-plugin" ]; then
  echo "[entrypoint] 检测到缺少 miao-plugin，正在从 ${MIAO_REPO:-https://github.com/yoimiya-kokomi/miao-plugin.git} 拉取..."
  rm -rf /app/plugins/.miao-plugin.tmp
  if git clone --depth 1 "${MIAO_REPO:-https://github.com/yoimiya-kokomi/miao-plugin.git}" /app/plugins/.miao-plugin.tmp; then
    mv /app/plugins/.miao-plugin.tmp /app/plugins/miao-plugin
    if [ -f "/app/plugins/miao-plugin/package.json" ]; then
      echo "[entrypoint] 正在安装 miao-plugin 依赖..."
      pnpm install --prod || echo "[entrypoint] 警告：miao-plugin 依赖安装失败，请检查网络后重试"
    fi
  else
    rm -rf /app/plugins/.miao-plugin.tmp
    echo "[entrypoint] 警告：miao-plugin 拉取失败，已跳过（下次启动将重试）"
  fi
fi

# 如启用本地 Redis 则先以后台模式启动
if [ "${START_REDIS:-true}" = "true" ]; then
  redis-server --daemonize yes
fi

exec "$@"
