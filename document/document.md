# DevOps Final Assignment
**Armin Eslamieh 546708**  
**Sama Niazmand 563638**

## Introduction
This document contains a table with all the features we were required to complete during this assignment. It explains for whom each feature was intended, what the assignee did to implement and solve it, and describes the changes made along with the reasons behind them and the actions taken for each feature.

The main purpose of this document is to provide clarity within our team, allowing us to understand the steps taken for each feature and gain better insight into different parts of the project. Additionally, it helps the assessment teacher by providing a clear overview of the entire process, including who is responsible for each task, how the work was carried out, and the reasoning behind the solutions.

Each feature is assigned a unique number, and all of them are visible in the GitLab issues of our project.

---

## Features

### Feature 5: Setup Git Workflow
**Assignee:** Sama  
**Solution & Reason:**  
We used the GitLab Issue Board to organize the project by dividing the assignment into smaller tasks. Each issue was given a clear description, labels and assigned team members.  
**Location in Project/code:**  
The board can be found in GitLab plan -> issue boards

### Feature 10: Run backend locally
**Assignee:** Sama, Armin  
**Solution & Reason:**  
Solution: We ran the backend application locally by following the instructions in the README.md file in the backend folder step by step. First, we installed the required dependencies and built the Go application. Then we started the backend server and verified that it was running correctly. To confirm that the backend worked, we tested the API endpoints using the browser and Postman.

Reason: The purpose of this task was to understand how the backend application works and to ensure it runs correctly on a local machine.

**Location in Project/code:**
- `backend/`: the README.md file in this folder was used to install dependencies, build and run the application
- API endpoints:
    - `https://localhost:8000/api/goals`
    - `https://localhost:8000/api/percentage`  
      These endpoints were tested to verify that the backend was working correctly

### Feature 15: Fix SQL injection vulnerability
**Assignee:** Armin  
**Solution & Reason:**  
Solution: The SQL injection vulnerability in the AddGoal handler was fixed by removing the raw SQL query that directly concatenated user input into the query string. Instead, the insertion was rewritten using GORM’s `Create` method (`database.DB.Create(&goal)`), which safely handles user input as parameters.

Previously, the query was built using string concatenation, which allowed user input to become part of the SQL command. This created a risk of SQL injection. By switching to GORM, the database interaction is now parameterized and secure.

Reason: This change improves the security of the backend by preventing SQL injection attacks. It ensures that user input is treated as data rather than executable SQL. This is important for maintaining a secure application and for later integration with CI security checks.

**Location in Project/code:**
- `backend/handlers/goals.go`: replaced raw SQL query with GORM Create method
- Git commit history: previous vulnerable implementation preserved for security testing in CI pipeline

### Feature 20: Run frontend application locally
**Assignee:** Sama, Armin  
**Solution & Reason:**  
Solution: We ran the frontend locally by installing dependencies with `npm install` and starting the development server using `npm run start` (which runs `ng serve`). The application opened in the browser.

Reason: Running the frontend locally ensures that the application works in a development environment and can communicate with the backend API.

**Location in Project/code:**
- `frontend/`: The project root

### Feature 25: Refactor frontend config
**Assignee:** Sama  
**Solution & Reason:**  
Solution: We refactored the frontend configuration by removing hardcoded backend URLs from the code and replacing them with a configurable environment variable. We created an `environment.ts` file in the `src` folder and added an `apiUrl` variable that points to the backend (`http://localhost:8000/api`). Then we updated `app.component.ts` to use this variable instead of hardcoded URLs.

Reason: The problem was that the frontend used hardcoded URLs like `http://localhost:3000/api`. This is not flexible and causes problems when the backend runs on a different port or when the application is deployed. By using an environment configuration, the backend URL can be changed in one place without modifying the code. This improves maintainability and makes the application more adaptable for different environments.

**Location in Project/code:**
- `frontend/src/environment.ts`: this file was created to store the backend API url configuration
- `frontend/src/app.component.ts`: this existing file was updated to replace hardcoded API URLs with the environment variable

