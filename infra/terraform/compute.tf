data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_instance" "k3s" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.node.id]
  key_name               = var.key_name

  # No access keys on the VM: AWS credentials come from the instance profile.
  iam_instance_profile = var.instance_profile

  # IMDSv2 only. Hop limit 2 lets pods (Fluent Bit, the app's S3 client) use the role.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  monitoring    = true
  ebs_optimized = true

  root_block_device {
    volume_size           = 30
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  # Automated bootstrap: k3s, Docker, AWS CLI, Helm, repo checkout.
  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    prefix      = var.prefix
    github_repo = var.github_repo
    region      = var.region
  })
  user_data_replace_on_change = true

  tags = { Name = "${var.prefix}-k3s-server" }
}

# Stable public address for the ingress (Learner Lab stops/starts the VM between sessions).
resource "aws_eip" "k3s" {
  domain   = "vpc"
  instance = aws_instance.k3s.id
  tags     = { Name = "${var.prefix}-eip" }

  depends_on = [aws_internet_gateway.igw]
}
