# Visa Processing Times Tool (VIPTT)

## Description

Visa Processing Times tool is a customer self serving form that calculates whether the visa applicant is within a decision response window or not (In SLA or not) and also a date is provided to the customer of when they will hear back from the Home Office. 

The application is built using [HOF (Home Office Forms) framework](https://github.com/UKHomeOfficeForms/hof)

Estimated response time for visa applications is calculated according to SLA, excluding non-working days (weekends and bank holidays).

Bank holiday data is fetched from the [Gov.UK Bank Holidays API](https://www.api.gov.uk/gds/bank-holidays/#bank-holidays).

Data will be written to a file ([bank_hols_data.json](apps/viptt/data/bank_hols_data.json)), which is updated when the server is restarted, then the app will attempt to fetch the latest bank holiday data and update the file every 24 hours. It is also updated when the application is run locally, and then checked in to version control. This ensures there is an offline backup of this data.

SLA data is stored in JSON ([sla_data.json](apps/viptt/data/sla_data.json)) and checked in to version control. Currently, there is only one set of SLA data. However in the future we may need to support multiple versions of the SLA data.

## Install & Run the Application locally

### Prerequisites

- [Node.js](https://nodejs.org/en/) - for supported versions see `engines.node` in [package.json](package.json)
- [Redis server](http://redis.io/download) running on default port 6379

### Setup

1. Create a `.env` file in the root directory by copying [.env.example](.env.example), and populate it with all the required environment variables for the project.
2. Install dependencies using the command `yarn`.
3. Start the service in development mode using `yarn run start:dev`.

## Install & Run the Application locally with Docker Compose

You can containerise the application using [Docker](https://www.docker.com). The `.devcontainer` directory includes a `docker-compose.dev.yml` file for orchestrating multi-container application.

### Prerequisites

   - [Docker](https://www.docker.com)
   - Access to the HOF AWS ECR registry: run `make ecr-login` before the first build (see [Build & Run the Production Docker Image locally](#build--run-the-production-docker-image-locally)). The base image is `linux/amd64` only, so on Apple Silicon Macs it runs under emulation.

### Setup

By following these steps, you should be able to install and run your application using a Docker Compose. This provides a consistent development environment across different machines and ensures that all required dependencies are available.

1. Make sure you have Docker installed and running on your machine. Docker is needed to create and manage your containers.

2. To configure your dev environment, copy `/.devcontainer/devcontainer.env.sample` to `devcontainer.env` in the same directory and fill in the necessary values. This ensures your development container is set up with the required environment variables.

3. Open a terminal, navigate to the project directory and run: `docker compose -f .devcontainer/docker-compose.dev.yml up -d`

4. Once the containers are built and started, you can go inside the app container: `docker exec -it devcontainer-hof-viptt-app-1 sh` (note: Docker containers may be named differently)

5. Run the necessary commands to install dependencies `yarn` and `yarn start:dev` to start your application.

## Build & Run the Production Docker Image locally

The [Dockerfile](Dockerfile) builds the same image that CI deploys. Its base image (`hof/hof-nodejs`) is pulled from the HOF AWS ECR registry by digest, and is published for `linux/amd64` only. On Apple Silicon (arm64) Macs the image is built and run under emulation with `--platform linux/amd64`, which the [Makefile](Makefile) does for you.

### Prerequisites

- [Docker](https://www.docker.com)
- [AWS CLI](https://aws.amazon.com/cli/) with SSO access to the `HOFNotProd` profile (to pull the base image from ECR)
- `make`, `curl` and `openssl` (preinstalled on macOS)

### Setup

1. Log in to AWS SSO and authenticate Docker with ECR (repeat when the login expires):
   ```bash
   make ecr-login
   ```
2. Build the image and start the app with a Redis container:
   ```bash
   make up
   ```
3. Check the app responds, then open http://localhost:8080:
   ```bash
   make smoke
   ```
4. Stop the containers with `make stop`, or remove the containers, network and image with `make clean`.

Run `make help` to list all targets (`build`, `run`, `logs`, `shell`, and so on). If a `.env` file exists it is passed to the app container; otherwise the app runs with `NODE_ENV=development`. `REDIS_HOST` is always pointed at the Redis container, and a random 32-byte `SESSION_SECRET` is generated on each run (HOF rejects shorter secrets). Variables can be overridden on the command line, for example `make run PORT=8081` or `make ecr-login AWS_PROFILE=HOFNotProd-Admin`.

## Install & Run the Application locally with VS Code Dev Containers

Alternatively, if you are using [Visual Studio Code](https://code.visualstudio.com/) (VS Code), you can run the application with a [VS Code Dev Containers](https://code.visualstudio.com/docs/devcontainers/containers).

The `.devcontainer` folder contains the necessary configuration files for the devcontainer.

### Prerequisites
   - [Docker](https://www.docker.com)
   - [VS Code Dev Containers](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) extension
   - Access to the HOF AWS ECR registry: run `make ecr-login` before opening the devcontainer

### Setup

By following these steps, you should be able to run your application using a devcontainer in VS Code. The Dev Containers extension lets you use a Docker container as a full-featured development environment. This provides a consistent development environment across different machines and ensures that all required dependencies are available. A `devcontainer.json` file in this project tells VS Code how to access (or create) a development container with a well-defined tool and runtime stack.

1. Make sure you have Docker installed and running on your machine. Docker is needed to create and manage your containers.

2. Install the [Dev Containers](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) extension in VS Code. This extension allows you to develop inside a containerised environment.

3. To configure your dev environment, copy `/.devcontainer/devcontainer.env.sample` to `devcontainer.env` in the same directory and fill in the necessary values. This ensures your development container is set up with the required environment variables.

4. Run the `Dev Containers: Open Folder in Container...` command from the Command Palette (F1) or click on the Remote Indicator (≶) in the status bar. This command will build and start the devcontainer based on the configuration files in the `.devcontainer` folder.

5. Once the devcontainer is built and started, you will be inside the containerised environment. You can now work on your project as if you were working locally, but with all the necessary dependencies and tools installed within the container.

6. To start the application, open a terminal within VS Code by going to `View -> Terminal` or by pressing `Ctrl+backtick`. In the terminal, navigate to the project directory if you're not already there.

7. Run the necessary commands to install dependencies `yarn` and `yarn start:dev` to start your application.

### Testing

Tests are run using [Jest](https://jestjs.io/).

Run all tests (linting and unit tests):
```bash
yarn run test
```
Run unit tests:
```bash
yarn run test:unit
```
Run linting:
```bash
yarn run test:lint
```
Run the end-to-end tests ([Playwright](https://playwright.dev) with `playwright-bdd`, in [e2e-tests](e2e-tests)):
```bash
yarn run test:e2e
```
Use `yarn run test:e2e:headed` to watch the browser and `yarn run test:e2e:report` to open the last report.

## Deployment

The application is deployed to Kubernetes with the Helm chart in [charts/viptt](charts/viptt). Argo CD renders the chart from the `main` branch of this repository, using the per-environment `values.yaml` and `Application` manifests in [UKHomeOffice/hof-deploy](https://github.com/UKHomeOffice/hof-deploy) (`argocd/notprod/uat/viptt`, `argocd/prod/stg/viptt` and `argocd/prod/prod/viptt`). A chart change only reaches an environment after it is merged to `main` and Argo CD syncs the application.

### Building and promoting application images

The [build and scan workflow](.github/workflows/build-scan-push.yml) uses the shared Docker build-and-scan workflow:

- Pull requests targeting `main` build and scan an image in the HOF non-production ECR registry. Its tag is `pr-<pull request number>-<head commit SHA>`; these images are not promoted to UAT.
- A push to `main` builds and scans an image in the HOF production ECR registry, tagged with the commit SHA. Registry replication makes the image available in non-production ECR.
- After that main-branch build succeeds, the `promote-image-to-uat` job calls the shared HOF promotion workflow. It uses the `viptt/viptt-app` ECR repository and the UAT values file `argocd/notprod/uat/viptt/values.yaml` in `UKHomeOffice/hof-deploy`. Argo CD then applies the UAT configuration.

The workflow is also triggered by pushes to `CCL-*` branches, but its image build and promotion jobs are limited to pull requests and pushes to `main`. Configure the required AWS role/account and GitHub App credentials as repository Actions secrets; the workflow references them by name.

Each environment reads its secrets from AWS Secrets Manager through External Secrets and an `aws-secretstore` SecretStore:

| Environment | Secret holding `session-secret` | Secret for `envFromSecret` (`viptt-app-config`) |
| --- | --- | --- |
| uat | `viptt-uat-secrets` | `viptt-uat-configmap` |
| stg | `viptt-stg-secrets` | `viptt-stg-configmap` |
| prod | `viptt-prod-secrets` | `viptt-prod-configmap` |

`SESSION_SECRET` is the only secret the chart injects as a named environment variable. Any other sensitive configuration, such as `NOTIFY_KEY`, is supplied as a key of the `envFromSecret` secret. See the [chart README](charts/viptt/README.md) for all chart values.

### Validating the chart

With [Helm](https://helm.sh), the [helm-unittest](https://github.com/helm-unittest/helm-unittest) plugin and [kubeconform](https://github.com/yannh/kubeconform) installed:

```bash
helm lint charts/viptt --strict
helm template viptt charts/viptt | kubeconform -strict -ignore-missing-schemas -summary
bash test/helm/app-name-test.sh
```

To check an environment, add `-f <path-to-hof-deploy>/argocd/<environment>/viptt/values.yaml` to the `helm lint` and `helm template` commands. The same lint and tests run in CI through `.github/workflows/chart-lint-validate.yml`.