### Feature 30: Create seed script
**Assignee:** Armin, Sama  
**Solution & Reason:**  
Armin: Implemented the seed script in `seed-application/add_data.sh` to parse the Mix & Match input format. The script reads the `.mmd` definition file and the `.mmv` values file, resolves `value_id` references, builds goal objects, and sends valid entries to the backend API using curl. It supports default file names as well as custom file paths passed as arguments. The backend URL is configurable through the `BACKEND_URL` environment variable.

Sama: Extended the seed script to calculate the initial overall percentage automatically. After all valid goals are added, the script computes the average of all target percentages and posts this value to the backend endpoint `/api/percentage`.

Reason: This fulfills the assignment requirement to populate the backend automatically from the provided data files instead of inserting data manually. It also makes the script reusable in local development, Docker, and later deployment steps.

**Location in Project/code:**
- `seed-application/add_data.sh`: implemented parsing logic, value lookup, backend POST integration, configurable file paths, and configurable backend URL
- added missing-field checks, target parsing and validation, JSON-safe payload handling, and logging for skipped/inserted entries

---

### Feature 35: Dockerize backend
**Assignee:** Armin 
**Solution & Reason:**  
Solution: Created a multi-stage Dockerfile for the backend. The first stage uses a Go builder image to download dependencies and compile the backend binary. The second stage uses a smaller runtime image and copies only the compiled binary into it. The container exposes port 8000 and starts the backend application automatically.

Reason: This packages the backend in a consistent and portable way, so it can run the same locally, in Docker Compose and later in deployment environments. Using a multi-stage build keeps the final image smaller and cleaner.

**Location in Project/code:**
- backend/Dockerfile:  added multi-stage backend container build and runtime configuration
---
### Feature 35.5: Backedn validation and adding test
**Assignee:** Armin
**Solution & Reason:**  
Solution: Input validation was added to the AddGoal handler to ensure that only valid data is accepted. The backend now checks that the goal name is not empty and that the target percentage is between 0 and 100. If the input is invalid, the API returns a 400 Bad Request response with an appropriate error message.

Additionally, new unit tests were implemented to verify this validation logic. Tests were added to ensure that invalid inputs such as empty goal names, percentages above 100 and negative percentages are correctly rejected.

Reason: This improves the reliability and correctness of the backend API. It ensures that invalid data cannot be stored in the database, which prevents issues in later stages such as the seed script, frontend integration and deployment. Adding tests also ensures that this behavior is automatically verified in CI.

**Location in Project/code:**
- backend/handlers/goals.go : added validation checks for goal name and target percentage

- backend/tests/goals_test.go : added tests for invalid input cases (empty name, invalid percentage values)

---
### Feature 40: Dockerize frontend
**Assignee:** Sama
**Solution & Reason:**  
Solution:
Created a multi-stage Dockerfile for the Angular frontend. The first stage uses a Node.js image to install dependencies and build the application in production mode. The second stage uses a lightweight Nginx image, removes the default welcome page and copies the compiled Angular dist/browser folder into Nginx’s web root. The container exposes port 80 and starts Nginx in the foreground automatically.
Reason:
This packages the frontend in a consistent and portable way, ensuring that the same production build runs locally, in Docker Compose and later in deployment environments. Using a multi-stage build reduces the final image size by excluding unnecessary build dependencies and serving with Nginx provides a reliable, fast HTTP server for the Angular app.
So the reducing image size happens because only the final output(dist/browser) is copied into the Nginx image, not the entire Node.js environment and node_modules.

**Location in Project/code:**
- frontend/Dockerfile:  added multi-stage build for Angular production build and Nginx runtime
---


---
### Feature 45: setup mSSQL database container
**Assignee:** Armin
**Solution & Reason:**  
Solution: Added a docker-compose setup to run the backend together with a Microsoft SQL Server 2022 container. The backend is configured using environment variables (DB_TYPE and DB_CONNECTION) to connect to the MSSQL service using service-name networking. A separate initialization service was added to create the required database automatically before the backend starts.

