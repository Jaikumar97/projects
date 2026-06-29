# AWS DevOps Project - Setup Guide

This guide walks through setting up the complete multi-environment AWS DevOps project from scratch.

## Prerequisites

### Local Machine
- macOS (Apple Silicon preferred, but x86 works)
- Homebrew package manager
- Git

### AWS Account
- AWS Account with appropriate IAM permissions
- AWS CLI v2 configured
- Ability to create S3 buckets, DynamoDB tables, VPCs, ECS clusters

### GitHub
- GitHub account (public or private repository)
- GitHub Actions enabled on repository

---

## Phase 1: Local Environment Setup (30 minutes)

### 1.1 Install Required Tools

```bash
# Terraform
brew tap hashicorp/tap
brew install hashicorp/tap/terraform

# AWS CLI v2
brew install awscliv2

# Docker Desktop (for local testing)
brew install --cask docker

# jq (JSON processor)
brew install jq

# Verify installations
terraform version
aws --version
docker --version
```

### 1.2 Configure AWS CLI

```bash
# Configure AWS credentials
aws configure

# When prompted:
# AWS Access Key ID: [your key]
# AWS Secret Access Key: [your secret]
# Default region: us-east-1
# Default output format: json

# Verify configuration
aws sts get-caller-identity
```

### 1.3 Clone Repository

```bash
git clone https://github.com/YOUR-USERNAME/aws-devops-project.git
cd aws-devops-project

# Create feature branch
git checkout -b setup/initial-infrastructure
```

---

## Phase 2: AWS Foundation Setup (1 hour)

### 2.1 Create S3 Bucket for Terraform State

```bash
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGION="us-east-1"

# Create S3 bucket
aws s3 mb s3://aws-devops-terraform-state-${ACCOUNT_ID} \
  --region ${REGION}

# Enable versioning
aws s3api put-bucket-versioning \
  --bucket aws-devops-terraform-state-${ACCOUNT_ID} \
  --versioning-configuration Status=Enabled

# Enable encryption
aws s3api put-bucket-encryption \
  --bucket aws-devops-terraform-state-${ACCOUNT_ID} \
  --server-side-encryption-configuration '{
    "Rules": [{
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "AES256"
      }
    }]
  }'

# Block public access
aws s3api put-public-access-block \
  --bucket aws-devops-terraform-state-${ACCOUNT_ID} \
  --public-access-block-configuration \
    BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

echo "✓ S3 bucket created: aws-devops-terraform-state-${ACCOUNT_ID}"
```

### 2.2 Create DynamoDB Table for Terraform Locks

```bash
aws dynamodb create-table \
  --table-name terraform-locks \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region ${REGION}

# Wait for table to be created
aws dynamodb wait table-exists --table-name terraform-locks

echo "✓ DynamoDB table created: terraform-locks"
```

### 2.3 Update Backend Configuration Files

Update the backend config files with your S3 bucket name:

```bash
# Edit backend-config files
sed -i '' "s/aws-devops-terraform-state/aws-devops-terraform-state-${ACCOUNT_ID}/g" \
  terraform/backend-config/*.hcl

# Verify
cat terraform/backend-config/dev-backend.hcl
```

### 2.4 Create ECR Repository

```bash
aws ecr create-repository \
  --repository-name aws-devops/microservice \
  --region ${REGION} \
  --image-scanning-configuration scanOnPush=true

echo "✓ ECR repository created"
```

---

## Phase 3: GitHub Setup (30 minutes)

### 3.1 Set Up GitHub Secrets

In GitHub repository settings → Secrets and variables → Actions:

1. **AWS_ROLE_TO_ASSUME**
   ```
   Value: arn:aws:iam::ACCOUNT_ID:role/github-actions-role
   ```

2. **AWS_ROLE_TO_ASSUME_PROD**
   ```
   Value: arn:aws:iam::ACCOUNT_ID:role/github-actions-prod-role
   ```

### 3.2 Create IAM Role for GitHub Actions (OIDC)

#### Create OIDC Provider

