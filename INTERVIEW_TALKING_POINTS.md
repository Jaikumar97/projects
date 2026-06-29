# AWS DevOps Interview - Talking Points & Project Deep Dive

## 🎯 Interview Strategy: 30/70 Approach
- **30%**: Explain the project architecture clearly (5-10 min)
- **70%**: Answer follow-up questions and dive deep based on interviewer interest

---

## 📌 Project Opening Statement (2 minutes)

*"I designed a production-grade, multi-environment CI/CD pipeline for a microservice deployment on AWS. The project demonstrates end-to-end DevOps practices from code commit to production deployment with monitoring and cost optimization."*

**Key Points to Lead With:**
- Multi-environment (dev/staging/prod)
- Infrastructure as Code with Terraform
- Automated CI/CD with GitHub Actions
- Container orchestration with ECS Fargate
- Monitoring and observability
- Cost optimization strategies

---

## 🏗️ Architecture Deep Dive

### Why This Stack?

**Terraform for IaC:**
- "I chose Terraform because it's cloud-agnostic and provides excellent module reusability across environments."
- Mention: `terraform plan` for safety, state locking with DynamoDB, remote state in S3
- **Interview Q**: "Why not CloudFormation?" 
  - Answer: "CF is AWS-specific. Terraform is more flexible, easier to read, and has a larger community. Though I'd use CF if the organization mandated it."

**GitHub Actions for CI/CD:**
- "It's native to our repository, reduces tool sprawl, and has excellent AWS integration."
- Mention: Secrets management, artifact storage, environment protection rules
- **Interview Q**: "How is this different from Jenkins?"
  - Answer: "GHA is cloud-native and simpler for startups. Jenkins is self-hosted and more flexible for complex pipelines. This org uses GitHub, so GHA was the natural choice."

**ECS Fargate over EKS:**
- "Fargate eliminates the operational overhead of managing Kubernetes nodes."
- **When you'd use EKS**: "For organizations needing fine-grained control, custom networking, or GPU workloads."
- Mention: Task definitions similar to k8s manifests, Application Load Balancer for service discovery

**Multi-Environment Setup:**
- Dev: 1-3 tasks, Spot instances, 3-day logs
- Staging: 2-5 tasks, mix of Spot/On-Demand, 7-day logs
- Prod: 3-10 tasks, On-Demand, 30-day logs, strict approval gates

---

## 🔄 CI/CD Pipeline Walkthrough

### Build & Test Stage (`build-and-test.yml`)

*"When a developer pushes code to develop or main branch..."*

1. **Checkout & Environment Setup**
   - Install Python dependencies
   - **Interview Q**: "What if dependencies have vulnerabilities?"
     - Answer: "Pip already notifies. We also run Trivy for container scanning."

2. **Code Quality**
   - Linting with pylint
   - Unit tests with pytest
   - **Why you do this**: Catch issues early, fail fast principle

3. **Container Security**
   - Docker build with multi-stage Dockerfile
   - Trivy vulnerability scan
   - SARIF report to GitHub Security tab
   - **Mention**: Image signing with Cosign (if asked about registry security)

4. **Registry Push**
   - Push to GitHub Container Registry (or AWS ECR)
   - Tags: Git SHA for traceability, `latest` for main branch
   - **Interview Q**: "How do you ensure image immutability?"
     - Answer: "Use immutable tags (SHA-based). We don't retag production images."

### Deploy to Dev (`deploy-to-dev.yml`)

*"After successful build, automatic deployment to dev..."*

1. **Assume AWS Role**
   - OIDC federation (no long-lived credentials)
   - **Why**: Security best practice, no credential rotation needed
   - **Interview Q**: "What if someone's GitHub token is leaked?"
     - Answer: "OIDC prevents that risk. Token only works in GitHub Actions context with trusted relationship."

2. **Terraform Plan & Apply**
   - Uses `dev.tfvars` for environment-specific config
   - Separate S3 backend per environment
   - **Interview Q**: "What if Terraform plan shows unexpected changes?"
     - Answer: "Requires code review before apply in prod. Dev auto-approves for speed."

3. **ECS Service Update**
   - Force new deployment
   - Wait for service stabilization
   - **Interview Q**: "How do you handle rolling updates?"
     - Answer: "ECS manages rolling deployments. We set min/max healthy percentage in service definition."

