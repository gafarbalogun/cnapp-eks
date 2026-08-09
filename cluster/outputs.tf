output "vpc_id" {
  value = aws_vpc.vuln_vpc.id
}

output "public_subnet_ids" {
  value = [aws_subnet.vuln_public_subnet_a.id, aws_subnet.vuln_public_subnet_b.id]
}

output "private_subnet_ids" {
  value = [aws_subnet.vuln_private_subnet_a.id, aws_subnet.vuln_private_subnet_b.id]
}

output "controlplane_sg_id" {
  value = aws_security_group.vuln_controlplane_sg.id
}

output "node_sg_id" {
  value = aws_security_group.vuln_node_sg.id
}
