output "resource_shared_id" {
  description = "Resource shared ID"
  value       = split("/", data.aws_ram_resource_share.tgw_emea.resource_arns[0])[1]
}
