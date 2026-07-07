variable "name" {
  description = "Prefix for resource names"
  type        = string
}

variable "vpc_id" {
  description = "VPC to deploy into"
  type        = string
}

variable "private_subnets" {
  description = "Subnets for the db subnet group"
  type        = list(string)
}

variable "app_sg_id" {
  description = "Security group of the ECS service, the only allowed client"
  type        = string
}

variable "engine_version" {
  description = "Postgres major version"
  type        = string
  default     = "16"
}

variable "instance_class" {
  description = "RDS instance class"
  type        = string
}

variable "allocated_storage" {
  description = "Storage size in GB"
  type        = number
}

variable "db_name" {
  description = "Initial database name"
  type        = string
  default     = "hotels"
}

variable "db_username" {
  description = "Master username"
  type        = string
  default     = "app_admin"
}

variable "multi_az" {
  description = "Enable multi-AZ standby"
  type        = bool
}

variable "backup_retention" {
  description = "Automated backup retention in days"
  type        = number
}

variable "deletion_protection" {
  description = "Protect the instance from accidental deletion"
  type        = bool
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot on destroy"
  type        = bool
}
