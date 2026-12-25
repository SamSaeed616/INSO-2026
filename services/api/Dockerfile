# Build from the repository root; the npm lockfile covers the API workspace.
FROM node:22-slim AS build
WORKDIR /app
COPY package.json package-lock.json ./
COPY services/api/package.json services/api/
RUN npm ci
COPY services/api/tsconfig.json services/api/drizzle.config.ts services/api/
COPY services/api/src services/api/src
COPY services/api/scripts services/api/scripts
WORKDIR /app/services/api
RUN npm run build

FROM build AS production-deps
WORKDIR /app
RUN npm prune --omit=dev

FROM node:22-slim AS runtime
ENV NODE_ENV=production PORT=8787 STORAGE_LOCAL_DIR=/app/storage/uploads
WORKDIR /app/services/api
COPY --from=production-deps /app/node_modules /app/node_modules
COPY --from=build /app/services/api/package.json ./
COPY --from=build /app/services/api/dist ./dist
RUN mkdir -p /app/storage/uploads && chown node:node /app/storage/uploads
USER node
EXPOSE 8787
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s \
  CMD node -e "fetch('http://127.0.0.1:8787/api/health').then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"
CMD ["node", "dist/server.js"]
