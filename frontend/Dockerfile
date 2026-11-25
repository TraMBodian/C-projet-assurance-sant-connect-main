# ============================================================
# frontend/Dockerfile — Production (Node.js static server)
# Alternative à nginx: utilise `serve` package
# ============================================================

# ---- Build Stage ----
FROM node:20-alpine AS build

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

COPY . .
RUN npm run build

# ---- Runtime Stage ----
FROM node:20-alpine

WORKDIR /app

# Install serve globally
RUN npm install -g serve

# Copy built assets
COPY --from=build /app/dist ./dist

# Non-root user (UID 1001 to avoid conflict with node user)
RUN addgroup -g 1001 -S appgroup && \
    adduser -u 1001 -S appuser -G appgroup && \
    chown -R appuser:appgroup /app

USER appuser

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD wget -q --spider http://localhost:3000 || exit 1

# Serve static files with SPA fallback
CMD ["serve", "-s", "dist", "-l", "3000", "--single"]