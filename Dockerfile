FROM node:20-alpine AS builder

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci --include=dev

COPY . .

# Set production environment
ENV NODE_ENV=production

# Build the application
RUN npm run build

# ---- Production ----
FROM node:20-alpine AS production

WORKDIR /app

# Copy built output from builder
COPY --from=builder /app/.next ./.next
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/package.json ./package.json
COPY --from=builder /app/prisma ./prisma
COPY --from=builder /app/public ./public
COPY --from=builder /app/.env .env

# Install only production dependencies
RUN npm ci --omit=dev

# Ensure public directory and worker file exist
RUN mkdir -p public && \
    node -e "const fs=require('fs');const p=require('path');fs.mkdirSync(p.join('public'),{recursive:true});fs.copyFileSync(p.join('node_modules','pdfjs-dist','build','pdf.worker.min.mjs'),p.join('public','pdf.worker.min.mjs'))"

# Expose the port Next.js listens on
EXPOSE 3000

# Start the application — next start binds to 0.0.0.0:3000 by default in Next.js 13+
CMD ["npm", "start"]