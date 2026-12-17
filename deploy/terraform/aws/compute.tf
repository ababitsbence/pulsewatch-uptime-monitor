# Latest Ubuntu 24.04 LTS image, published by Canonical as an SSM parameter
data "aws_ssm_parameter" "ubuntu_ami" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

resource "aws_instance" "k3s" {
  ami                         = data.aws_ssm_parameter.ubuntu_ami.insecure_value
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.k3s.id]
  iam_instance_profile        = aws_iam_instance_profile.instance.name
  associate_public_ip_address = true

  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    k3s_version = var.k3s_version
    app_repo    = var.app_repo
    deploy_ref  = var.deploy_ref
  })
  # A changed start-up script replaces the instance, so it always matches the code
  user_data_replace_on_change = true

  # IMDSv2 only, and a hop limit of 1 keeps the instance credentials away from pods
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  # T instances default to "unlimited" credits, which can add charges. "standard" caps the cost.
  dynamic "credit_specification" {
    for_each = startswith(var.instance_type, "t") ? [1] : []

    content {
      cpu_credits = "standard"
    }
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size_gb
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name = "${var.project}-k3s"
  }

  lifecycle {
    # A newer Ubuntu image must not replace a running instance
    ignore_changes = [ami]
  }
}