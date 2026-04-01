output "instance_public_ip" {
  value = aws_instance.thermometer_server.public_ip
}

output "instance_public_dns" {
  value = aws_instance.thermometer_server.public_dns
}