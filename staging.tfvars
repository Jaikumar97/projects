aws_region     = "us-east-1"
environment    = "staging"
project_name   = "aws-devops"
app_name       = "microservice"
app_version    = "1.0.0"

# ECS Configuration - moderate for staging
container_port   = 5000
container_memory = 1024
container_cpu    = 512

desired_count = 2
min_capacity  = 2
max_capacity  = 5

# Networking
vpc_cidr            = "10.1.0.0/16"
availability_zones  = 2

# Cost Optimization - use mix of Spot and On-Demand for staging
use_spot_instances    = true
enable_schedule_scaling = true

# Monitoring - moderate log retention for staging
log_retention_days        = 7
enable_container_insights = true

# Cost allocation
cost_center = "engineering-staging"
owner       = "devops-team"

common_tags = {
  ManagedBy   = "terraform"
  Project     = "aws-devops"
  Environment = "staging"
  CostCenter  = "engineering"
}
