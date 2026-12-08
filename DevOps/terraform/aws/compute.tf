data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical (Ubuntu)

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_instance" "app" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.app_instance_type
  key_name                    = var.key_name
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.app.id]
  associate_public_ip_address = true

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name    = "${var.project_name}-app-server"
    Role    = "application"
    Project = var.project_name
  }

  lifecycle {
    ignore_changes = [ami]
  }
}

# A stable public IP is useful for Render's PostgreSQL IP allow list.
resource "aws_eip" "app" {
  domain = "vpc"

  # The provider notes that the Internet Gateway should exist first.
  depends_on = [aws_internet_gateway.tripmate]

  tags = {
    Name    = "${var.project_name}-app-eip"
    Project = var.project_name
  }
}

resource "aws_eip_association" "app" {
  allocation_id = aws_eip.app.id
  instance_id   = aws_instance.app.id
}

resource "aws_instance" "nagios" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.nagios_instance_type
  key_name                    = var.key_name
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.nagios.id]
  associate_public_ip_address = true

  root_block_device {
    volume_size           = 12
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name    = "${var.project_name}-nagios-server"
    Role    = "monitoring"
    Project = var.project_name
  }

  lifecycle {
    ignore_changes = [ami]
  }
}
