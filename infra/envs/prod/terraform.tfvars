project     = "hotel-booking"
environment = "prod"
region      = "ap-south-1"

vpc_cidr = "10.1.0.0/16"
azs      = ["ap-south-1a", "ap-south-1b"]

container_image = "nginx:1.27-alpine"
container_port  = 80
task_cpu        = 512
task_memory     = 1024
desired_count   = 2

# bigger box, multi-az, and guard rails against accidental deletes
db_instance_class      = "db.t3.medium"
db_allocated_storage   = 100
db_multi_az            = true
db_backup_retention    = 14
db_deletion_protection = true
db_skip_final_snapshot = false
