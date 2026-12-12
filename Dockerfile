# 基于 Node.js 24 Slim（TRSS-Yunzai 要求 Node.js >= 23.11）
FROM node:24-slim

# 支持在构建时通过 --build-arg 切换 Git 源（如 Gitee / 镜像源）
ARG YUNZAI_REPO=https://github.com/TimeRainStarSky/Yunzai.git
ARG GENSHIN_REPO=https://github.com/TimeRainStarSky/Yunzai-genshin.git
ARG MIAO_REPO=https://github.com/yoimiya-kokomi/miao-plugin.git
ARG GUOBA_REPO=https://github.com/guoba-yunzai/guoba-plugin.git

ENV TZ=Asia/Shanghai \
    PUPPETEER_SKIP_DOWNLOAD=true \
    PUPPETEER_EXECUTABLE_PATH=/usr/bin/chromium \
    START_REDIS=true

WORKDIR /app

# 安装 TRSS-Yunzai 运行所需的系统依赖：
# - git / curl / ca-certificates：拉取源码与插件更新
# - chromium & 中文字体/Emoji 字体：Puppeteer 截图渲染
# - ffmpeg：音视频与语音处理
# - redis-server：本地缓存与会话存储（也可通过 START_REDIS=false 使用外部 Redis）
# - python3 / make / g++：部分原生 Node 模块编译所需
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    git \
    chromium \
    ffmpeg \
    redis-server \
    fonts-wqy-zenhei \
    fonts-wqy-microhei \
    fonts-noto-color-emoji \
    python3 \
    make \
    g++ \
    && (apt-get install -y --no-install-recommends fonts-lxgw-wenkai || true) \
    && rm -rf /var/lib/apt/lists/*

# 安装 pnpm
RUN npm install -g pnpm

# 构建阶段实时从 Git 拉取 TRSS-Yunzai 主仓库及 genshin、miao-plugin、Guoba-Plugin 插件
RUN git clone --depth 1 "${YUNZAI_REPO}" /app \
    && git clone --depth 1 "${GENSHIN_REPO}" /app/plugins/genshin \
    && git clone --depth 1 "${MIAO_REPO}" /app/plugins/miao-plugin \
    && git clone --depth 1 "${GUOBA_REPO}" /app/plugins/Guoba-Plugin

# 安装项目及 workspace 插件依赖，并备份内置的 plugins、data、config 目录
RUN pnpm install --prod \
    && pnpm install --filter=guoba-plugin \
    && pnpm store prune \
    && mkdir -p /app/plugins /app/data /app/config \
    && cp -a /app/plugins /app/plugins_builtin \
    && cp -a /app/data /app/data_builtin \
    && cp -a /app/config /app/config_builtin

# 复制并配置启动脚本（兼容 Windows CRLF 换行符）
COPY entrypoint.sh /entrypoint.sh
RUN sed -i 's/\r$//' /entrypoint.sh && chmod +x /entrypoint.sh

# 暴露 TRSS-Yunzai 常用端口（2536 为默认 HTTP/WS 端口，50831 为锅巴插件常用端口）
EXPOSE 2536 50831

ENTRYPOINT ["/entrypoint.sh"]
CMD ["node", "."]
