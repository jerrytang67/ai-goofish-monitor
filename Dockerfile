# Build args allow using regional mirrors for base images / package registries.
ARG NODE_IMAGE=node:22-alpine
ARG RUNTIME_IMAGE=ghcr.io/usagi-org/ai-goofish-base:latest

# Stage 1: Build the Vue application
FROM ${NODE_IMAGE} AS frontend-builder
WORKDIR /web-ui
ARG NPM_REGISTRY=https://registry.npmjs.org
COPY web-ui/package*.json ./
RUN npm ci --registry=${NPM_REGISTRY}
COPY web-ui/ .
RUN npm run build

# Stage 2: Final runtime image
# RUNTIME_IMAGE provides Python deps, system libraries and Playwright Chromium
# (built from Dockerfile.base, same as Dockerfile.release).
FROM ${RUNTIME_IMAGE}

WORKDIR /app
ENV DEBIAN_FRONTEND=noninteractive \
    VIRTUAL_ENV=/opt/venv \
    PATH="/opt/venv/bin:$PATH" \
    PYTHONUNBUFFERED=1 \
    RUNNING_IN_DOCKER=true \
    PLAYWRIGHT_BROWSERS_PATH=/ms-playwright \
    TZ=Asia/Shanghai

COPY --from=frontend-builder /dist /app/dist

COPY src /app/src
COPY spider_v2.py /app/spider_v2.py
COPY prompts /app/prompts
COPY static /app/static
COPY config.json.example /app/config.json.example

RUN mkdir -p /app/data /app/state /app/logs /app/images /app/jsonl /app/price_history

EXPOSE 8000

USER root

ENTRYPOINT ["tini", "--"]

CMD ["python", "-m", "src.app"]
