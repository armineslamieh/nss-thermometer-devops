# Your variables here
variable "region" {
  default = "us-east-1"
}


variable "instance_type" {
  default = "t3.medium"
}

variable "key_name" {
  default = "thermometer-key"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet"
  default     = "10.0.0.0/24"
}