```bash
# Get GitHub account ID (for OpenID Connect provider thumbprint)
aws iam create-open-id-connect-provider \
  --url https://token.actions.githubusercontent.com \
  --client-id-list sts.amazonaws.com \
  --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1

echo "✓ OIDC provider created"
```

#### Create IAM Role

```bash
# Create trust policy
cat > /tmp/trust-policy.json << 'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::ACCOUNT_ID:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
        },
        "StringLike": {
          "token.actions.githubusercontent.com:sub": "repo:YOUR-USERNAME/aws-devops-project:*"
        }
      }
    }
  ]
}
EOF

# Replace placeholder
sed -i '' "s/ACCOUNT_ID/${ACCOUNT_ID}/g" /tmp/trust-policy.json
sed -i '' "s/YOUR-USERNAME/YOUR-GITHUB-USERNAME/g" /tmp/trust-policy.json

# Create role
aws iam create-role \
  --role-name github-actions-role \
  --assume-role-policy-document file:///tmp/trust-policy.json

echo "✓ GitHub Actions IAM role created"
```

#### Attach Policies

```bash
# Development/Staging permissions
aws iam put-role-policy \
  --role-name github-actions-role \
  --policy-name terraform-policy \
  --policy-document '{
    "Version": "2012-10-17",
    "Statement": [
      {
        "Effect": "Allow",
        "Action": [
          "iam:*",
          "ec2:*",
          "ecs:*",
          "ecr:*",
          "elasticloadbalancing:*",
          "autoscaling:*",
          "logs:*",
          "s3:*",
          "dynamodb:*",
          "cloudwatch:*"
        ],
        "Resource": "*"
      }
    ]
  }'

# Create separate role for production (same process with additional restrictions)
# ... (omitted for brevity, but same as above)

echo "✓ IAM policies attached"
```

### 3.3 Set Up Branch Protection Rules

1. Go to repository → Settings → Branches
2. Add rule for `main` branch:
   - ✅ Require status checks to pass
   - ✅ Require code review
   - ✅ Require CODEOWNERS review
   - ✅ Dismiss stale pull requests
   - ✅ Require branches to be up to date

---

## Phase 4: Build and Test Locally (45 minutes)

### 4.1 Build Docker Image Locally

```bash
cd app

# Build image
docker build -t aws-devops-microservice:local .

# Run locally
docker run -p 5000:5000 \
  -e ENVIRONMENT=local \
  -e APP_VERSION=local \
  aws-devops-microservice:local

# In another terminal, test
curl http://localhost:5000/health
curl http://localhost:5000/api/v1/info
curl http://localhost:5000/metrics

# Stop container
docker stop $(docker ps -q)

echo "✓ Docker image builds and runs successfully"
```

### 4.2 Run Tests Locally

```bash
# Install dependencies
pip install -r requirements.txt pytest pytest-cov

# Create basic test file if not exists
mkdir -p tests
cat > tests/test_app.py << 'EOF'
import sys
sys.path.insert(0, '..')
from main import app

def test_health():
    with app.test_client() as client:
        response = client.get('/health')
        assert response.status_code == 200
        assert response.json['status'] == 'healthy'

def test_info():
    with app.test_client() as client:
        response = client.get('/api/v1/info')
        assert response.status_code == 200
        assert 'service_name' in response.json

if __name__ == '__main__':
    test_health()
    test_info()
    print("✓ All tests passed")
EOF

# Run tests
python -m pytest tests/ -v

cd ..
echo "✓ Tests pass locally"
```

---

## Phase 5: Deploy Development Environment (45 minutes)

### 5.1 Initialize Terraform for Dev

```bash
cd terraform

# Initialize with dev backend
terraform init -backend-config=backend-config/dev-backend.hcl

# Verify initialization
terraform workspace list
```

### 5.2 Plan and Review Changes

```bash
# Create Terraform plan for dev
terraform plan \
  -var-file=environments/dev.tfvars \
  -out=tfplan-dev

# Review the plan (this will be large, focus on key resources)
# Look for:
# - VPC and subnets
# - ECS cluster
# - ALB
# - ECR repository
```

### 5.3 Apply Terraform Configuration

