# state stays local for this assessment since nothing is deployed
# real setup would use the s3 backend below, one key per environment
#
# terraform {
#   backend "s3" {
#     bucket         = "hotel-booking-tfstate"
#     key            = "prod/terraform.tfstate"
#     region         = "ap-south-1"
#     dynamodb_table = "tfstate-locks"
#     encrypt        = true
#   }
# }