Reason: This moves the application from local-only execution to a containerized environment, ensuring consistent setup across machines. It also fulfills the assignment requirement to use MSSQL in the Docker setup and prepares the system for further integration with the seed script and frontend.

**Location in Project/code:**
- docker-compose.yml :  defined backend, MSSQL, and init service with environment-based configuration and service dependencies
- .env :  added database credentials and backend configuration variables

---

---
### Feature 50: Create docker-compose setup
**Assignee:** Sama, Armin
**Solution & Reason:**  
Armin:
Handled the database, backend and seed services in the Docker Compose setup, including configuration, health checks and service dependencies.
Sama:
Added the frontend service to the Docker Compose file. The service builds the Angular application using the Dockerfile and serves it with Nginx. It exposes the app on port 4200 and uses an environment variable (BACKEND_URL) to connect to the backend. The frontend also depends on the backend and starts only when the backend is healthy.
Reason:
This setup ensures that all parts of the application run in separate containers but still work together through the Docker network. It makes the application easy to start with one command and keeps the setup consistent and reusable for development and deployment.
**Location in Project/code:**
- docker-compose.yml: configured services for mssql, backend, frontend and seed
---

---
### Feature 55: Run seed script automatically
**Assignee:**  Armin
**Solution & Reason:**  
Solution: Added the seed application as a separate Docker container and connected it to the backend service using Docker Compose networking. The seed container receives the backend URL through an environment variable and runs only after the backend becomes healthy. Backend healthchecks were also added so service startup order is reliable.

Reason: This completes the containerized local setup by automating database seeding after the database and backend are ready. It ensures the system starts consistently and makes the local environment closer to a real deployment workflow.

**Location in Project/code:**
- seed-application/Dockerfile : containerized the seed script and installed curl
- docker-compose.yml : added seed service, backend healthcheck, service dependencies, and startup ordering
- backend/Dockerfile :  added curl for runtime healthchecks

---


---
### Feature 60: Backend CI jobs
**Assignee:** Sama, Armin(fixing pages)
**Solution & Reason:**  
Solution: Added a backend CI job in the GitLab pipeline. The job uses a Go image to install dependencies, format and lint the code, run tests, and perform a security scan using GoSec. It also generates a code coverage report (coverage.out) and converts it into an HTML file (coverage.html). The results are stored as artifacts for later use in Gitlab Pages. Armin worked on the pages.
Reason:
This ensures the backend code is automatically tested, checked for code quality and scanned for security issues on every push or merge request. It helps detect errors early and guarantees better code reliability and maintainability.

**Location in Project/code:**
- .gitlab-ci.yml: added backend-test job with testing, linting, security scan and coverage report
---

---
### Feature 60.5: Testing failure of SQL injection version and fixing pages deployment
**Assignee:** Armin
**Solution & Reason:**  
Solution: Introduced an intentional SQL injection vulnerability in the backend to test the CI security pipeline. The vulnerability was created using raw SQL string concatenation. The GitLab CI pipeline (gosec) successfully detected the vulnerability and failed the job. After verifying the detection, the issue was fixed by using safe query methods (parameterized queries / ORM usage). Additionally, the GitLab Pages deployment was corrected by fixing missing files and incorrect artifact paths (e.g., replacing coverage.out with proper HTML output and ensuring frontend test reports are copied correctly).

