# Local Docker helpers. Run `make help` for usage.

AWS_PROFILE    ?= HOFNotProd
AWS_REGION     ?= eu-west-2
ECR_REGISTRY   ?= 335721753278.dkr.ecr.eu-west-2.amazonaws.com
# The hof-nodejs base image in ECR is published for linux/amd64 only.
PLATFORM       ?= linux/amd64
IMAGE          ?= viptt:local
APP_CONTAINER  ?= viptt-app
REDIS_CONTAINER?= viptt-redis
NETWORK        ?= viptt-local
PORT           ?= 8080
ENV_FILE       ?= .env
# HOF requires a 32-byte session secret; generated per run unless overridden.
SESSION_SECRET ?= $(shell openssl rand -hex 16)

ENV_FILE_ARG := $(if $(wildcard $(ENV_FILE)),--env-file $(ENV_FILE),-e NODE_ENV=development)

.DEFAULT_GOAL := help
.PHONY: help ecr-login build run up smoke logs shell stop clean

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

ecr-login: ## Log in to AWS SSO and Docker to ECR (needed to pull the base image)
	aws sso login --profile $(AWS_PROFILE)
	aws ecr get-login-password --region $(AWS_REGION) --profile $(AWS_PROFILE) | \
		docker login --username AWS --password-stdin $(ECR_REGISTRY)

build: ## Build the Docker image
	docker build --platform $(PLATFORM) -t $(IMAGE) .

run: stop ## Run the app and Redis containers (default http://localhost:8080)
	@docker network inspect $(NETWORK) >/dev/null 2>&1 || docker network create $(NETWORK) >/dev/null
	@docker run -d --name $(REDIS_CONTAINER) --network $(NETWORK) redis >/dev/null
	@docker run -d --name $(APP_CONTAINER) --platform $(PLATFORM) --network $(NETWORK) \
		$(ENV_FILE_ARG) \
		-e REDIS_HOST=$(REDIS_CONTAINER) -e REDIS_PORT=6379 \
		-e SESSION_SECRET=$(SESSION_SECRET) \
		-v /public -p $(PORT):8080 $(IMAGE) >/dev/null
	@echo "App starting on http://localhost:$(PORT) (run 'make logs' to follow output)"

up: build run ## Build the image and run it

smoke: ## Check the running app returns HTTP 200
	@jar=$$(mktemp); \
	for i in $$(seq 1 30); do \
		code=$$(curl -sL -c $$jar -b $$jar -o /dev/null -w '%{http_code}' http://localhost:$(PORT)/); \
		[ "$$code" = "200" ] && break; sleep 2; \
	done; \
	rm -f $$jar; \
	if [ "$$code" = "200" ]; then echo "OK: http://localhost:$(PORT)/ returned 200"; \
	else echo "FAILED: http://localhost:$(PORT)/ returned $$code"; docker logs --tail 20 $(APP_CONTAINER); exit 1; fi

logs: ## Follow the app container logs
	docker logs -f $(APP_CONTAINER)

shell: ## Open a shell in the app container
	docker exec -it $(APP_CONTAINER) sh

stop: ## Stop and remove the app and Redis containers
	-@docker rm -f $(APP_CONTAINER) $(REDIS_CONTAINER) >/dev/null 2>&1 || true

clean: stop ## Remove containers, network and the local image
	-@docker network rm $(NETWORK) >/dev/null 2>&1 || true
	-@docker rmi $(IMAGE) >/dev/null 2>&1 || true
