variable "region" {
  description = "AWS region"
  default     = "ap-south-1"
}

variable "public_key_path" {
  description = "Path of SSH public key"
  default     = "~/.ssh/cloudsentinel-key.pub"
}

variable "web_instance_type" {
  default = "t3.micro"
}

variable "nagios_instance_type" {
  default = "t3.small"
}
