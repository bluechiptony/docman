# # Multi-stage build for Next.js
# FROM node:20-alpine AS builder

# WORKDIR /app

# # Copy package files
# COPY package.json pnpm-lock.yaml ./

# # Install pnpm globally and set store location
# RUN npm install -g pnpm && \
#     pnpm config set store-dir /app/.pnpm-store && \
#     pnpm install --frozen-lockfile

# # Copy source code
# COPY . .

# # Build Next.js application
# RUN pnpm run build

# # Production stage
# FROM node:20-alpine

# WORKDIR /app

# # Install pnpm and set store location
# RUN npm install -g pnpm && \
#     pnpm config set store-dir /app/.pnpm-store

# # Copy package files
# COPY package.json pnpm-lock.yaml ./

# # Install production dependencies only
# RUN pnpm install --prod --frozen-lockfile

# # Copy built application
# COPY --from=builder /app/.next ./.next
# COPY --from=builder /app/public ./public
# COPY --from=builder /app/next.config.ts ./next.config.ts

# # Expose port
# EXPOSE 3000

# # Start application
# CMD ["pnpm", "start"]



# ---------- deps ----------
FROM node:22-alpine AS deps
WORKDIR /app

RUN corepack enable && corepack prepare pnpm@10.32.1 --activate

COPY package.json pnpm-lock.yaml .npmrc ./
RUN pnpm install --frozen-lockfile

# ---------- builder ----------
FROM node:22-alpine AS builder
WORKDIR /app

ARG NEXT_PUBLIC_API_URL

RUN corepack enable && corepack prepare pnpm@10.32.1 --activate

COPY --from=deps /app/node_modules ./node_modules
COPY . .

ENV NEXT_TELEMETRY_DISABLED=1
ENV NEXT_PUBLIC_API_URL=${NEXT_PUBLIC_API_URL}
RUN pnpm build

# ---------- runner ----------
FROM node:22-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1

COPY --from=builder /app/.next ./.next
COPY --from=builder /app/public ./public
COPY --from=builder /app/package.json ./package.json
COPY --from=builder /app/node_modules ./node_modules

# Keep application files root-owned; only the runtime cache needs writes.
RUN mkdir -p /app/.next/cache && chown node:node /app/.next/cache
USER node

EXPOSE 3000

CMD ["node", "node_modules/next/dist/bin/next", "start"]
