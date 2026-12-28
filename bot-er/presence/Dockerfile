FROM node:22-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY package.json ./
RUN npm install --omit=dev --no-audit --no-fund
COPY eilat/package.json eilat/package-lock.json ./eilat/
RUN cd eilat && npm ci --omit=dev --no-audit --no-fund
COPY . .
CMD ["node", "worker.js"]
