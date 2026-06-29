# AWS DevOps: Multi-Environment CI/CD Project

A production-grade, interview-ready DevOps project demonstrating end-to-end deployment automation, infrastructure as code, monitoring, and cost optimization across dev/staging/production AWS environments.

## 🎯 Project Goals

This project showcases:
- ✅ **CI/CD Automation**: GitHub Actions pipelines with automated testing and deployment
- ✅ **Infrastructure as Code**: Terraform modules for multi-environment deployment
- ✅ **Container Orchestration**: ECS Fargate for serverless container management
- ✅ **Scalability**: Auto-scaling policies based on CPU/memory metrics
- ✅ **Monitoring & Logging**: CloudWatch integration for observability
- ✅ **Cost Optimization**: Environment-specific cost strategies (Spot, Scheduled Scaling)
- ✅ **Security Best Practices**: VPC isolation, IAM least privilege, container scanning
- ✅ **Disaster Recovery**: Automated rollback and health checks

## 📊 Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                   GitHub (Code + Workflows)                     │
└──────────────────────┬──────────────────────────────────────────┘
                       │
                       ▼
            ┌──────────────────────────┐
            │   GitHub Actions CI/CD    │
            │  (Build, Test, Deploy)   │
            └──────────────┬───────────┘
                           │
        ┌──────────────────┴──────────────────┐
        ▼                                     ▼
    ┌─────────────┐                  ┌─────────────┐
    │ ECR (Docker │                  │ Terraform   │
    │   Images)   │                  │ State (S3)  │
    └─────────────┘                  └─────────────┘
        │
        ├──────────────┬──────────────┬────────────┐
        ▼              ▼              ▼            ▼
    ┌──────────┐  ┌──────────┐  ┌──────────┐
    │  DEV     │  │ STAGING  │  │  PROD    │
    │ECS Fargate  │ECS Fargate│  │ECS Fargate│
    │ALB      │  │ALB      │  │ALB      │
    └──────────┘  └──────────┘  └──────────┘
        │              │              │
        ▼              ▼              ▼
    CloudWatch   CloudWatch    CloudWatch
    Monitoring   Monitoring    Monitoring
