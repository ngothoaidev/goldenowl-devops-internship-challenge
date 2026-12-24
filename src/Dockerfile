# syntax=docker/dockerfile:1

# Stage 1: install production dependencies only
FROM node:24-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

# Stage 2: minimal runtime, without npm or yarn
FROM alpine:3.24
RUN apk upgrade --no-cache \
    && apk add --no-cache nodejs tini \
    && addgroup -S -g 1001 app \
    && adduser -S -u 1001 -G app app
WORKDIR /app
ENV NODE_ENV=production
COPY --from=deps /app/node_modules ./node_modules
COPY package.json index.js ./
COPY routes ./routes
COPY server ./server
USER 1001
EXPOSE 3000
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["node", "index.js"]
