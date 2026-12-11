# Least-privilege firewall for the k3s node.
#   80/443  from anywhere   -> Traefik ingress (the only public entry)
#   22      from my IP only -> SSH for administration
# Nothing else is open: MySQL 3306, kube-apiserver 6443, Prometheus,
# Grafana and the kubelet are NOT reachable from the internet.

resource "aws_security_group" "node" {
  name        = "${var.prefix}-node-sg"
  description = "k3s node: HTTP/HTTPS public, SSH from admin IP only"
  vpc_id      = aws_vpc.main.id

  tags = { Name = "${var.prefix}-node-sg" }
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.node.id
  description       = "HTTP to Traefik ingress"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_ingress_rule" "https" {
  security_group_id = aws_security_group.node.id
  description       = "HTTPS to Traefik ingress"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_security_group_ingress_rule" "ssh_admin" {
  security_group_id = aws_security_group.node.id
  description       = "SSH from the admin laptop only"
  cidr_ipv4         = var.my_ip_cidr
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}

resource "aws_vpc_security_group_ingress_rule" "intra_vpc" {
  security_group_id = aws_security_group.node.id
  description       = "Node-to-node traffic inside the VPC (for a 2nd k3s node)"
  cidr_ipv4         = var.vpc_cidr
  ip_protocol       = "-1"
}

# Egress is needed to pull images (ECR, Docker Hub), reach SSM, S3 and CloudWatch.
resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.node.id
  description       = "Outbound for image pulls and AWS APIs"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
