FROM ghcr.io/shamilhabeebnelli/moss:33f8d859c308045a2faaa5e43c88a05c270ce7b3

RUN apk add --no-cache tesseract-ocr tesseract-ocr-data-eng tesseract-ocr-data-mal poppler-utils

COPY . /app/cvbot

WORKDIR /app/cvbot

CMD ["bot/main.moss"]
