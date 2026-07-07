project     = "hotel-booking"
environment = "dev"
region      = "ap-south-1"

vpc_cidr = "10.0.0.0/16"
azs      = ["ap-south-1a", "ap-south-1b"]

# placeholder app, swap for the real image when there is one
container_image = "nginx:1.27-alpine"
container_port  = 80
task_cpu        = 256
task_memory     = 512
desired_count   = 1

# small and cheap, dev data is disposable
db_instance_class      = "db.t3.micro"
db_allocated_storage   = 20
db_multi_az            = false
db_backup_retention    = 1
db_deletion_protection = false
db_skip_final_snapshot = true
