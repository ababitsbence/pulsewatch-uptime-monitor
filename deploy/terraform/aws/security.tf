# No SSH: the instance is managed through SSM Session Manager (see iam.tf and outputs.tf)
resource "aws_security_group" "k3s" {
  name        = "${var.project}-k3s"
  description = "PulseWatch k3s instance: web app from allowed addresses only, no SSH"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project}-k3s"
  }
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  for_each = toset(var.allowed_http_cidrs)

  security_group_id = aws_security_group.k3s.id
  description       = "Web app from ${each.value}"
  cidr_ipv4         = each.value
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

# The instance has to reach the internet: k3s download, container registry, SSM service
# trivy:ignore:AVD-AWS-0104
resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.k3s.id
  description       = "All outbound traffic"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}