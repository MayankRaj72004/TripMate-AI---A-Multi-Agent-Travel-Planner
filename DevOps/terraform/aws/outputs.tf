output "app_public_ip" {
  description = "Elastic IP address of the TripMate application server."
  value       = aws_eip.app.public_ip
}

output "app_url" {
  description = "Demo URL for the TripMate application."
  value       = "http://${aws_eip.app.public_ip}:8000"
}

output "render_postgres_allowlist_cidr" {
  description = "Add this /32 CIDR to the Render PostgreSQL external IP allow list."
  value       = "${aws_eip.app.public_ip}/32"
}

output "nagios_public_ip" {
  description = "Public IPv4 address of the Nagios server."
  value       = aws_instance.nagios.public_ip
}

output "nagios_url" {
  description = "Nagios web dashboard URL (restricted to admin_cidr)."
  value       = "http://${aws_instance.nagios.public_ip}/nagios4"
}
