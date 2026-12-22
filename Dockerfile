FROM node:22-alpine

ARG MOSS_SHA=baffd84188e2a4c07f8100f73c5b4b82c9d8a8ce

RUN apk add --no-cache tesseract-ocr tesseract-ocr-data-eng tesseract-ocr-data-mal poppler-utils

RUN mkdir -p /app/moss && wget -qO- https://codeload.github.com/shamilhabeebnelli/moss/tar.gz/${MOSS_SHA} | tar -xz -C /app/moss --strip-components=1

COPY . /app/cvbot

WORKDIR /app/cvbot

ENV NODE_ENV=production

CMD ["node", "/app/moss/bin/moss.js", "bot/main.moss"]
