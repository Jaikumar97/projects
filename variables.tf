variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "aws-devops"
}

variable "app_name" {
  description = "Application name"
  type        = string
  default     = "microservice"
}

variable "app_version" {
  description = "Application version"
  type        = string
  default     = "1.0.0"
}

# ==================== ECS Configuration ====================

variable "container_port" {
  description = "Container port"
  type        = number
  default     = 5000
}

variable "container_memory" {
  description = "Memory for ECS task in MB"
  type        = number
  default     = 512
}

variable "container_cpu" {
  description = "CPU for ECS task"
  type        = number
  default     = 256
}

variable "desired_count" {
  description = "Desired number of ECS tasks"
  type        = number
  default     = 2
}

variable "min_capacity" {
  description = "Minimum number of ECS tasks"
  type        = number
  default     = 2
}

variable "max_capacity" {
  description = "Maximum number of ECS tasks"
  type        = number
  default     = 6
}

# ==================== Networking ====================

variable "vpc_cidr" {
  description = "CIDR for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Number of availability zones"
  type        = number
  default     = 2
}

# ==================== Cost Optimization ====================

variable "use_spot_instances" {
  description = "Use Spot instances for cost optimization (dev only)"
  type        = bool
  default     = false
}

variable "enable_schedule_scaling" {
  description = "Enable scheduled scaling"
  type        = bool
  default     = true
}

# ==================== Monitoring ====================

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  default     = 7
}

variable "enable_container_insights" {
  description = "Enable CloudWatch Container Insights"
  type        = bool
  default     = true
}

variable "alarm_email" {
  description = "Email for CloudWatch alarms"
  type        = string
  default     = ""
}

# ==================== Tagging ====================

variable "common_tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default = {
    ManagedBy = "terraform"
    Project   = "aws-devops"
  }
}

variable "cost_center" {
  description = "Cost center for billing"
  type        = string
  default     = "engineering"
}

variable "owner" {
  description = "Resource owner"
  type        = string
  default     = "devops-team"
}
