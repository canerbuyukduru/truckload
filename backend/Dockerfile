# syntax=docker/dockerfile:1
FROM node:20-alpine

# dumb-init ile Linux sinyal (SIGTERM, SIGINT) yönetimini düzgün sağla
RUN apk add --no-cache dumb-init libc6-compat

WORKDIR /app

# Bağımlılık dosyalarını kopyala
COPY package*.json ./

# Temiz kurulum gerçekleştir
RUN npm ci

# Kaynak kodları ve konfigürasyonu kopyala
COPY tsconfig.json ./
COPY src/ ./src/

# Oturum ve log dizinlerini oluştur, node kullanıcısına yetki ver
RUN mkdir -p /app/auth /app/logs && chown -R node:node /app

USER node

ENV NODE_ENV=production

# dumb-init ile başlat (WhatsApp oturumunun güvenle kapanabilmesi için)
ENTRYPOINT ["/usr/bin/dumb-init", "--"]

CMD ["npm", "start"]
