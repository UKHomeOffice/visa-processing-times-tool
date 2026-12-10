# -----------------------------
# Stage 1: Builder
# -----------------------------
FROM 335721753278.dkr.ecr.eu-west-2.amazonaws.com/hof/hof-nodejs@sha256:61eedaaea5bf338ee8cebb575a845811ffdef86c6a12abbe243db33c1d3711d4  AS builder

USER root
WORKDIR /app

COPY . /app

RUN yarn install --frozen-lockfile --production

# -----------------------------
# Stage 2: Runtime
# -----------------------------
FROM 335721753278.dkr.ecr.eu-west-2.amazonaws.com/hof/hof-nodejs@sha256:61eedaaea5bf338ee8cebb575a845811ffdef86c6a12abbe243db33c1d3711d4

USER root

RUN addgroup --system nodejs --gid 998 && \
    adduser --system nodejs --uid 999 --home /app/ && \
    chown -R 999:998 /app/

WORKDIR /app

COPY --from=builder --chown=999:998 /app/node_modules /app/node_modules
COPY --from=builder --chown=999:998 /app/. /app

USER 999

HEALTHCHECK --interval=5m --timeout=3s \
 CMD curl --fail http://localhost:8080 || exit 1

CMD ["sh", "/app/run.sh"]

EXPOSE 8080