4. **Health Checks**
   - Curl `/health` endpoint repeatedly
   - **Mention**: Integration with ALB health checks for traffic routing

### Deploy to Staging (`deploy-to-staging.yml`)

1. Triggered on main branch push (gated by branch protection rules)
2. Smoke tests before marking as successful
3. **Interview Q**: "What makes staging different from dev?"
   - Answer: "Staging is production-like but lower traffic. More tasks (2-5), longer log retention. Tests are more comprehensive."

### Deploy to Prod (`deploy-to-prod.yml`)

*"This is where DevOps discipline matters..."*

1. **Manual Trigger Only**
   - Requires explicit workflow dispatch
   - Image tag must be explicitly provided
   - **Why**: No accidental prod deployments

2. **Environment Protection**
   - GitHub environment "production" with required reviewers
   - Approval gate (CODEOWNERS review)
   - **Interview Q**: "What if approved reviewer is unavailable?"
     - Answer: "GitHub allows fallback admins. Also, we have change windows (e.g., 10 AM Tue-Thu only)."

3. **Blue-Green Deployment Readiness**
   - Backup current state
   - Old task definition available for rollback
   - **Mention**: Full rollback capability if tests fail

4. **Comprehensive Testing**
   - Health checks repeated 5 times
   - All API endpoints validated
   - Metrics endpoint confirmed
   - **Interview Q**: "What's your RTO if prod goes down?"
     - Answer: "< 5 minutes with automated rollback. < 1 minute with manual intervention."

5. **Automated Rollback**
   - If tests fail, force previous task definition
   - Artifacts preserved for post-incident review
   - **Mention**: Post-incident review SOP

---

## 🏛️ Infrastructure as Code (Terraform)

### Modular Design

*"I structured Terraform into logical files..."*

- `main.tf`: VPC, ALB, ECS, IAM, EC2 resources
- `variables.tf`: Input variables with validation
- `outputs.tf`: Expose key info to other modules
- `environments/`: Dev/staging/prod-specific values
- `backend-config/`: Separate state per environment

**Interview Q**: "Why separate state files?"
- Answer: "Prevents accidental prod changes from dev mistakes. Enables different approval processes. Limits blast radius."

### VPC Architecture

```
Internet Gateway
    ↓
Public Subnets (ALB + NAT)
    ↓
Private Subnets (ECS Tasks)
    ↓
Outbound via NAT Gateways
```

**Security Story:**
- ECS tasks in private subnets (no public IPs)
- ALB public-facing in public subnets
- Security group rules: only ALB → ECS on container port
- **Interview Q**: "What if you need database access?"
  - Answer: "Add RDS in private subnet. ECS connects via security group rule. IAM role controls secret retrieval."

### Auto Scaling Strategy

**CPU-based scaling:**
- Dev: Scale up at 75% CPU
- Prod: Scale up at 70% CPU (more conservative)
- Min/max capacity varies by environment

**Memory scaling:**
- Dev: 85% threshold
- Prod: 80% threshold

**Interview Q**: "Why not just request instances upfront?"
- Answer: "Cost efficiency. Auto scaling reacts to real demand. Also, handles traffic spikes automatically."

**Mention**: Scheduled scaling (not implemented here but important)
- Scale down dev/staging nights/weekends
- Saves 30-40% on non-prod compute

---

## 📊 Monitoring & Observability

### CloudWatch Setup (monitoring.tf)

**Logs:**
- All ECS container logs → CloudWatch Logs
- JSON structure for parsing
- Log group: `/ecs/aws-devops-{environment}`
- Retention: 3 days (dev) → 7 days (staging) → 30 days (prod)
- **Why different retention?**: Cost optimization + compliance

**Metrics:**
- CloudWatch Container Insights enabled
- Custom application metrics (Prometheus format)
- Custom metrics via CloudWatch Logs Insights queries

**Interview Q**: "What's your alerting strategy?"
- Answer: "CPU/Memory above thresholds → escalate. Error rate > 5% → page on-call. Container restarts > 3 in 5 min → warning."

### Application Instrumentation

