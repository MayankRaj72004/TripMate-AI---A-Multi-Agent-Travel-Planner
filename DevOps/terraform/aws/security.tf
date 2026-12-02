resource "aws_security_group" "app" {
  name        = "${var.project_name}-app-sg"
  description = "Access rules for the TripMate FastAPI EC2 instance."
  vpc_id      = aws_vpc.tripmate.id

  ingress {
    description = "SSH only from the administrator IP."
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  ingress {
    description = "Public access to the demo web application."
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description     = "Allow Nagios to ping the application host."
    from_port       = 8
    to_port         = -1
    protocol        = "icmp"
    security_groups = [aws_security_group.nagios.id]
  }

  egress {
    description = "Allow the app to call Render PostgreSQL and external APIs."
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "${var.project_name}-app-sg"
    Project = var.project_name
  }
}

resource "aws_security_group" "nagios" {
  name        = "${var.project_name}-nagios-sg"
  description = "Access rules for the Nagios monitoring EC2 instance."
  vpc_id      = aws_vpc.tripmate.id

  ingress {
    description = "SSH only from the administrator IP."
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  ingress {
    description = "Nagios web dashboard protected by Digest auth for demo access."
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow Nagios to check the app and install updates."
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "${var.project_name}-nagios-sg"
    Project = var.project_name
  }
}
