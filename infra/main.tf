# Your code here
# References:
# https://developer.hashicorp.com/terraform/tutorials/aws-get-started
# https://dev.to/techworld_with_nana/complete-terraform-course-beginner-to-advanced-2021-262a (YouTube: Complete Terraform Course - TechWorld with Nana)
# https://devopscube.com/terraform-autoscaling-group/ (Terraform ASG with ALB tutorial)
# https://registry.terraform.io/providers/hashicorp/aws/latest/docs
# https://developer.hashicorp.com/terraform/tutorials/aws-get-started/aws-create
# https://scalr.com/learning-center/terraform-modules-explained/

# Tell Terraform which provider to use and which version to avoid using an outdated one
# backend "s3" stores the terraform state in an S3 bucket so CI and local runs share the same state
# this prevents "already exists" errors when deploying from different machines or CI pipelines
terraform {
  backend "s3" {
    bucket = "thermometer-tf-state-45"
    key    = "terraform.tfstate"
    region = "us-east-1"
  }
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.17.0"
    }
  }
}

provider "aws" {
  region = var.region
}

#this is for only one instance
# resource "aws_security_group" "thermometer_security_group" {
#   name        = "thermometer_security_group"
#   description = "Allow SSH, HTTP, and backend access"
#   vpc_id      = aws_vpc.thermometer_vpc.id
#
#   #igress for incoming traffic
#   #  allow ssh access (local)
#   ingress {
#     description = "SSH access"
#     from_port   = 22
#     to_port     = 22
#     protocol    = "tcp"
#     cidr_blocks = ["0.0.0.0/0"]
#   }
#
#   # allow http traffic (frontend/website)
#   ingress {
#     description = "HTTP access"
#     from_port   = 80
#     to_port     = 80
#     protocol    = "tcp"
#     cidr_blocks = ["0.0.0.0/0"]
#   }
#
#   # allow backend traffic
#   ingress {
#     description = "Backend access"
#     from_port   = 8000
#     to_port     = 8000
#     protocol    = "tcp"
#     cidr_blocks = ["0.0.0.0/0"]
#   }
#
#   # allow all outgoing traffic
#   egress {
#     # from port 0 to 0 means everything
#     description = "Allow all outgoing traffic"
#     from_port   = 0
#     to_port     = 0
#     # -1 means all protocols
#     protocol = "-1"
#     # everything goes to the internet
#     cidr_blocks = ["0.0.0.0/0"]
#   }
#
#   tags = {
#     Name = "thermometer_security_group"
#   }
# }

resource "aws_vpc" "thermometer_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "thermometer-vpc"
  }
}

#this subnet service has been used for deploying only one EC2.
# resource "aws_subnet" "thermometer_public_subnet" {
#   vpc_id                  = aws_vpc.thermometer_vpc.id
#   cidr_block              = var.public_subnet_cidr
#   map_public_ip_on_launch = true
#
#   tags = {
#     Name = "thermometer-public-subnet"
#   }
# }

resource "aws_internet_gateway" "thermometer_igw" {
  vpc_id = aws_vpc.thermometer_vpc.id

  tags = {
    Name = "thermometer-igw"
  }
}

resource "aws_route_table" "thermometer_public_rt" {
  vpc_id = aws_vpc.thermometer_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.thermometer_igw.id
  }

  tags = {
    Name = "thermometer-public-rt"
  }
}

resource "aws_route_table_association" "public_assoc" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.thermometer_public_rt.id
}


