output "state_bucket" {
  description = "Name of the bucket that holds the Terraform state"
  value       = aws_s3_bucket.state.id
}

output "init_command" {
  description = "Command that initializes the main stack with this bucket"
  value       = "terraform init -backend-config=\"bucket=${aws_s3_bucket.state.id}\""
}