```bash
# Apply the plan
terraform apply tfplan-dev

# This will take 10-15 minutes
# Wait for completion

# Get outputs
terraform output

# Save important outputs
ALB_DNS=$(terraform output -raw alb_dns_name)
ECR_URI=$(terraform output -raw ecr_repository_url)

echo "ALB DNS: $ALB_DNS"
echo "ECR URI: $ECR_URI"
```

### 5.4 Push Initial Image to ECR

```bash
# Get ECR login token
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin ${ECR_URI}

# Tag local image with ECR URI
docker tag aws-devops-microservice:local ${ECR_URI}:latest
docker tag aws-devops-microservice:local ${ECR_URI}:dev-initial

# Push to ECR
docker push ${ECR_URI}:latest
docker push ${ECR_URI}:dev-initial

echo "✓ Image pushed to ECR"
```

### 5.5 Verify Dev Deployment

```bash
# Check ECS service
aws ecs list-clusters
aws ecs describe-services \
  --cluster aws-devops-dev \
  --services aws-devops-dev-service

# Check ALB health
for i in {1..10}; do
  echo "Attempt $i..."
  curl -f http://${ALB_DNS}/health && break
  sleep 10
done

echo "✓ Dev environment is running"
```

---

## Phase 6: Deploy Staging and Production (1 hour)

### 6.1 Deploy Staging

```bash
# Create Terraform plan for staging
terraform plan \
  -var-file=environments/staging.tfvars \
  -out=tfplan-staging

# Review and apply
terraform apply tfplan-staging

# This will take 10-15 minutes

# Get staging ALB DNS
ALB_STAGING=$(terraform output -raw alb_dns_name)
echo "Staging URL: http://${ALB_STAGING}"
```

### 6.2 Deploy Production (with care!)

```bash
# Create Terraform plan for production
terraform plan \
  -var-file=environments/prod.tfvars \
  -out=tfplan-prod

# ⚠️ REVIEW THIS CAREFULLY ⚠️
# Production has more resources and higher costs

# Only apply after careful review
terraform apply tfplan-prod

# This will take 15-20 minutes
```

### 6.3 Verify All Environments

```bash
# For each environment, test endpoints
for ENV in dev staging prod; do
  ALB_DNS=$(aws elbv2 describe-load-balancers \
    --query "LoadBalancers[?contains(LoadBalancerName, '${ENV}')].DNSName" \
    --output text)
  
  echo "Testing ${ENV}..."
  curl -f http://${ALB_DNS}/health
  curl -f http://${ALB_DNS}/api/v1/info
done

echo "✓ All environments verified"
```

---

## Phase 7: GitHub Actions Workflows (30 minutes)

### 7.1 Push Code to GitHub

```bash
# Commit all changes
git add -A
git commit -m "feat: Initial AWS DevOps project setup"

# Push to feature branch
git push -u origin setup/initial-infrastructure

# Create Pull Request on GitHub
```

### 7.2 Monitor GitHub Actions

1. Go to repository → Actions
2. Trigger manual workflow (if needed):
   - Click "Build and Test"
   - Click "Run workflow"
   - Select your branch

3. Watch for:
   - ✅ Build completes
   - ✅ Tests pass
   - ✅ Docker image pushed to ECR

### 7.3 Deploy via GitHub Actions

Once merged to `develop` branch:
- Dev deployment triggers automatically
- Monitor progress in GitHub Actions

For staging (merge to `main`):
- Staging deployment triggers automatically

For production:
- Manually trigger from GitHub Actions
- Requires approval
- Deploy prod via workflow dispatch

---

## Phase 8: Testing and Validation (30 minutes)

### 8.1 Smoke Tests

```bash
#!/bin/bash
# Save as scripts/smoke-test.sh

for ENV in dev staging prod; do
  ALB_DNS=$(aws elbv2 describe-load-balancers \
    --query "LoadBalancers[?contains(LoadBalancerName, '${ENV}')].DNSName" \
    --output text)
  
  echo "Testing ${ENV}..."
  curl -f http://${ALB_DNS}/ || exit 1
  curl -f http://${ALB_DNS}/health || exit 1
  curl -f http://${ALB_DNS}/api/v1/info || exit 1
  curl -f http://${ALB_DNS}/api/v1/status || exit 1
  curl -f http://${ALB_DNS}/metrics || exit 1
  
  echo "✓ ${ENV} passed all tests"
done

echo "✓ All environments passed smoke tests"
```

