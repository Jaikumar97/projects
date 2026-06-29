aws_region     = "us-east-1"
environment    = "dev"
project_name   = "aws-devops"
app_name       = "microservice"
app_version    = "1.0.0"

# ECS Configuration - minimal for dev
container_port   = 5000
container_memory = 512
container_cpu    = 256

desired_count = 1
min_capacity  = 1
max_capacity  = 3

# Networking
vpc_cidr            = "10.0.0.0/16"
availability_zones  = 2

# Cost Optimization - use Spot for dev to save money
use_spot_instances    = true
enable_schedule_scaling = true

# Monitoring - shorter log retention for dev
log_retention_days        = 3
enable_container_insights = true

# Cost allocation
cost_center = "engineering-dev"
owner       = "devops-team"

common_tags = {
  ManagedBy   = "terraform"
  Project     = "aws-devops"
  Environment = "dev"
  CostCenter  = "engineering"
}
