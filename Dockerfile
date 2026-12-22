FROM node:22-alpine

RUN apk add --no-cache git

WORKDIR /app

RUN git clone https://github.com/shamilhabeebnelli/moss.git /app/moss \
 && cd /app/moss \
 && git checkout cb71fbd

COPY . /app/cvbot

WORKDIR /app/cvbot

ENV NODE_ENV=production

CMD ["node", "/app/moss/bin/moss.js", "bot/main.moss"]
