#!/bin/sh
set -e

# 首次启动自动补全 plugins、data、config 目录中的内置文件（适合宿主机空目录挂载）
for base in plugins data config; do
  mkdir -p "/app/$base"
  if [ -d "/app/${base}_builtin" ]; then
    for item in "/app/${base}_builtin"/*; do
      [ -e "$item" ] || continue
      name=$(basename "$item")
      if [ ! -e "/app/$base/$name" ]; then
        cp -a "$item" "/app/$base/$name"
      fi
    done
  fi
done

# 如启用本地 Redis 则先以后台模式启动
if [ "${START_REDIS:-true}" = "true" ]; then
  redis-server --daemonize yes
fi

exec "$@"
