FROM 335721753278.dkr.ecr.eu-west-2.amazonaws.com/hof/hof-nodejs@sha256:61eedaaea5bf338ee8cebb575a845811ffdef86c6a12abbe243db33c1d3711d4 

USER root

# Update Alpine packages with latest security and bug fixes
RUN apk upgrade --no-cache

# Setup nodejs group & nodejs user
RUN addgroup --system nodejs --gid 998 && \
    adduser --system nodejs --uid 999 --home /app/ && \
    chown -R 999:998 /app/

USER 999

WORKDIR /app
