aws_region     = "us-east-1"
environment    = "prod"
project_name   = "aws-devops"
app_name       = "microservice"
app_version    = "1.0.0"

# ECS Configuration - robust for production
container_port   = 5000
container_memory = 2048
container_cpu    = 1024

desired_count = 3
min_capacity  = 3
max_capacity  = 10

# Networking
vpc_cidr            = "10.2.0.0/16"
availability_zones  = 3

# Cost Optimization - mostly On-Demand for prod reliability
use_spot_instances    = false
enable_schedule_scaling = false  # Don't scale down prod

# Monitoring - long log retention for prod compliance
log_retention_days        = 30
enable_container_insights = true

# Cost allocation
cost_center = "engineering-prod"
owner       = "devops-team"

common_tags = {
  ManagedBy   = "terraform"
  Project     = "aws-devops"
  Environment = "prod"
  CostCenter  = "engineering"
  DataClass   = "sensitive"
}
