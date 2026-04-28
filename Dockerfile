# ─────────────────────────────────────────────────────────────
# Stage 1: Build (sama seperti sebelumnya)
# ─────────────────────────────────────────────────────────────
FROM node:20-alpine AS builder

WORKDIR /app

# Copy site source
COPY . .

# Salin semua file statis ke direktori dist
RUN mkdir -p /app/dist && find . -maxdepth 1 -not -name '.' -not -name 'dist' -exec cp -r {} /app/dist/ \;

# ─────────────────────────────────────────────────────────────
# Stage 2: Serve (menggunakan busybox httpd, bukan nginx)
# ─────────────────────────────────────────────────────────────
FROM alpine:3.19 AS runner

# Install busybox-extras untuk httpd (web server statis)
RUN apk add --no-cache busybox-extras

# Buat direktori untuk file statis
WORKDIR /var/www/html

# Copy built site dari builder
COPY --from=builder /app/dist /var/www/html

# Buat user non-root
RUN adduser -D -u 1001 appuser && chown -R appuser:appuser /var/www/html

# Switch ke non-root user
USER appuser

# Expose port 8080 (sesuai keinginan)
EXPOSE 8080

# Health check menggunakan wget
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD wget -qO- http://localhost:8080/ || exit 1

# Jalankan busybox httpd pada port 8080, di foreground, dengan root directory /var/www/html
CMD ["busybox", "httpd", "-f", "-p", "8080", "-h", "/var/www/html"]