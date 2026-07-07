module "network" {
  source   = "../../modules/network"
  name     = "${var.project}-${var.environment}"
  vpc_cidr = var.vpc_cidr
  azs      = var.azs
}

module "ecs" {
  source          = "../../modules/ecs"
  name            = "${var.project}-${var.environment}"
  region          = var.region
  vpc_id          = module.network.vpc_id
  public_subnets  = module.network.public_subnet_ids
  private_subnets = module.network.private_subnet_ids
  container_image = var.container_image
  container_port  = var.container_port
  task_cpu        = var.task_cpu
  task_memory     = var.task_memory
  desired_count   = var.desired_count
}

module "rds" {
  source              = "../../modules/rds"
  name                = "${var.project}-${var.environment}"
  vpc_id              = module.network.vpc_id
  private_subnets     = module.network.private_subnet_ids
  app_sg_id           = module.ecs.service_sg_id
  instance_class      = var.db_instance_class
  allocated_storage   = var.db_allocated_storage
  multi_az            = var.db_multi_az
  backup_retention    = var.db_backup_retention
  deletion_protection = var.db_deletion_protection
  skip_final_snapshot = var.db_skip_final_snapshot
}
