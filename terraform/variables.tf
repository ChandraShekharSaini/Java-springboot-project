variable "vpc_cidr" {
  default = "10.0.0.0/16"
}

variable "instance_type" {
  default = "t2.medium"
}

variable "ami_id" {
  description = "Amazon Linux AMI ID for us-east-1"
  type        = string
  default     = "ami-0c02fb55956c7d316" # Amazon Linux 2 AMI (HVM), SSD Volume Type
}

variable "key_name" {
  description = "Name of existing AWS EC2 Key Pair"
  type        = string
  default = "auth_k"
}