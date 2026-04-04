region        = "us-east-1"
instance_type = "t3.medium"
key_name      = "thermometer-key"
vpc_cidr      = "10.0.0.0/16"

public_subnet_cidrs     = ["10.0.1.0/24", "10.0.2.0/24"]
private_db_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24"]

asg_desired_capacity = 2
asg_min_size         = 2
asg_max_size         = 4

backend_image_tag   = "v0.1.1"
frontend_image_tag = "v0.1.1"
registry_url        = "registry.gitlab.com"
registry_image_path = "registry.gitlab.com/saxionnl/hbo-ict/2.3-devops/2025-2026/exam-regular/45/backend"
frontend_registry_image_path = "registry.gitlab.com/saxionnl/hbo-ict/2.3-devops/2025-2026/exam-regular/45/frontend"

db_name = "thermometer"