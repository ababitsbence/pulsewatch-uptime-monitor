variable "region" {
  description = "AWS region"
  type        = string
  default     = "eu-central-1"
}

variable "project" {
  description = "Name prefix for the resources"
  type        = string
  default     = "pulsewatch"
}

variable "instance_type" {
  description = "EC2 instance type. The stack needs about 2 GiB of memory, so t3.small is the smallest sensible size."
  type        = string
  default     = "t3.small"
}

variable "root_volume_size_gb" {
  description = "Size of the root volume in GiB"
  type        = number
  default     = 20
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC"
  type        = string
  default     = "10.20.0.0/16"
}

variable "subnet_cidr" {
  description = "CIDR block of the public subnet"
  type        = string
  default     = "10.20.1.0/24"
}

variable "allowed_http_cidrs" {
  description = "Addresses that may reach the web app on port 80, for example [\"203.0.113.10/32\"]. There is no default on purpose."
  type        = list(string)

  validation {
    condition     = length(var.allowed_http_cidrs) > 0
    error_message = "Give at least one CIDR block."
  }

  validation {
    condition     = alltrue([for cidr in var.allowed_http_cidrs : can(cidrhost(cidr, 0))])
    error_message = "Every entry must be a valid CIDR block, for example 203.0.113.10/32."
  }

  validation {
    condition     = !contains(var.allowed_http_cidrs, "0.0.0.0/0")
    error_message = "0.0.0.0/0 would open the app to the whole internet. Use your own address."
  }
}

variable "k3s_version" {
  description = "k3s release to install"
  type        = string
  default     = "v1.37.2+k3s1"
}