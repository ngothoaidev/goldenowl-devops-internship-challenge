# Golden Owl DevOps Internship - Technical Test

A Node.js application that is tested, scanned, containerized and deployed to Azure Container Apps by GitHub Actions, on infrastructure defined with Terraform. The original task is in the [challenge repository](https://github.com/charlie-goldenowl/goldenowl-devops-internship-challenge).

| Submission item | Result |
|---|---|
| Live application | https://ca-goldenowl.gentletree-dfad7657.eastasia.azurecontainerapps.io |
| Final Docker image size | **127 MB** (from 360 MB) |
| Diagrams | [CI/CD flow](#cicd-pipeline), [Infrastructure](#infrastructure) |

```shell
curl https://ca-goldenowl.gentletree-dfad7657.eastasia.azurecontainerapps.io
# {"message":"Welcome warriors to Golden Owl!"}
```

**Bonus items:** Trivy image scan, HTTPS on the load balancer, automatic rollback, Terraform.

## CI/CD pipeline

![CI/CD flow](docs/ci-cd.drawio.svg)

Every push to any branch runs four checks in parallel ([pipeline.yml](.github/workflows/pipeline.yml)):

| Job | What it does |
|---|---|
| Lint and test | ESLint and Jest |
| Secret scan | Gitleaks on the full commit history |
| Code scan | CodeQL |
| Build and scan image | Builds the image, runs it, then fails on fixable high or critical vulnerabilities found by Trivy |

On `master`, when all four pass, the pipeline continues:

1. **Publish** pushes the image that was tested and scanned to Azure Container Registry, tagged with the commit SHA.
2. **Deploy** updates the Container App and waits until the new version is healthy.
3. **Smoke test** calls the public URL and needs five correct responses in a row.
4. **Rollback** restores the previous image if any deployment step fails, and marks the job as failed ([deploy.sh](.github/scripts/deploy.sh)).

GitHub Actions signs in to Azure with OIDC, so no Azure password is stored in GitHub. Only the `master` branch of this repository is trusted.

Changes to Terraform code are also checked for formatting, validity and misconfigurations ([terraform.yml](.github/workflows/terraform.yml)).

## Infrastructure

![Azure infrastructure](docs/infrastructure.drawio.svg)

- **Load balancer:** the built-in Container Apps ingress terminates HTTPS and distributes requests across replicas. HTTP is redirected to HTTPS.
- **Auto scaling:** 1 to 3 replicas, scaling at 20 concurrent requests per replica.
- **Access:** the app pulls images with a managed identity that only has the `AcrPull` role. The registry admin account is disabled.
- **Logs:** sent to Log Analytics and kept for 30 days.

I chose Azure because my AWS credits had run out and Azure for Students provides free credit. Within Azure, Container Apps includes the load balancer, HTTPS certificate and auto scaling, with no servers to manage.

### Load test

60 concurrent connections for 85 seconds, using ApacheBench:

| Metric | Result |
|---|---|
| Requests | 39,740, none failed |
| Throughput | 467 requests per second |
| Response time (50% / 95% / 99%) | 103 / 229 / 574 ms |
| Scale out | 1 to 3 replicas, seen within 45 seconds |
| Scale in | Back to 1 replica about 6 minutes after the load ended |

### Rollback test

I deployed a deliberately broken image. The smoke test detected it and the previous image was restored automatically.

## Docker image

| Image | Size (`docker images`) |
|---|---|
| `node:24-alpine` with the original dependencies | 360 MB |
| Final image | **127 MB** |

The size was measured with Docker's containerd image store; other storage drivers may report a different number.

- Multi-stage build: npm is used only in the build stage
- Alpine runtime with only Node.js, `tini` and production dependencies
- Runs as a non-root user
- `.dockerignore` keeps tests and local files out of the image

See the [Dockerfile](src/Dockerfile).

## Run locally

```shell
cd src
npm ci
npm test
npm start
```

Or with Docker, from the repository root:

```shell
docker build -t goldenowl-app src
docker run --rm -p 3000:3000 goldenowl-app
```

Then open http://localhost:3000.

## Provision the infrastructure

Requires Terraform 1.9 or later and an Azure account signed in with `az login`. The subscription is read from `ARM_SUBSCRIPTION_ID`.

| Folder | Creates | State |
|---|---|---|
| [infra/bootstrap](infra/bootstrap) | Storage account that holds the Terraform state | Local |
| [infra/main](infra/main) | Registry, Container App, identities and logging | Remote, in that storage account |

```shell
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)

terraform -chdir=infra/bootstrap init
terraform -chdir=infra/bootstrap apply

terraform -chdir=infra/main init
terraform -chdir=infra/main apply
```

On a new subscription, first register the resource providers that Terraform needs:

```shell
for p in App ContainerRegistry ManagedIdentity OperationalInsights Storage; do
  az provider register --namespace "Microsoft.$p" --wait
done
```

The storage account and registry names are globally unique. To deploy your own copy, change them in the Terraform files and in `pipeline.yml`, set `github_subject_prefix` for your repository, and add the `AZURE_CLIENT_ID`, `AZURE_TENANT_ID` and `AZURE_SUBSCRIPTION_ID` secrets to GitHub.
