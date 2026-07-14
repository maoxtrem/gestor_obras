FROM node:20-alpine

WORKDIR /deps

COPY app/package*.json ./

RUN npm ci
 
WORKDIR /app

COPY config/docker/start-next.sh /usr/local/bin/start-next.sh

RUN chmod +x /usr/local/bin/start-next.sh

EXPOSE 3000
