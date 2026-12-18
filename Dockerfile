# -----------------------------
# Stage 1: Builder
# -----------------------------
FROM 065810620308.dkr.ecr.eu-west-2.amazonaws.com/hof/hof-nodejs:24.24.0_1-alpine@sha256:56619f1d913ba238455d342ee83dedf34f6c7cc22c62240faac35b2e62ce2bab  AS builder

USER root
WORKDIR /app

COPY . /app

RUN yarn install --frozen-lockfile --production

# -----------------------------
# Stage 2: Runtime
# -----------------------------
FROM 065810620308.dkr.ecr.eu-west-2.amazonaws.com/hof/hof-nodejs:24.24.0_1-alpine@sha256:56619f1d913ba238455d342ee83dedf34f6c7cc22c62240faac35b2e62ce2bab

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
