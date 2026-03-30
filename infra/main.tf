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


resource "aws_instance" "thermometer_server" {
  #ubuntu server
  ami = "ami-0fc5d935ebf8bc3bc"
  #size of the server
  instance_type               = var.instance_type
  vpc_security_group_ids      = [aws_security_group.thermometer_security_group.id]
  associate_public_ip_address = true
  key_name                    = var.key_name

  #install nginx
  user_data = file("install_nginx.sh")

  tags = {
    Name = "thermometer_server"
  }
}
