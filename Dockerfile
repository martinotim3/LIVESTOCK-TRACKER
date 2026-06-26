# ── Stage 1: Build Flutter Web ────────────────────────────────────────────────
FROM ghcr.io/cirruslabs/flutter:stable AS flutter-builder

WORKDIR /app

# Cache pub dependencies separately from source
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

# Copy source and build
COPY . .
RUN flutter build web --release

# ── Stage 2: Serve (reuse cached flutter image — avoids Docker Hub DNS issues) ─
FROM ghcr.io/cirruslabs/flutter:stable AS web-server

COPY --from=flutter-builder /app/build/web /srv/web

WORKDIR /srv/web

EXPOSE 8080

CMD ["python3", "-m", "http.server", "8080"]
