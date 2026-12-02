variable "aws_region" {
  description = "AWS region for the TripMate infrastructure."
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Short prefix for resource names and tags."
  type        = string
  default     = "tripmate"
}

variable "key_name" {
  description = "Name of an EC2 key pair already imported into this AWS region."
  type        = string
}

variable "admin_cidr" {
  description = "Your public IP in CIDR format, for example 203.0.113.10/32. Used for SSH and the Nagios web UI."
  type        = string
}

variable "app_instance_type" {
  description = "EC2 instance size for the Dockerized FastAPI application."
  type        = string
  default     = "t3.small"
}

variable "nagios_instance_type" {
  description = "EC2 instance size for the Nagios monitoring server."
  type        = string
  default     = "t3.micro"
}
