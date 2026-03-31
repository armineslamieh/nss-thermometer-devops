# Your code here
#https://developer.hashicorp.com/terraform/tutorials/aws-get-started/aws-create
#https://scalr.com/learning-center/terraform-modules-explained/

# Tell Terraform which provider to use and which version to avoid using an outdated one
terraform {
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

resource "aws_security_group" "thermometer_security_group" {
  name        = "thermometer_security_group"
  description = "Allow SSH, HTTP, and backend access"
  vpc_id      = aws_vpc.thermometer_vpc.id

  #igress for incoming traffic
  #  allow ssh access (local)
  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # allow http traffic (frontend/website)
  ingress {
    description = "HTTP access"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # allow backend traffic
  ingress {
    description = "Backend access"
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # allow all outgoing traffic
  egress {
    # from port 0 to 0 means everything
    description = "Allow all outgoing traffic"
    from_port   = 0
    to_port     = 0
    # -1 means all protocols
    protocol = "-1"
    # everything goes to the internet
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "thermometer_security_group"
  }
}

resource "aws_vpc" "thermometer_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "thermometer-vpc"
  }
}

resource "aws_subnet" "thermometer_public_subnet" {
  vpc_id                  = aws_vpc.thermometer_vpc.id
  cidr_block              = var.public_subnet_cidr
  map_public_ip_on_launch = true

  tags = {
    Name = "thermometer-public-subnet"
  }
}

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

resource "aws_route_table_association" "thermometer_public_rta" {
  subnet_id      = aws_subnet.thermometer_public_subnet.id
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

resource "aws_instance" "thermometer_server" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.thermometer_public_subnet.id
  vpc_security_group_ids      = [aws_security_group.thermometer_security_group.id]
  associate_public_ip_address = true
  key_name                    = var.key_name


  user_data = file("${path.module}/install_docker.sh")

  tags = {
    Name = "thermometer-server"
  }
}
