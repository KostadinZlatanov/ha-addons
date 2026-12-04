ARG BUILD_FROM=python:3.11-slim-bookworm
FROM ${BUILD_FROM}

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN apt-get update && apt-get install -y --no-install-recommends \
        git \
        curl \
        jq \
        ffmpeg \
        libgl1 \
        libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
RUN git clone --depth 1 https://github.com/adnanakil/nightlight.git /app \
    && pip install --no-cache-dir -r /app/requirements.txt \
    && pip install --no-cache-dir --no-deps -e /app

# Patch only frontend JS/HTML /api/ URLs in web.py (keep Flask @app.route('/...') intact)
RUN python3 -c "p='/app/nightlight/web.py'; s=open(p).read(); s=s.replace(\"fetch('/api/\", \"fetch('api/\").replace('src=\"/api/debug.jpg', 'src=\"api/debug.jpg').replace(\"'/api/debug.jpg?\", \"'api/debug.jpg?\"); open(p,'w').write(s)"

COPY run.sh /run.sh
RUN chmod +x /run.sh

CMD ["/run.sh"]
