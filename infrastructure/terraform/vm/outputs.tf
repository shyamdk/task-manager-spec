# VM Deployment Outputs

output "instance_id" {
  description = "OCID of the compute instance"
  value       = oci_core_instance.app.id
}

output "instance_private_ip" {
  description = "Private IP address of the instance"
  value       = oci_core_instance.app.private_ip
}

output "data_volume_id" {
  description = "OCID of the data volume"
  value       = oci_core_volume.data.id
}

output "ssh_command" {
  description = "SSH command to connect to the instance (via bastion)"
  value       = "ssh -i /path/to/private/key ubuntu@${oci_core_instance.app.private_ip}"
}