#finding the latest ami id.
data "aws_ami" "ubuntu" {
  most_recent = true

  owners = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

#this was for deploying only one backend instance
# resource "aws_instance" "thermometer_server" {
#   ami                         = data.aws_ami.ubuntu.id
#   instance_type               = var.instance_type
#   subnet_id                   = aws_subnet.thermometer_public_subnet.id
#   vpc_security_group_ids      = [aws_security_group.thermometer_security_group.id]
#   associate_public_ip_address = true
#   key_name                    = var.key_name
#
#
#   user_data = file("${path.module}/install_docker.sh")
#
#   tags = {
#     Name = "thermometer-server"
#   }
# }

#finding the availabilities and combining with subnets.
data "aws_availability_zones" "available" {}

locals {
  public_subnets = {
    for idx, cidr in var.public_subnet_cidrs :
    "public_${idx}" => {
      cidr = cidr
      az   = data.aws_availability_zones.available.names[idx]
    }
  }

  private_db_subnets = {
    for idx, cidr in var.private_db_subnet_cidrs :
    "private_db_${idx}" => {
      cidr = cidr
      az   = data.aws_availability_zones.available.names[idx]
    }
  }
}

resource "aws_subnet" "public" {
  for_each = local.public_subnets

  vpc_id                  = aws_vpc.thermometer_vpc.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = true

  tags = {
    Name = "thermometer-${each.key}"
  }
}

resource "aws_subnet" "private_db" {
  for_each = local.private_db_subnets

  vpc_id            = aws_vpc.thermometer_vpc.id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az

  tags = {
    Name = "thermometer-${each.key}"
  }
}

resource "aws_security_group" "alb" {
  name        = "thermometer-alb-sg"
  description = "Allow HTTP to ALB"
  vpc_id      = aws_vpc.thermometer_vpc.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "backend" {
  name        = "thermometer-backend-sg"
  description = "Allow backend traffic from ALB and SSH"
  vpc_id      = aws_vpc.thermometer_vpc.id

  ingress {
    from_port       = 8000
    to_port         = 8000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "db" {
  name        = "thermometer-db-sg"
  description = "Allow SQL Server traffic from backend instances"
  vpc_id      = aws_vpc.thermometer_vpc.id

  ingress {
    from_port       = 1433
    to_port         = 1433
    protocol        = "tcp"
    security_groups = [aws_security_group.backend.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "frontend" {
  name        = "thermometer-frontend-sg"
  description = "Allow frontend traffic from http request (website)"
  vpc_id      = aws_vpc.thermometer_vpc.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_db_subnet_group" "thermometer" {
  name       = "thermometer-db-subnet-group"
  subnet_ids = [for s in aws_subnet.private_db : s.id]

  tags = {
    Name = "thermometer-db-subnet-group"
  }
}

resource "aws_db_instance" "thermometer" {
  identifier             = "thermometer-db"
  engine                 = "sqlserver-ex"
  engine_version         = "16.00"
  instance_class         = "db.t3.small"
  allocated_storage      = 20
  username               = var.db_username
  password               = var.db_password
  db_subnet_group_name   = aws_db_subnet_group.thermometer.name
  vpc_security_group_ids = [aws_security_group.db.id]
  skip_final_snapshot    = true
  publicly_accessible    = false
  multi_az               = false
  license_model          = "license-included"
}

resource "aws_launch_template" "backend" {
  name_prefix   = "thermometer-backend-"
  image_id      = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  key_name      = var.key_name

  vpc_security_group_ids = [aws_security_group.backend.id, aws_security_group.frontend.id]

  user_data = base64encode(templatefile("${path.module}/backend_user_data.sh.tftpl", {
    registry_url        = var.registry_url
    registry_user       = var.registry_user
    registry_password   = var.registry_password
    registry_image_path = var.registry_image_path
    frontend_registry_image_path = var.frontend_registry_image_path
    backend_image_tag   = var.backend_image_tag
    frontend_image_tag  = var.frontend_image_tag
    db_username         = var.db_username
    db_password         = var.db_password
    db_endpoint         = aws_db_instance.thermometer.address
    db_name             = var.db_name
  }))
}


resource "aws_lb_target_group" "backend-tg" {
  name     = "thermometer-backend-tg"
  port     = 8000
  protocol = "HTTP"
  vpc_id   = aws_vpc.thermometer_vpc.id

  health_check {
    path     = "/api/goals"
    port     = "8000"
    protocol = "HTTP"
    matcher  = "200"
  }
}


resource "aws_lb_target_group" "frontend-tg" {
  name     = "thermometer-frontend-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.thermometer_vpc.id

  health_check {
    path     = "/"
    port     = "80"
    protocol = "HTTP"
    matcher  = "200"
  }
}

resource "aws_lb" "thermometer-lb" {
  name               = "thermometer-lb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = [for s in aws_subnet.public : s.id]
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.thermometer-lb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.frontend-tg.arn
  }
}

/////////////////
resource "aws_lb_listener_rule" "backend-api" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 100
  condition {
    path_pattern {
      values = ["/api/*"]
    }
  }

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.backend-tg.arn
  }
}
/////////////////


resource "aws_autoscaling_group" "backend" {
  name                      = "thermometer-backend-asg"
  desired_capacity          = var.asg_desired_capacity
  min_size                  = var.asg_min_size
  max_size                  = var.asg_max_size
  vpc_zone_identifier       = [for s in aws_subnet.public : s.id]
  target_group_arns         = [
    aws_lb_target_group.backend-tg.arn,
    aws_lb_target_group.frontend-tg.arn
  ]

  health_check_type         = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.backend.id
    version = "$Latest"
  }

  instance_refresh {
    strategy = "Rolling"
    triggers = ["launch_template"]
  }
}

resource "aws_autoscaling_policy" "cpu" {
  name                   = "thermometer-cpu-scaling"
  autoscaling_group_name = aws_autoscaling_group.backend.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }

    target_value = 50.0
  }
}