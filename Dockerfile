############################
# 1. Dependencies stage
############################
FROM node:20-alpine AS deps
WORKDIR /app

# Install system deps if needed (safe default)
RUN apk add --no-cache libc6-compat

# Copy only dependency manifests
COPY package.json package-lock.json* ./

# Install dependencies (including dev for build)
RUN npm install

############################
# 2. Build stage
############################
FROM node:20-alpine AS builder
WORKDIR /app

# Copy dependencies
COPY --from=deps /app/node_modules ./node_modules
COPY package.json tsconfig.json ./

# Copy source
COPY src ./src

# Build TypeScript
RUN npm run build

# Remove dev dependencies after build
RUN npm prune --omit=dev

############################
# 3. Production runtime
############################
FROM node:20-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV PORT=4000

# Create non-root user
RUN addgroup -g 1001 nodejs \
  && adduser -D -u 1001 -G nodejs appuser

# Copy only required runtime files
COPY --from=builder --chown=appuser:nodejs /app/node_modules ./node_modules
COPY --from=builder --chown=appuser:nodejs /app/dist ./dist
COPY --from=builder --chown=appuser:nodejs /app/package.json ./package.json

USER appuser

EXPOSE 4000

CMD ["node", "dist/index.js"]
