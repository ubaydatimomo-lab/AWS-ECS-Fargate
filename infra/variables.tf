variable "public_subnets" {
  type        = list(string)
  description = "my vpc subnets"
  default     = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24", "10.0.104.0/24"]
}

variable "private_subnets" {
  type        = list(string)
  description = "my vpc private subnets"
  default     = ["10.0.201.0/24", "10.0.202.0/24", "10.0.203.0/24", "10.0.204.0/24"]
}

variable "vpc_name" {
  type        = string
  description = "the name of my VPC"
  default     = "automate-finest-vpc"
}

variable "azs" {
  type    = list(string)
  default = ["eu-north-1a", "eu-north-1b"]
}

variable "lb_name" {
  type    = string
  default = "ECS-ALB"
}

variable "lb_port" {
  type    = number
  default = "443"
}

variable "lb_protocol" {
  type    = string
  default = "HTTPS"
}

variable "certificate_arn" {
  type    = string
  default = "arn:aws:acm:eu-north-1:062577348446:certificate/27153578-e97a-42c0-b5cf-14d62bc9158d"
}

variable "repository_name" {
  type    = string
  default = "new-it-tools"
}

variable "cluster_name" {
  type    = string
  default = "terracluster"
}
     