**Flask app exposes:**
- `/health`: Simple 200 response (load balancer health checks)
- `/ready`: Readiness probe (k8s-style)
- `/metrics`: Prometheus format (scrape for monitoring)
- Request duration histograms
- Error rate tracking

**Interview Q**: "What if Prometheus isn't available?"
- Answer: "We're not using Prometheus here, just exposing metrics in Prometheus format. CloudWatch natively collects custom metrics via CloudWatch agent."

---

## 💰 Cost Optimization (Critical for Interview!)

### Environment-Based Strategies

**Dev:**
- Spot instances (70% savings)
- 1-3 task range
- 3-day log retention
- Scheduled scaling: 0 tasks after 6 PM

**Staging:**
- 70% Spot + 30% On-Demand mix (safety + cost)
- 2-5 task range
- 7-day log retention
- Scheduled scaling: 50% reduction after hours

**Prod:**
- 100% On-Demand (stability)
- 3-10 task range (handle peak load)
- 30-day logs (compliance/debugging)
- No scheduled scaling (always available)

**Monthly Savings Estimate:**
- Dev: $200/month → $60/month (with Spot & scheduling)
- Staging: $400/month → $180/month
- Prod: $800/month (unchanged, stability critical)
- **Total savings: ~$400/month** (50% reduction in non-prod!)

**Interview Q**: "How do you balance cost and reliability?"
- Answer: "Different reliability needs per environment. Dev can tolerate Spot interruptions (quick rebuild). Prod requires stability."

### Cost Optimization Details

**What's implemented:**
1. Right-sizing: Small instances (dev) vs. larger (prod)
2. Reserved Instances: Long-term prod workloads
3. Spot instances: Dev for cost savings
4. Efficient logging: Retention policies, log sampling in dev
5. Tag-based chargeback: Cost center allocation

**Mention (if asked):**
- Reserved Instances for prod compute
- Savings Plans for variable workloads
- S3 Lifecycle policies for backup retention
- CloudFront for static content (not in this project but relevant)

---

## 🔐 Security Best Practices

### What's Implemented

1. **Secrets Management**
   - No secrets in code or environment variables
   - Use AWS Secrets Manager for production
   - GitHub Actions secrets for CI/CD tokens

2. **IAM Least Privilege**
   - Separate IAM roles for ECS task execution vs. application
   - Task execution role: only ECR pull, Secrets Manager access
   - Application role: customizable per app needs

3. **Network Security**
   - VPC with private subnets for compute
   - NAT gateways for egress
   - Security groups: minimal access rules

4. **Container Security**
   - Non-root user in Dockerfile
   - Multi-stage builds (smaller attack surface)
   - Trivy scanning in pipeline

5. **Artifact Security**
   - Image signatures (mention if asked)
   - ECR policy: only pull from CI/CD role

### Security Talking Points

**Interview Q**: "How do you prevent unauthorized deployments?"
- Answer: 
  1. GitHub branch protection on main/develop
  2. OIDC role assumption (temporary credentials)
  3. Production environment requires approval
  4. Audit log: CloudTrail captures all API calls

**Interview Q**: "What if an ECS task needs a database password?"
- Answer: "Store in Secrets Manager. Task role has permission to retrieve. Secret rotated every 30 days."

---

## 🚨 Disaster Recovery & Incident Response

### Recovery Time Objective (RTO)
- **Dev**: 15 minutes (no SLA)
- **Staging**: 5 minutes (acceptable for pre-prod)
- **Prod**: < 2 minutes (automated)

### Recovery Point Objective (RPO)
- **Logs**: Near real-time (CloudWatch Logs)
- **Configuration**: Real-time (Terraform state in S3, versioned)
- **Data**: Depends on application (not covered in this project)

### Rollback Strategy

**Automatic Rollback (Production):**
```bash
# If health checks fail after deploy:
1. Detect failure in post-deploy tests
2. Force previous ECS task definition
3. Resume traffic routing
4. Create incident ticket
5. Notify on-call engineer
```

**Manual Rollback:**
```bash
# If detection fails:
1. Use artifact backup (task definition JSON)
2. Register new task revision with previous image
3. Update service to use previous revision
4. Validate health checks
```

