terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

data "aws_vpc" "default" {
  default = true
}

resource "aws_key_pair" "cloudsentinel" {
  key_name   = "cloudsentinel-key"
  public_key = file(pathexpand(var.public_key_path))
}

resource "aws_security_group" "cloudsentinel_sg" {
  name        = "cloudsentinel-sg"
  description = "CloudSentinel security group"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "SSH only inside VPC"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.default.cidr_block]
  }
  ingress {
    description = "HTTP website"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    description = "Nagios web UI"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    description = "Flask dashboard"
    from_port   = 5000
    to_port     = 5000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    description = "NRPE agent inside VPC"
    from_port   = 5666
    to_port     = 5666
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.default.cidr_block]
  }
  ingress {
    description = "ICMP ping inside VPC"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [data.aws_vpc.default.cidr_block]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "cloudsentinel-sg", Project = "CloudSentinel" }
}

resource "aws_instance" "web" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.web_instance_type
  key_name               = aws_key_pair.cloudsentinel.key_name
  vpc_security_group_ids = [aws_security_group.cloudsentinel_sg.id]

  tags = { Name = "cloudsentinel-web", Project = "CloudSentinel" }

  lifecycle {
    ignore_changes = [ami]
  }
}

resource "aws_instance" "nagios" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.nagios_instance_type
  key_name               = aws_key_pair.cloudsentinel.key_name
  vpc_security_group_ids = [aws_security_group.cloudsentinel_sg.id]

  root_block_device {
    volume_size = 12
  }

  tags = { Name = "cloudsentinel-nagios", Project = "CloudSentinel" }

  lifecycle {
    ignore_changes = [ami]
  }
}
