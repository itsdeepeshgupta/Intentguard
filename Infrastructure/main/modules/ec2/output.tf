output "instance_id" {
  value = try(aws_instance.instance[0].id, null)
}

output "private_ip" {
  value = try(aws_instance.instance[0].private_ip, null)
}

output "ami_id" {
  description = "AMI the instance was created from"
  value       = try(aws_instance.instance[0].ami, null)
}

output "security_group_id" {
  value = try(aws_security_group.security_group[0].id, null)
}

output "instance_arn" {
  value = try(aws_instance.instance[0].arn, null)
}

output "availability_zone" {
  value = try(aws_instance.instance[0].availability_zone, null)
}

output "elastic_ip" {
  value = try(aws_eip.eip[0].public_ip, null)
}

output "extra_volume_ids" {
  value = { for name, volume in aws_ebs_volume.extra : name => volume.id }
}

output "public_ip" {
  description = "Public address assigned at launch (null when none)"
  value       = try(aws_instance.instance[0].public_ip, null)
}
