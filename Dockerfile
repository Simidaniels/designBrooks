# syntax = docker/dockerfile:1
# Adjust NODE_VERSION as desired
ARG NODE_VERSION=20
FROM node:${NODE_VERSION}-slim AS base

# Next.js/Prisma app lives here
WORKDIR /app

# Set production environment
ENV NODE_ENV="production"

# Copy prisma schema early so postinstall can find it
COPY prisma ./prisma

# Copy package files
COPY package-lock.json package.json ./

# Throw-away build stage for Render
FROM base AS build

# Install node modules (postinstall will run prisma generate with schema available)
RUN npm ci --include=dev

# Generate Prisma Client (schema already copied)
RUN npx prisma generate

# Copy application code
COPY . .

# Build application
RUN npx next build

# Start the server by default
# Note: removed npm prune to preserve .next build artifacts
# Node modules kept for runtime compatibility

# Final stage for app image
FROM base

# Install packages needed for deployment
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y openssl && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Copy built application
COPY --from=build /app /app

# Ensure public directory and PDF.js worker exist
RUN mkdir -p public && \
    node -e "const fs=require('fs');const p=require('path');fs.mkdirSync(p.join('public'),{recursive:true});fs.copyFileSync(p.join('node_modules','pdfjs-dist','build','pdf.worker.min.mjs'),p.join('public','pdf.worker.min.mjs'))"

# Expose the port Next.js listens on
EXPOSE 3000

# Start the server by default
CMD ["npm", "start"]