# Obsidian MCP server — small, single-process Node image.
# Node 24 LTS (supported to 2028-04). Node 20 reached end of life and no longer
# gets security fixes. The floating `24-alpine` tag picks up new 24.x patch
# releases each time the image is rebuilt (the workflow builds with --pull).
FROM node:24-alpine

# git is used for the optional local version-history feature.
RUN apk add --no-cache git

WORKDIR /app

# Install production deps first for better layer caching. `npm ci` installs
# exactly what package-lock.json pins, so every build gets the same versions.
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund && npm cache clean --force

# App source.
COPY server.js vault.js git.js oauth.js bases.js ./

# Mount points (bind-mounted at runtime via docker-compose).
#   /vault  -> your Obsidian vault (read-write)
#   /data   -> persistent audit log + OAuth client/token store
RUN mkdir -p /vault /data

ENV NODE_ENV=production \
    PORT=8787 \
    VAULT_PATH=/vault \
    AUDIT_LOG_PATH=/data/audit.log \
    GIT_VERSIONING=false \
    GIT_AUTHOR_NAME=obsidian-mcp \
    GIT_AUTHOR_EMAIL=obsidian-mcp@localhost \
    GIT_SNAPSHOT_MINUTES=0

EXPOSE 8787

# Container-level health check hitting the unauthenticated /health route.
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1:8787/health || exit 1

CMD ["node", "server.js"]
