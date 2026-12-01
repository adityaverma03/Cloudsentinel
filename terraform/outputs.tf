output "web_private_ip" {
  value = aws_instance.web.private_ip
}
output "web_public_ip" {
  value = aws_instance.web.public_ip
}
output "nagios_private_ip" {
  value = aws_instance.nagios.private_ip
}
output "nagios_public_ip" {
  value = aws_instance.nagios.public_ip
}
