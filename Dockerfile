# 阶段 1：构建前端
FROM node:24-alpine@sha256:da569d43a16b0fb87cfd57abdbf55e8bf7175a19683ebca4328bbddb68061a4c AS frontend-build
WORKDIR /app

COPY web/package*.json ./web/
RUN cd web && npm ci

COPY web/ ./web/
RUN cd web && npm run build

# 阶段 2：构建后端运行环境
# uv 二进制以 digest 固定；构建镜像时无需 pip
FROM ghcr.io/astral-sh/uv:0.13.10@sha256:a3ea1357342c1a4bf9a0c53a3deb1b55379aefa037338d8113d5771efa01774f AS uv

FROM python:3.12-slim@sha256:5b5fe805d367f8f5a359ded6ab2652b7f9a206453ee6ee789c0045ba6ec15016
WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PROJECT_ENVIRONMENT=/app/.venv \
    PATH="/app/.venv/bin:$PATH" \
    TZ=Asia/Shanghai \
    DEBIAN_FRONTEND=noninteractive

COPY --from=uv /uv /uvx /usr/local/bin/

ARG APT_MIRROR=""
RUN if [ -n "$APT_MIRROR" ]; then \
      sed -i "s@deb.debian.org@$APT_MIRROR@g" /etc/apt/sources.list.d/debian.sources ; \
    fi && \
    apt-get update && \
    apt-get install -y --no-install-recommends \
      libgl1 \
      libglib2.0-0 \
      ca-certificates \
      tzdata \
    && rm -rf /var/lib/apt/lists/*

COPY pyproject.toml uv.lock .python-version ./
ARG UV_INDEX_URL=""
RUN if [ -n "$UV_INDEX_URL" ]; then \
      UV_DEFAULT_INDEX="$UV_INDEX_URL" uv sync --frozen --no-dev ; \
    else \
      uv sync --frozen --no-dev ; \
    fi

# 应用文件直接以运行用户属主写入，避免后面再 chown 整棵树：
# overlay 层会把 chown 的每个文件重写一份，代价是 150MB 级别的体积。
# alembic.ini 必须放在 /app 根目录，供运行时 alembic upgrade head 读取
COPY --chown=10001:10001 alembic.ini ./alembic.ini
COPY --chown=10001:10001 server/ ./server/
COPY --chown=10001:10001 --from=frontend-build /app/web/dist ./web/dist

ARG DOWNLOAD_MODELS=0
RUN if [ "$DOWNLOAD_MODELS" = "1" ]; then \
      python -c "from server.util.CaptchaUtils import ensure_model_exists, MODEL_URLS; [ensure_model_exists(k,v) for k,v in MODEL_URLS.items()]" ; \
    fi

# 只有运行期需要写的目录交给运行用户，其余保持 root 只读
RUN useradd --create-home --uid 10001 --shell /usr/sbin/nologin appuser && \
    mkdir -p /app/server/images /app/server/models_onnx && \
    chown 10001:10001 /app/server/images /app/server/models_onnx

# 构建元数据必须放在所有依赖层之后：这些值每次构建都会变（BUILD_VERSION 精确到秒），
# 一旦出现在前面，后面的 apt / uv sync / COPY 层缓存会全部失效。
ARG BUILD_DATE=""
ARG BUILD_VERSION=""
ARG VCS_REF=""

LABEL org.opencontainers.image.created=$BUILD_DATE \
      org.opencontainers.image.version=$BUILD_VERSION \
      org.opencontainers.image.revision=$VCS_REF

USER appuser

EXPOSE 8147

HEALTHCHECK --interval=30s --timeout=10s --retries=3 --start-period=30s \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8147/healthz', timeout=5).read()" || exit 1

CMD ["uvicorn", "server.main:app", "--host", "0.0.0.0", "--port", "8147"]