Reason: The goal was to validate that the CI pipeline can detect real security issues and prevent insecure code from being merged into main. Fixing the vulnerability ensures the backend is secure. Correcting the Pages configuration ensures that test reports and coverage results are properly displayed, improving visibility and reliability of CI results.
**Location in Project/code:**
- backend/handlers/*.go : SQL query vulnerability and fix
- .gitlab-ci.yml : gosec security scan & pages job
- backend/coverage.out / coverage HTML :  backend report
- frontend/karma_html/ : frontend test reports

---
---
### Feature 65 : Frontend CI jobs
**Assignee:** Sama
**Solution & Reason:**  
Solution: Added frontend CI jobs in the GitLab pipeline. One job installs dependencies and builds the Angular application in production mode while another job runs the frontend tests using a headless Chrome browser in a CI environment. The test results are saved as artifacts. The build output is also stored as an artifact.

Reason:
This ensures the frontend is automatically built and tested on every push or merge request to the main branch. It verifies that the application works correctly and that changes do not break existing functionality. Storing artifacts allows the build and test results to be reused and viewed later.


**Location in Project/code:**
- .gitlab-ci.yml: added frontend-build and frontend-test jobs with build, testing and artifacts.

---

---
### Feature 70 : Create aws infrastructure
**Assignee:** Sama
**Solution & Reason:**  
Solution:
Created a Terraform configuration to make an EC2 instance with a security group in AWS. The security group allows SSH (port 22), HTTP (port 80) and backend (port 8000) access. A user_data script (install_nginx.sh) is used to automatically install and start Nginx on the instance.
Reason:This Terraform setup automates the creation of an EC2 instance that is immediately ready to serve the frontend. The security group ensures the correct ports are open for SSH, HTTP, and backend communication. Using a user_data script to install and start Nginx reduces manual setup, ensures the web server is running after deployment, and enables it to start automatically on boot, which is essential for a reliable and accessible service.


**Location in Project/code:**
- infra/variables.tf: stores region, instance type and key name

- infra/main.tf : defines aws provider, security group and EC2 instance with user_data

- infra/install_nginx.sh: bash script that updates the server, installs Nginx and enables it to start on boot. Which means that Nginx starts automatically whenever the server boots or starts up. Boot means starting or restarting the server.

---
---
### Feature 75 : Deploy backend automatically with Gitlab
**Assignee:** Armin
**Solution & Reason:**  
Solution: Implemented a complete automated deployment pipeline using GitLab CI/CD integrated with AWS infrastructure provisioned by Terraform. First, Terraform was used to create a VPC, public subnet, internet gateway, route table, security group, and an EC2 instance. The EC2 instance is configured to allow SSH (22), HTTP (80), and backend communication (8000). After infrastructure setup, GitLab CI/CD is used to automate deployment. When a new tag is created, the pipeline builds a Docker image of the backend, pushes it to the GitLab Container Registry, and connects to the EC2 instance via SSH using a private key stored in GitLab variables. The server then pulls the latest image, removes the old container, and runs the updated backend container on port 8000.

Reason: This approach ensures a fully automated, reproducible, and reliable deployment process. Terraform guarantees consistent infrastructure setup, while GitLab CI/CD enables continuous delivery. Using Docker ensures the application runs in a consistent environment across development and production. Deploying via tags allows controlled releases and versioning, which is essential for stable production systems. SSH-based deployment allows secure remote execution on the AWS server without manual intervention.

**Location in Project/code:**
- infra/main.tf : VPC, subnet, EC2, security group
- infra/variables.tf : region, instance type, key name
- infra/install_nginx.sh : server setup script
- .gitlab-ci.yml : backend-image & deploy-backend jobs
- GitLab CI/CD variables : SSH_PRIVATE_KEY, SERVER_IP, SERVER_USER, SSH_KNOWN_HOST
- backend/Dockerfile : backend image build
- AWS EC2 : running Docker container

---
---
### Feature 80 : Deploy frontend to cloud
**Assignee:** Sama
**Solution & Reason:**  
Solution: Deployed the frontend Angular application as a Docker container alongside the backend on the same EC2 instances. The frontend Dockerfile uses a multi-stage build:
the first stage builds the Angular app with Node.js, and the second stage copies the built static files into an Nginx container. The apiUrl in environment.ts was changed    
from http://localhost:8000/api to /api (relative URL), so the browser sends API requests to the same host that served the frontend. The ALB uses path-based routing to direct
traffic: requests matching /api/* are forwarded to the backend target group (port 8000), and all other requests go to the frontend target group (port 80). A separate       
frontend security group allows port 80 traffic from the ALB. The frontend Docker image is built with --platform linux/amd64 and FROM --platform=$BUILDPLATFORM to support
cross-compilation from Apple Silicon. A .dockerignore file excludes node_modules to prevent ARM binaries from breaking the amd64 build.

Reason: Running the frontend on the same EC2 instances avoids extra infrastructure (no separate S3 bucket or EC2 instances needed). Using a relative API URL (/api) means the
frontend works with any ALB DNS without hardcoding URLs. ALB path-based routing cleanly separates frontend and backend traffic without needing an Nginx reverse proxy. The
cross-platform build fixes were necessary because Docker images built on Apple Silicon produce ARM binaries that cannot run on x86_64 EC2 instances.


**Location in Project/code:**
- frontend/src/environment.ts : changed apiUrl to relative /api
- frontend/Dockerfile : multi-stage build with Nginx, cross-platform support
- frontend/.dockerignore : excludes node_modules for clean builds
- frontend/nginx.conf : Nginx configuration (if created)
- infra/main.tf : frontend security group, frontend target group, ALB path-based routing rule
- infra/variables.tf : frontend_registry_image_path, frontend_image_tag
- infra/terraform.tfvars : frontend image registry path
- infra/backend_user_data.sh.tftpl : pulls and runs frontend container alongside backend
- .gitlab-ci.yml : frontend-image job for building and pushing frontend Docker image
- deploy.sh : builds and pushes frontend image

---

---
### Feature 85 : Make backend scalable ( auto scaling)
**Assignee:** Armin
**Solution & Reason:**  
Solution: Extended the single-EC2 deployment to a highly available, auto-scaling architecture on AWS using Terraform. The infrastructure includes a VPC with two public
subnets across different availability zones, an Application Load Balancer (ALB) with path-based routing, an Auto Scaling Group (ASG) with launch templates, and an RDS SQL   
Server Express instance in private subnets. The ASG is configured with a minimum of 2 instances, maximum of 4, and scales automatically based on CPU utilization (target 50%)
using a target tracking scaling policy. Each EC2 instance runs a user_data script (templated with Terraform's templatefile function) that installs Docker, authenticates    
with the GitLab Container Registry, creates the database if it doesn't exist using sqlcmd, pulls both backend and frontend images, and runs them as containers. A rolling
instance refresh strategy ensures zero-downtime deployments when the launch template is updated. Terraform state is stored in an S3 bucket (remote backend) so CI pipelines
and local deployments share the same state, preventing "already exists" errors. The deploy.sh script automates the full workflow: creating the S3 bucket if needed, building
amd64 Docker images, pushing to the registry, running Terraform, triggering instance refresh, waiting for healthy instances, and seeding the database. The GitLab CI/CD
pipeline was updated to support this architecture — when a new tag is pushed, CI builds both images with --platform linux/amd64, deploys via Terraform, triggers instance
refresh, waits for healthy instances, then seeds the database. A GORM bug causing duplicate ORDER BY columns on MSSQL was fixed by replacing Order("id desc").First() with
Last() in the percentage handler.

Reason: Auto scaling ensures the backend handles increased load by automatically adding instances, while the ALB distributes requests across multiple availability zones for
high availability. Using RDS for the database separates the data layer from the compute layer, making it persistent across instance replacements. The rolling instance
refresh strategy ensures zero-downtime deployments. The S3 remote backend for Terraform state was essential to prevent orphaned resources and "already exists" errors when   
deploying from CI — without it, every pipeline run started with empty state and tried to recreate everything. The --platform linux/amd64 flag was necessary because Apple
Silicon Macs produce ARM images incompatible with x86_64 EC2 instances. Storing secrets in .auto.tfvars (gitignored) and GitLab CI/CD variables keeps sensitive data out of
the repository.

**Location in Project/code:**
- i - infra/main.tf : VPC, subnets, ALB, ASG, launch template, RDS, security groups, scaling policy, S3 remote backend, path-based routing
- infra/variables.tf : all variable definitions including ASG capacity, DB credentials, registry config
- infra/terraform.tfvars : non-secret variable values
- infra/terraform.secrets.auto.tfvars : secrets (gitignore)
- infra/backend_user_data.sh.tftpl : EC2 startup script template (Docker install, DB creation, backend + frontend containers)
- infra/outputs.tf : ALB DNS name, RDS endpoint
- deploy.sh : automated build, push, terraform apply, S3 bucket creation, instance refresh, health check wait, seed
- .gitlab-ci.yml : backend-image, frontend-image, deploy-thermometer-scalable, seed-backend-data jobs
- backend/handlers/percentage.go : GORM MSSQL fix for percentage query

---
---
### Feature 90 : Fix CI/CD pipeline and add S3 remote backend for Terraform state
**Assignee:** Armin, Sama
**Solution & Reason:**  
Solution: Fixed several issues in the CI/CD pipeline that prevented successful automated deployments. The frontend-image job had a typo (docker:27:dind instead of         
docker:27-dind) which caused the Docker-in-Docker service to fail. The hashicorp/terraform image needed an entrypoint override (entrypoint: [""]) because its default        
entrypoint is the terraform binary, blocking shell commands like apk add. The TF_VAR_db_username and TF_VAR_db_password variables were referencing themselves in the YAML
($TF_VAR_db_username: $TF_VAR_db_username), creating a circular reference that resulted in empty values and "Invalid master user name" errors. These were removed since      
GitLab CI already passes them as environment variables directly. The terraform apply command needed aws-cli and curl installed for triggering instance refresh and health
checks. An S3 remote backend (thermometer-tf-state-45) was added to store the Terraform state file persistently. Without this, every CI run started with empty state, tried
to create all resources from scratch, and failed with "already exists" errors when a previous run had partially succeeded. The S3 bucket is auto-created in both deploy.sh
and the CI pipeline using aws s3 mb so it works after a Learner Lab restart. The deploy job now triggers an instance refresh after terraform apply, then waits for both
backend and frontend health checks before the seed job runs.

Reason: Without the S3 remote backend, the CI pipeline could only deploy once — any subsequent run or failed run left orphaned AWS resources with no state file to track     
them. The S3 backend ensures CI and local deployments share the same state, enabling true continuous deployment where each new tag updates the existing infrastructure
instead of recreating it. The health check wait loops prevent the seed job from running before instances are ready, which caused seed data to be lost when old instances were
replaced. The entrypoint override and variable fixes were necessary because the hashicorp/terraform Docker image and GitLab CI variable expansion behave differently than
expected.


**Location in Project/code:**
- .gitlab-ci.yml : fixed dind typo, terraform entrypoint override, removed circular variable references, added aws-cli/curl install, S3 bucket auto-creation, instance
  refresh, health check wait loops
    - infra/main.tf : added backend "s3" block for remote state storage
    - deploy.sh : added S3 bucket auto-creation before terraform init
    - .gitignore : added .terraform/ directory


---
---
### Feature 95 : Create AWS architecture diagram
**Assignee:** Sama
**Solution & Reason:**  
I created an AWS architecture diagram using Draw.io. It took me a while to get it right. First, I tried a few sketches on paper to organize my ideas, and then I finally built the diagram in Draw.io.
**Location in Project/code:**
- aws architecture diagram is placed inside the document.md
- document-> aws-architecture-diagram.png
---

---
### Feature 96 : Create md document
**Assignee:** Sama
**Solution & Reason:**  
I created a Markdown (MD) document from our Word document, which we updated after resolving each issue. I then added this MD file to the project.
**Location in Project/code:**
- inside document map, document.md

---

## AWS Architecture Diagram

Here is the architecture diagram we created:
![AWS architecture diagram](aws-architecture-diagram.png)