### 8.2 Load Testing (Optional)

```bash
# Install Apache Bench
brew install httpd

# Simple load test (100 requests, 10 concurrent)
for ENV in dev staging; do
  ALB_DNS=$(aws elbv2 describe-load-balancers \
    --query "LoadBalancers[?contains(LoadBalancerName, '${ENV}')].DNSName" \
    --output text)
  
  echo "Load testing ${ENV}..."
  ab -n 100 -c 10 http://${ALB_DNS}/
done
```

### 8.3 Verify Monitoring

1. Go to AWS Console → CloudWatch
2. Verify:
   - ✅ Logs appear in log groups
   - ✅ Metrics in Container Insights
   - ✅ Dashboards show data

---

## Phase 9: Documentation and Cleanup

### 9.1 Document Your Setup

```bash
# Create setup notes
cat > DEPLOYMENT_NOTES.md << 'EOF'
# Deployment Notes

## Environment Details

### Dev
- Region: us-east-1
- ALB: [ALB_DNS]
- Cluster: aws-devops-dev

### Staging
- Region: us-east-1
- ALB: [ALB_DNS]
- Cluster: aws-devops-staging

### Prod
- Region: us-east-1
- ALB: [ALB_DNS]
- Cluster: aws-devops-prod

## Estimated Monthly Costs
- Dev: ~$150/month
- Staging: ~$250/month
- Prod: ~$400/month
- Total: ~$800/month
EOF

git add DEPLOYMENT_NOTES.md
git commit -m "docs: Add deployment notes"
```

### 9.2 Cost Analysis

```bash
# Get resource tags for cost allocation
aws ce get-cost-and-usage \
  --time-period Start=2024-01-01,End=2024-01-31 \
  --granularity MONTHLY \
  --metrics "UnblendedCost" \
  --group-by Type=TAG,Key=Environment

echo "Review AWS Billing Dashboard for actual costs"
```

### 9.3 Cleanup (if needed)

```bash
# ⚠️ CAUTION: This deletes everything ⚠️

# For each environment:
for ENV in dev staging prod; do
  cd terraform
  terraform destroy -var-file=environments/${ENV}.tfvars -auto-approve
  cd ..
done

# Delete S3 bucket
aws s3 rm s3://aws-devops-terraform-state-${ACCOUNT_ID} --recursive
aws s3 rb s3://aws-devops-terraform-state-${ACCOUNT_ID}

# Delete ECR repository
aws ecr delete-repository \
  --repository-name aws-devops/microservice \
  --force

# Delete DynamoDB table
aws dynamodb delete-table --table-name terraform-locks

echo "✓ All resources cleaned up"
```

---

## Troubleshooting

### Terraform Initialization Fails
```bash
# Clear Terraform cache
rm -rf .terraform
terraform init -backend-config=backend-config/dev-backend.hcl -upgrade
```

### ECS Service Won't Start
```bash
# Check CloudWatch logs
aws logs tail /ecs/aws-devops-dev --follow

# Check ECS events
aws ecs describe-services \
  --cluster aws-devops-dev \
  --services aws-devops-dev-service
```

### ALB Health Checks Failing
```bash
# Check security groups
aws ec2 describe-security-groups

# Verify task is running
aws ecs list-tasks --cluster aws-devops-dev
aws ecs describe-tasks --cluster aws-devops-dev --tasks <task-arn>
```

---

## Next Steps for Interview Prep

1. ✅ Understand every file in this project
2. ✅ Be able to explain each component
3. ✅ Practice deploying from scratch on a clean AWS account
4. ✅ Study the talking points document
5. ✅ Prepare demo flow (code → test → deploy)
6. ✅ Review AWS cost optimization strategies
7. ✅ Research similar architectures in real companies

Good luck with your interview! 🚀
