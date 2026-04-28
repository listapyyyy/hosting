# ─────────────────────────────────────────────────────────────
# Stage 1: Build
# Using node:alpine as build stage to allow future JS tooling
# ─────────────────────────────────────────────────────────────
FROM node:20-alpine AS builder

WORKDIR /app

# Copy site source
COPY . .

# Placeholder for future build step (e.g. npm run build, vite, etc.)
# For now we just use static files as-is
RUN mkdir -p /app/dist && find . -maxdepth 1 -not -name '.' -not -name 'dist' -exec cp -r {} /app/dist/ \;

# ─────────────────────────────────────────────────────────────
# Stage 2: Serve
# Minimal nginx image for production
# ─────────────────────────────────────────────────────────────
FROM nginx:1.27-alpine AS runner

# Remove default nginx config
RUN rm /etc/nginx/conf.d/default.conf

# Copy custom nginx config
COPY nginx.conf /etc/nginx/conf.d/app.conf

# Copy built site from builder stage
COPY --from=builder /app/dist /usr/share/nginx/html

# Add non-root user for security
RUN addgroup -g 1001 -S appgroup && \
    adduser -u 1001 -S appuser -G appgroup && \
    chown -R appuser:appgroup /usr/share/nginx/html && \
    chown -R appuser:appgroup /var/cache/nginx && \
    chown -R appuser:appgroup /var/log/nginx && \
    touch /var/run/nginx.pid && \
    chown -R appuser:appgroup /var/run/nginx.pid

USER appuser

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD wget -qO- http://localhost:8080/health || exit 1

CMD ["nginx", "-g", "daemon off;"]