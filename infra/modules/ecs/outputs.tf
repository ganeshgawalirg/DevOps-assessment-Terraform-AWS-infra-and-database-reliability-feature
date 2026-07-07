output "alb_dns_name" {
  value = aws_lb.main.dns_name
}

output "service_sg_id" {
  description = "SG of the ECS tasks, used by the rds module to allow db access"
  value       = aws_security_group.service.id
}

output "cluster_name" {
  value = aws_ecs_cluster.main.name
}
