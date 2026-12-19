FROM node:20-alpine AS builder

WORKDIR /app

# Copie des fichiers de dépendances
COPY package*.json ./

# Installation propre des dépendances (devDependencies incluses pour le build)
RUN npm ci

# Copie du code source
COPY tsconfig.json ./
COPY src/ ./src/

# Compilation TypeScript
RUN npm run build

# ─────────────────────────────────────────────────────────────────────────────
# Phase de production
FROM node:20-alpine

WORKDIR /app

# On installe uniquement les dépendances de production
COPY package*.json ./
RUN npm ci --omit=dev

# On copie le code compilé depuis le builder
COPY --from=builder /app/dist ./dist

# On expose le port (pour Express et Socket.IO)
EXPOSE 3000

# Commande de démarrage
CMD ["node", "dist/index.js"]
