output "instance_id" {
  description = "EC2 instance id"
  value       = aws_instance.k3s.id
}

output "public_ip" {
  description = "Public IP address of the instance"
  value       = aws_instance.k3s.public_ip
}

output "app_url" {
  description = "Address of the web app (reachable from allowed_http_cidrs only)"
  value       = "http://${aws_instance.k3s.public_ip}/"
}

output "ssm_session_command" {
  description = "Opens a shell on the instance through SSM (needs the Session Manager plugin for the AWS CLI)"
  value       = "aws ssm start-session --target ${aws_instance.k3s.id} --region ${var.region}"
}