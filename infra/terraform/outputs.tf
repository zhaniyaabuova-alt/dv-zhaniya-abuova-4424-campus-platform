output "vpc_id" {
  value = aws_vpc.main.id
}

output "vpc_cidr" {
  value = aws_vpc.main.cidr_block
}

output "public_subnet" {
  value = "${aws_subnet.public.id} (${aws_subnet.public.cidr_block})"
}

output "private_subnet" {
  value = "${aws_subnet.private.id} (${aws_subnet.private.cidr_block})"
}

output "node_public_ip" {
  description = "Elastic IP of the k3s node. App URL: http://<ip>/"
  value       = aws_eip.k3s.public_ip
}

output "node_private_ip" {
  value = aws_instance.k3s.private_ip
}

output "ssh_command" {
  value = "ssh -i ~/.ssh/labsuser.pem ubuntu@${aws_eip.k3s.public_ip}"
}

output "ecr_repository_url" {
  value = aws_ecr_repository.app.repository_url
}

output "backup_bucket" {
  value = terraform_data.bucket["backups"].output
}

output "uploads_bucket" {
  value = terraform_data.bucket["uploads"].output
}

output "log_group" {
  value = aws_cloudwatch_log_group.k8s.name
}

output "secret_parameters" {
  value = [for p in aws_ssm_parameter.secret : p.name]
}