```

## 🚀 Quick Start

### Prerequisites
- AWS account with appropriate permissions
- Git and GitHub account
- Local tools: Terraform, Docker, AWS CLI

### 1. Clone Repository
```bash
git clone https://github.com/YOUR-USERNAME/aws-devops-project.git
cd aws-devops-project
```

### 2. Follow Setup Guide
```bash
# Detailed step-by-step setup
cat docs/SETUP.md
```

### 3. Deploy Infrastructure (Dev First)
```bash
cd terraform
terraform init -backend-config=backend-config/dev-backend.hcl
terraform plan -var-file=environments/dev.tfvars
terraform apply -var-file=environments/dev.tfvars
```

### 4. Deploy Application
```bash
# Via GitHub Actions (recommended for interview)
# Or manually deploy Docker image to ECR
```

## 📁 Project Structure

```
aws-devops-project/
├── app/                          # Flask microservice
│   ├── main.py                   # Application code
│   ├── requirements.txt           # Python dependencies
│   ├── Dockerfile                # Production Docker image
│   └── tests/                    # Unit tests
│
├── terraform/                    # Infrastructure as Code
│   ├── main.tf                   # VPC, ECS, ALB, IAM
│   ├── variables.tf              # Input variables
│   ├── outputs.tf                # Output values
│   ├── environments/             # Environment-specific configs
│   │   ├── dev.tfvars
│   │   ├── staging.tfvars
│   │   └── prod.tfvars
│   └── backend-config/           # S3 backend configuration
│       ├── dev-backend.hcl
│       ├── staging-backend.hcl
│       └── prod-backend.hcl
│
├── .github/workflows/            # CI/CD automation
│   ├── build-and-test.yml        # Build, test, scan
│   ├── deploy-to-dev.yml         # Dev deployment
│   ├── deploy-to-staging.yml     # Staging deployment
│   └── deploy-to-prod.yml        # Production deployment (manual)
│
├── scripts/                      # Helper scripts
│   ├── deploy.sh
│   ├── rollback.sh
│   ├── health-check.sh
│   └── cost-report.sh
│
├── monitoring/                   # CloudWatch configuration
│   ├── dashboards.tf
│   ├── alarms.tf
│   └── log-groups.tf
│
├── docs/                         # Documentation
│   ├── SETUP.md                  # Step-by-step setup guide
│   ├── DEPLOYMENT.md             # Deployment procedures
│   ├── TROUBLESHOOTING.md        # Common issues
│   ├── COST-OPTIMIZATION.md      # Cost strategies
│   ├── INTERVIEW_TALKING_POINTS.md # Interview prep
│   └── ARCHITECTURE.md           # Architecture details
│
└── README.md                     # This file
```

## 🏗️ Key Components

### Application (Flask Microservice)
- Health check endpoints (`/health`, `/ready`)
- API endpoints (`/api/v1/info`, `/api/v1/status`)
- Prometheus metrics (`/metrics`)
- Structured logging
- Container health checks

**Technology**: Python 3.11, Flask, Gunicorn

### Infrastructure (Terraform)
- **VPC**: Multi-AZ setup with public/private subnets
- **ECS Fargate**: Serverless container orchestration
- **ALB**: Application Load Balancer with health checks
- **Auto Scaling**: CPU/Memory-based scaling policies
- **ECR**: Docker image registry with scanning
- **CloudWatch**: Logs, metrics, dashboards, alarms

**Terraform Features**:
- Remote state with locking (S3 + DynamoDB)
- Modular design
- Environment-specific variables
- Cost allocation tags

### CI/CD (GitHub Actions)
1. **Build & Test**: Linting, unit tests, Docker build, container scanning
2. **Deploy Dev**: Auto-deploy on develop branch push
3. **Deploy Staging**: Auto-deploy on main branch push
4. **Deploy Prod**: Manual approval-gated deployment

**Features**:
- OIDC for secure AWS credential handling
- Automated health checks
- Rollback capability
- Artifact retention

## 📊 Environments

### Development
- **Tasks**: 1-3 (auto-scaling)
- **Compute**: Spot instances (70% cost savings)
- **Logs**: 3-day retention
- **Update**: Auto-deploy on push

### Staging
- **Tasks**: 2-5 (auto-scaling)
- **Compute**: 70% Spot + 30% On-Demand
- **Logs**: 7-day retention
- **Update**: Auto-deploy on merge to main

### Production
- **Tasks**: 3-10 (auto-scaling)
- **Compute**: 100% On-Demand
- **Logs**: 30-day retention (compliance)
- **Update**: Manual approval required

## 💰 Cost Optimization Strategies

| Strategy | Savings | Implementation |
|----------|---------|-----------------|
| Spot Instances | 70% | Dev environment |
| Reserved Instances | 40% | Prod baseline |
| Scheduled Scaling | 30% | Scale down nights/weekends (dev/staging) |
| Right-Sizing | 20% | Environment-specific task sizes |
| Log Retention Policies | 15% | Shorter retention for dev |
| **Total Potential Savings** | **~50%** | Multi-environment approach |

**Monthly Cost Estimate**:
- Dev: $150/month (with optimizations: $50)
- Staging: $250/month (with optimizations: $120)
- Prod: $800/month (baseline costs)
- **Total**: ~$970/month (optimized)

## 🔐 Security Features

✅ **Network Security**
- VPC with private subnets for compute
- NAT gateways for outbound traffic
- Security groups with minimal access rules

✅ **IAM Security**
- Least privilege roles
- Separate roles for task execution vs. application
- OIDC-based GitHub Actions authentication

✅ **Container Security**
- Multi-stage Docker builds
- Non-root user execution
- Container image scanning with Trivy
- ECR access restricted to CI/CD

✅ **Secrets Management**
- AWS Secrets Manager for sensitive data
- GitHub Actions secrets for CI/CD tokens
- No hardcoded secrets in code

## 📈 Monitoring & Observability

### CloudWatch Monitoring
- **Logs**: All container logs sent to CloudWatch Logs
- **Metrics**: CPU, memory, task count, ALB metrics
- **Container Insights**: ECS cluster-level observability
- **Custom Metrics**: Application-level metrics via Prometheus

### Dashboards
- Environment-specific CloudWatch dashboards
- Key metrics: CPU, memory, request latency, error rate, task health

### Alarms
- CPU > 80% in prod (auto-scale)
- Memory > 85% in prod
- Task failures > 2 in 5 minutes
- ALB unhealthy targets
- High error rate (>5%)

## 🚀 Deployment Procedures

### Deploy to Dev (Automatic)
```bash
# Push to develop branch → Auto-deploy
git push origin feature-branch
# Create PR → Merge to develop → Auto-deploy starts
```

### Deploy to Staging (Automatic)
```bash
# Merge PR to main → Auto-deploy
git checkout main
git merge develop
# Auto-deploy triggers
```

### Deploy to Production (Manual with Approval)
```bash
# Trigger from GitHub Actions
# 1. Go to Actions tab
# 2. Click "Deploy to Production"
# 3. Select image tag and approve
# 4. Deployment proceeds with monitoring
# 5. Automatic rollback if tests fail
```

## 🛠️ Troubleshooting

### Common Issues
See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for:
- ECS service won't start
- ALB health checks failing
- Terraform state lock issues
- GitHub Actions authentication problems
- High AWS costs

## 📚 Documentation

- **[SETUP.md](docs/SETUP.md)**: Complete step-by-step setup guide
- **[INTERVIEW_TALKING_POINTS.md](docs/INTERVIEW_TALKING_POINTS.md)**: Interview prep guide
- **[DEPLOYMENT.md](docs/DEPLOYMENT.md)**: Deployment procedures
- **[COST-OPTIMIZATION.md](docs/COST-OPTIMIZATION.md)**: Detailed cost strategies
- **[TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)**: Common issues and solutions

## 🎯 Interview Preparation

This project is designed to be interview-ready. Key talking points:

1. **Architecture**: Why ECS Fargate? Why multi-environment?
2. **CI/CD**: How do you ensure safe deployments?
3. **Infrastructure**: How do you manage state and prevent conflicts?
4. **Scaling**: How does auto-scaling work? Cost vs. performance?
5. **Disaster Recovery**: How do you handle rollbacks?
6. **Cost Optimization**: How do you balance cost and reliability?
7. **Security**: How do you protect secrets and control access?
8. **Monitoring**: How do you know if something is wrong?

**Study Guide**: Read [INTERVIEW_TALKING_POINTS.md](docs/INTERVIEW_TALKING_POINTS.md) thoroughly.

## 🔄 Next Steps to Extend

After mastering this project, consider adding:

1. **Database Layer**
   - RDS with Multi-AZ failover
   - Read replicas for scaling
   - Automated backups and point-in-time recovery

2. **API Gateway**
   - External API access
   - Rate limiting and throttling
   - Request/response transformation

3. **WAF (Web Application Firewall)**
   - DDoS protection
   - SQL injection prevention
   - Bot control

4. **Multi-Region**
   - Active-active setup
   - Route 53 failover
   - Global load balancing

5. **Service Mesh**
   - Istio or AWS App Mesh
   - Advanced traffic management
   - Distributed tracing

6. **Event-Driven Architecture**
   - SQS/SNS for async processing
   - Lambda for serverless compute
   - EventBridge for orchestration

## 📖 Learning Resources

### AWS Services
- [ECS Documentation](https://docs.aws.amazon.com/ecs/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest)
- [AWS Well-Architected Framework](https://aws.amazon.com/architecture/well-architected/)

### DevOps Best Practices
- [12 Factor App](https://12factor.net/)
- [Site Reliability Engineering (SRE)](https://sre.google/)
- [Infrastructure as Code Best Practices](https://github.com/Shuaib90/Infrastructure-as-Code-Best-Practices)

### Related Technologies
- [Docker Documentation](https://docs.docker.com/)
- [GitHub Actions](https://docs.github.com/en/actions)
- [Terraform Best Practices](https://www.terraform-best-practices.com/)

## 🤝 Contributing

This is a personal project for interview preparation. Feel free to:
1. Extend with additional features
2. Modify for your AWS account setup
3. Share learnings with others

## 📝 License

This project is provided as-is for educational and interview preparation purposes.

## 💡 Tips for Interview Success

1. **Understand the entire stack**: Not just one component
2. **Explain "Why" not just "How"**: Architectural decisions matter
3. **Know the costs**: DevOps engineers must understand spending
4. **Practice the demo**: Be comfortable explaining the flow
5. **Be ready for variations**: "What if we needed multi-region?"
6. **Acknowledge limitations**: "This setup assumes X but would need Y for production"
7. **Show continuous learning**: "I'd add these improvements next..."

---

## Contact & Support

For setup issues or questions, refer to:
- [SETUP.md](docs/SETUP.md) for installation help
- [TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for common issues
- AWS documentation and forums for service-specific questions

**Good luck with your interview! 🚀**

---

**Last Updated**: 2024
**Project Status**: Interview-Ready ✅
