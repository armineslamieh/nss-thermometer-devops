# References:
# https://developer.hashicorp.com/terraform/language/values/variables

variable "region" {
  type = string
}

variable "instance_type" {
  type = string
}

variable "key_name" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "public_subnet_cidrs" {
  type = list(string)
}

variable "private_db_subnet_cidrs" {
  type = list(string)
}

variable "asg_desired_capacity" {
  type = number
}

variable "asg_min_size" {
  type = number
}

variable "asg_max_size" {
  type = number
}

variable "backend_image_tag" {
  type = string
}

variable "frontend_image_tag" {
  type = string
}

variable "registry_url" {
  type = string
}

variable "registry_image_path" {
  type = string
}

variable "frontend_registry_image_path" {
  type = string
}
variable "registry_user" {
  type      = string
  sensitive = true
}

variable "registry_password" {
  type      = string
  sensitive = true
}

variable "db_username" {
  type      = string
  sensitive = true
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "db_name" {
  type = string
}
