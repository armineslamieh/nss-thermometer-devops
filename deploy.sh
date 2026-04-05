#!/bin/bash
 # References:
  # https://docs.gitlab.com/user/packages/container_registry/
  # https://developer.hashicorp.com/terraform/tutorials/automation/automate-terraform
  # https://dev.to/danielslapelis/building-a-simple-ci-cd-pipeline-with-gitlab-terraform-and-amazon-web-services-2108


# i made this file for automating the proccess of building image and pushing to the registery for testing the eterraform manually.

source .env
set -e

#CONFIG
IMAGE_TAG="v0.1.4"
PROJECT_PATH="saxionnl/hbo-ict/2.3-devops/2025-2026/exam-regular/45"
BACKEND_IMAGE_NAME="registry.gitlab.com/$PROJECT_PATH/backend:$IMAGE_TAG"
FRONTEND_IMAGE_NAME="registry.gitlab.com/$PROJECT_PATH/frontend:$IMAGE_TAG"

#LOGIN
echo "Logging into GitLab registry..."
echo "$REGISTRY_PASSWORD" | docker login registry.gitlab.com -u "$REGISTRY_USER" --password-stdin

#BUILD
echo "Building BACKEND Docker image..."
docker build --platform linux/amd64 -t $BACKEND_IMAGE_NAME ./backend
echo "Building FRONTEND Docker image..."
docker build --platform linux/amd64 --no-cache -t $FRONTEND_IMAGE_NAME ./frontend


#PUSH
echo "Pushing BACKEND Docker image..."
docker push $BACKEND_IMAGE_NAME

echo "Pushing FRONTEND Docker image..."
docker push $FRONTEND_IMAGE_NAME

#TERRAFORM
echo "Running Terraform..."
cd infra

# create S3 bucket for terraform state if it doesn't exist (needed after learner lab restart)
aws s3 mb s3://thermometer-tf-state-45 --region us-east-1 2>/dev/null || true

terraform init
terraform apply -auto-approve \
  -var="backend_image_tag=$IMAGE_TAG" \
  -var="frontend_image_tag=$IMAGE_TAG"

#instance refresh command
aws autoscaling start-instance-refresh --auto-scaling-group-name thermometer-backend-asg --region us-east-1

ALB_DNS=$(terraform output -raw alb_dns_name)

#WAIT FOR HEALTHY INSTANCES
echo "Waiting for backend..."
for i in $(seq 1 30); do
  STATUS=$(curl -s -o /dev/null -w "%{http_code}" "http://$ALB_DNS/api/goals" 2>/dev/null)
  if [ "$STATUS" = "200" ]; then
    echo "Backend is healthy!"
    break
  fi
  if [ "$i" = "30" ]; then
    echo "Timed out waiting for healthy instances"
    exit 1
  fi
  echo "Waiting... (attempt $i/30)"
  sleep 20
done



echo "Checking frontend..."
for i in $(seq 1 30); do
  FRONT_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "http://$ALB_DNS")
  echo "Frontend status: $FRONT_STATUS"

  if [ "$FRONT_STATUS" = "200" ]; then
    echo "Frontend is healthy!"
    break
  fi

  if [ "$i" = "30" ]; then
    echo "Timed out waiting for frontend to be healthy"
    exit 1
  fi

  echo "Waiting... (attempt $i/30)"
  sleep 5
done

cd ..
#SEED
echo "Seeding backend data..."
docker build -t seed-image ./seed-application
docker run --rm -e BACKEND_URL="http://$ALB_DNS" seed-image

echo "Done!"