**Interview Q**: "How do you prevent bad deployments?"
- Answer:
  1. Staging mirrors prod (catch issues early)
  2. Canary deployments possible (we do all-or-nothing here)
  3. Gradual rollout: 1 task → 2 → 3 (automatic via ECS)
  4. Quick rollback if issues detected

---

## 🎯 Key Metrics to Mention

### Application Level
- Request latency (p50, p95, p99)
- Error rate (4xx, 5xx)
- Requests per second
- Health check failures

### Infrastructure Level
- CPU utilization (target: 70-80% for prod)
- Memory utilization (target: 80% for prod)
- Task startup time
- Deployment frequency (target: 1-2x daily)
- Mean time to recovery (target: < 5 min)

### Business Level
- Deployment success rate (target: >99%)
- Lead time for changes (target: <1 hour)
- Change failure rate (target: <15%)

---

## 🔧 Troubleshooting Stories

### Common Issues & How You'd Debug

**1. Deployment Hangs**
- Check ECS task events: `aws ecs describe-services`
- Check CloudWatch logs for application errors
- Verify security group allows ALB → ECS
- Solution: Usually a security group or resource issue

**2. Health Checks Failing**
- SSH to ALB (can't, it's serverless) → Use Bastion if needed
- Check ECS task logs in CloudWatch
- Curl `/health` endpoint manually
- Check application startup time vs. health check delay

**3. Auto Scaling Not Triggering**
- Verify metric in CloudWatch Dashboard
- Check ASG policy: target vs. current
- Ensure min capacity isn't at max
- Solution: Might need to increase acceptable threshold

**Interview Q**: "Walk me through a production incident..."
- Start: "Monitoring alerts about error rate spike"
- Investigate: "Check logs for pattern, check recent deploy"
- Decide: "If recent deploy is cause, rollback"
- Execute: "Trigger rollback workflow"
- Recover: "Verify health, notify stakeholders"
- Post-mortem: "Root cause, preventive measures"

---

## 📈 Questions to Expect & How to Answer

### Q: "How would you scale this to multiple AWS accounts?"
**A:** "I'd implement AWS Organizations for account management. Use Cross-Account Terraform, separate backends per account, and cross-account IAM roles for CI/CD."

### Q: "What about database failover?"
**A:** "Not in this project, but I'd use RDS Multi-AZ or DynamoDB for automatic failover. Terraform code would provision RDS with failover subnet group."

### Q: "How do you handle secrets rotation?"
**A:** "Secrets Manager automatically rotates on schedule. Application reads fresh secret on request. For session state, I'd invalidate sessions on rotation."

### Q: "What's your GitOps philosophy?"
**A:** "Infrastructure as Code in Git is single source of truth. Pull request = code review + testing. Merge = auto-deploy. Rollback = revert PR. Audit trail is Git history."

### Q: "How would you implement canary deployments?"
**A:** "Use ECS weighted target groups. Deploy new version to 10% of tasks, monitor metrics, then gradually shift traffic. Automated rollback if error rate spikes."

### Q: "What's missing from this project?"
**A:** "Good question. A few things:
1. Database layer (RDS with replication)
2. API Gateway for external access
3. WAF (Web Application Firewall)
4. Secrets rotation automation
5. Multi-region for disaster recovery
These would be next phases based on business requirements."

---

## 💡 Smart Follow-Ups to Offer

If interviewer seems interested:
- "I also implemented [X] but didn't show it—want to see?"
- "In production, we'd add [compliance requirement]—here's how..."
- "If this was a startup vs. enterprise, I'd approach [architecture choice] differently..."

---

## 🎬 Project Demo Flow (if asked)

1. **Show GitHub repo structure** (2 min)
2. **Walk through a commit → deploy flow** (5 min)
3. **Show CloudWatch dashboards** (2 min)
4. **Explain a cost optimization decision** (3 min)
5. **Deep dive into a specific area** based on interviewer interest (rest of time)

---

## 📝 Remember

- **Why over How**: Explain decisions, not just syntax
- **Trade-offs**: Acknowledge complexity vs. simplicity tradeoffs
- **Production-mindedness**: Show you think about reliability, security, costs
- **Continuous improvement**: Mention what you'd add next
- **Communication**: Talk like you'd explain to non-technical stakeholders

Good luck! 🚀
