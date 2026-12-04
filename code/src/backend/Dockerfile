FROM node:22-alpine

WORKDIR /app

COPY package*.json ./
RUN npm ci --omit=dev

COPY src ./src

RUN mkdir -p /app/data && chmod 777 /app/data

ENV PORT=5000
ENV NODE_ENV=production
EXPOSE 5000

CMD ["sh", "-c", "node src/db/seed.js && node src/server.js"]
