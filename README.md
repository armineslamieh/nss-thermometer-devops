# NSS Thermometer — DevOps Pipeline on AWS

End-to-end DevOps project for a goal-tracking web application: containerized with Docker, deployed to AWS using Terraform (VPC, ALB, Auto Scaling Group with rolling refresh, RDS SQL Server), automated through a multi-stage GitLab CI/CD pipeline, and orchestrated with Bash scripts.

> **Scope note.** This was the final project for the *2.3 DevOps* course at Saxion University of Applied Sciences. The Go backend and Angular frontend were provided by the course as the application to deploy. **The DevOps work — Dockerfiles, Docker Compose, the entire CI/CD pipeline, all Terraform infrastructure, and the deployment Bash scripts — is mine.** I co-authored the reflection document in `document/` with my teammate Sama Niazmand; CI/CD pipeline and Terraform infrastructure were primarily my contributions.

---

## Architecture

![AWS architecture diagram](document/aws-architecture-diagram.png)

Public-facing Application Load Balancer in front of an Auto Scaling Group spanning two Availability Zones. Each EC2 instance runs the frontend (Nginx) and backend (Go) containers. The ALB does path-based routing — `/api/*` → backend target group on port 8000, everything else → frontend target group on port 80. RDS for SQL Server lives in private subnets, reachable only from the backend security group. Terraform state is stored in a versioned S3 bucket so CI runs and local runs share the same state.

---

## Stack

| Layer | Technology |
| --- | --- |
| Containerization | Docker, Docker Compose |
| Infrastructure as Code | Terraform 1.9 (AWS provider 6.17) |
| Cloud | AWS — VPC, ALB, ASG, EC2, RDS (SQL Server Express), S3, IAM |
| CI/CD | GitLab CI/CD (5 stages, tag-triggered deploys, GitLab Pages for reports) |
| Scripting | Bash (deploy orchestration, EC2 user-data bootstrap, API seeding via curl) |
| Application (provided by course) | Go 1.25 (Gin, GORM) backend, Angular 17 frontend, MSSQL |
| Testing & security | `go test` with coverage, `gosec` security scan, Karma + Headless Chromium for Angular |

---

## What's in the pipeline

The `.gitlab-ci.yml` defines five stages that run on push to `main` and on Git tags:

1. **`backend`** — `go fmt`, `golint`, `go test` with coverage, `gosec` static security scan
2. **`frontend`** — Angular production build, unit tests in headless Chromium
3. **`pages`** — publishes coverage and test reports to GitLab Pages
4. **`package`** *(tag-triggered only)* — builds and pushes versioned Docker images for backend and frontend to the GitLab Container Registry
5. **`deploy`** *(tag-triggered only)* — runs `terraform apply` to provision/update infrastructure with the new image tags, waits for ALB health checks to pass, then runs the seed container to populate the database

Tag a commit (`git tag v1.2.3 && git push --tags`) and the full deploy runs end-to-end without manual intervention. Rolling instance refresh on the ASG means deploys happen with zero downtime.

---

## Repository layout

```
.
├── .gitlab-ci.yml          # 5-stage pipeline definition
├── docker-compose.yml      # local dev: backend + MSSQL + seed
├── deploy.sh               # manual deploy orchestration (build → push → terraform → seed)
├── backend/                # Go API (course-provided)
│   └── Dockerfile          # mine
├── frontend/               # Angular app (course-provided)
│   └── Dockerfile          # mine
├── seed-application/       # Bash + curl seeder for goals data
│   ├── Dockerfile
│   └── add_data.sh         # parses .mmd/.mmv files, POSTs to API
├── infra/                  # Terraform — VPC, ALB, ASG, RDS, security groups
│   ├── main.tf
│   ├── variables.tf
│   ├── terraform.tfvars
│   └── backend_user_data.sh.tftpl   # cloud-init bootstrap for EC2
└── document/               # co-authored reflection report (process & decisions)
```

---

## Running it

### Local development

```bash
cp .env.example .env        # then fill in MSSQL_SA_PASSWORD etc.
docker compose up --build
# backend → http://localhost:8000
```

### Full AWS deploy (manual)

Requires AWS credentials, a registered EC2 key pair matching `key_name` in `terraform.tfvars`, and a `terraform.secrets.auto.tfvars` file (gitignored) containing:

```hcl
db_username       = "..."
db_password       = "..."
registry_user     = "..."
registry_password = "..."
```

Then:

```bash
./deploy.sh
```

This builds and pushes the Docker images, runs `terraform apply`, waits for the ALB to report healthy, and seeds the database.

### CI deploy

```bash
git tag v1.2.3
git push origin v1.2.3
```

The tag triggers `package` and `deploy` stages automatically.

---

## What I learned

- **State management matters early.** I started with local Terraform state, which broke the moment CI tried to deploy from a different machine. Moving state to a versioned S3 bucket (`backend "s3"`) was the fix and it's commit `101383f7` if you want to read the diff.
- **Rolling instance refresh > brute-force replacement.** Initially the ASG didn't pick up new launch template versions automatically. Adding an `instance_refresh` block with `triggers = ["launch_template"]` made deploys propagate to running instances cleanly.
- **Health checks are how you know the deploy actually worked.** The CI deploy job polls `/api/goals` and `/` until both return 200 before declaring success. Without that, "deploy succeeded" only meant "Terraform finished".
- **Security groups should chain, not list CIDRs.** The DB security group allows `1433` only from the backend SG (not from `0.0.0.0/0`), which means the database is unreachable from the internet by construction, not by configuration.

---

## Notes

- The pipeline runs on **GitLab CI/CD**, not GitHub Actions. The `.gitlab-ci.yml` is in the repo as evidence of the pipeline I built. The repo was migrated from a GitLab origin (Saxion) to GitHub for portfolio purposes with full commit history preserved.
- **Co-author:** Sama Niazmand (teammate on the course project). Application code (Go backend, Angular frontend) is course-provided.
