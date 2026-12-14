# UC03 | Blue-Green CI/CD Pipeline for a Production Web App

![AWS](https://img.shields.io/badge/Cloud-AWS-FF9900?logo=amazonwebservices&logoColor=white) ![Terraform](https://img.shields.io/badge/IaC-Terraform-844FBA?logo=terraform&logoColor=white) ![Python](https://img.shields.io/badge/Testing-Python-3776AB?logo=python&logoColor=white) ![Release](https://img.shields.io/badge/Verified_release-Succeeded-16803C) ![Rollback](https://img.shields.io/badge/Verified_rollback-Succeeded-16803C)

> **IT317E — DevOps Engineering | ESE Use Case 03**  
> A practical AWS deployment system that separates application releases from live production traffic and restores a previous stable version through a controlled CI/CD pipeline.

## Contents

- [Problem statement and objectives](#1-problem-statement-and-objectives)
- [Architecture](#2-architecture)
- [Technology stack and AWS services](#3-technology-stack-and-aws-services)
- [Project structure](#4-project-structure)
- [Setup and execution](#5-setup-and-execution)
- [CI/CD workflow](#6-cicd-workflow)
- [Release and rollback](#7-release-and-rollback)
- [Testing and verified results](#8-testing-and-verified-results)
- [Monitoring and security](#9-monitoring-and-security)
- [Troubleshooting](#10-troubleshooting)
- [Cost and cleanup](#11-cost-and-cleanup)
- [Limitations and improvements](#12-limitations-and-improvements)
- [Submission evidence](#13-submission-evidence)

## 1. Problem statement and objectives

A startup experiences downtime whenever it releases a new application version. Updating a live server directly risks failed installations, interrupted requests and service unavailability. This project implements a Blue-Green deployment pipeline: a replacement EC2 environment is prepared and validated before production traffic is transferred through an Application Load Balancer (ALB).

The primary objectives are to automate infrastructure provisioning using Terraform, manage application versions with GitHub, run automated smoke tests, store deployment artifacts in S3, require manual approval before production changes, deploy a replacement environment with AWS CodeDeploy, and demonstrate a release followed by rollback to the previous version. Monitoring and network access controls support operational reliability.

**Scope:** a small static Apache web application, intentionally simple so the deployment process is the focus. Zero downtime is the design objective; it is not claimed as a conclusively measured result across the entire deployment.

## 2. Architecture

### CI/CD control flow

```mermaid
flowchart TD
    DEV[Developer] --> GIT[GitHub main / develop]
    GIT --> SRC[CodePipeline: Source]
    SRC --> BUILD[CodeBuild: smoke test and package]
    SRC --> S3[(Private S3 artifact bucket)]
    BUILD --> S3
    BUILD --> APPROVE{Manual approval}
    APPROVE -->|Approved| CD[CodeDeploy: Blue-Green]
    APPROVE -->|Rejected| STOP[Release stopped]
    S3 --> CD
    CD --> ASG[Replacement Auto Scaling Group]
    ASG --> EC2[EC2 + Apache + CodeDeploy agent]
    CD --> ALB[Application Load Balancer traffic control]
    TF[Terraform] -. provisions .-> SRC
    TF -. provisions .-> ALB
    IAM[IAM service roles] -. permissions .-> CD
    ALB -. metrics .-> CW[CloudWatch alarms]
```

### Production traffic flow

```mermaid
flowchart LR
    U[Users] --> ALB[Public ALB: HTTP 80]
    subgraph VPC[Default VPC - lab design]
      ALB --> TG[HTTP target group]
      TG -->|Before switch| B[Original ASG / Blue]
      TG -.->|After validation and switch| G[Replacement ASG / Green]
    end
    CD[CodeDeploy] --> B
    CD --> G
    CW[CloudWatch] -. monitors .-> ALB
    style B fill:#eaf2ff,stroke:#1746a2,color:#1746a2
    style G fill:#e8f8ed,stroke:#167541,color:#167541
```

The original Terraform package selects subnets in the default VPC; the ALB requires subnets in at least two Availability Zones. Each fleet uses one instance in the lab configuration. CodeDeploy copies the Auto Scaling Group and changes target registration in the same ALB target group, rather than using two independent ALBs. The diagrams are logical, not an assertion of the exact deployed subnet IDs or AZ names.

To obtain actual network placement for an examination diagram:

```powershell
aws elbv2 describe-load-balancers --names uc03-bluegreen --region ap-southeast-2 --query 'LoadBalancers[].{VPC:VpcId,Zones:AvailabilityZones[].{AZ:ZoneName,Subnet:SubnetId}}' --output json
aws ec2 describe-instances --instance-ids i-0982f6cc134e89f1b --region ap-southeast-2 --query 'Reservations[].Instances[].{AZ:Placement.AvailabilityZone,Subnet:SubnetId,VPC:VpcId}' --output table
```

## 3. Technology stack and AWS services

| Component | Responsibility |
|---|---|
| AWS CodePipeline | Orchestrates Source, Build, Approval and Deploy |
| AWS CodeBuild | Executes Python smoke tests and packages deployable files |
| AWS CodeDeploy | Copies replacement fleet, installs revision, validates service and controls traffic |
| Amazon EC2 | Hosts Apache and the web application on Amazon Linux 2023 |
| EC2 Auto Scaling | Manages original and replacement instance fleets |
| Application Load Balancer | Provides a stable production URL and health-based traffic routing |
| Amazon S3 | Stores source/build artifacts with public access blocked |
| AWS IAM | Grants permissions through dedicated service roles |
| Amazon CloudWatch | Monitors healthy targets, ALB errors and response time |
| AWS Systems Manager | Supports instance troubleshooting without inbound SSH |
| Terraform | Infrastructure as Code, AWS provider `~> 5.0` in original package |
| Git / GitHub | Version history and main/develop branches |
| Python / Bash / PowerShell | Smoke tests, Linux lifecycle hooks and Windows helper scripts |

**Deployment region:** `ap-southeast-2` (Sydney). The original starter defaults to `us-east-1`; the actual lab used Sydney because the other attempted regions were restricted by account policy.

## 4. Project structure

```text
UC03-BlueGreen/
├── main.tf                 # AWS resources, variables and outputs
├── bootstrap.sh            # EC2 initialization and agent installation
├── buildspec.yml           # CodeBuild test and artifact instructions
├── appspec.yml             # CodeDeploy file mapping and lifecycle hooks
├── site/
│   └── index.html          # BLUE V1 / GREEN V2 page
├── tests/
│   └── test.py             # Python application smoke checks
├── scripts/
│   ├── start.sh            # Start application service
│   └── validate.sh         # Verify localhost application response
├── setup.ps1               # Initial infrastructure setup helper
├── release.ps1             # Switch version, commit and push
├── cleanup.ps1             # Original lab teardown helper; review before use
├── .gitignore              # Excludes Terraform state and local configuration
├── .gitattributes          # Line-ending rules
└── README.md               # Project documentation
```

Tree based on the original project package and confirmed terminal output; the live repository may contain additional files. Generated reports include `website-test-report.csv` and `UC03-Final-Verification.txt`. Review and redact reports before sharing publicly.

## 5. Setup and execution

### Prerequisites

- AWS account with authorized IAM credentials, EC2/CodeBuild capacity, and access to the chosen region.
- Default VPC and suitable subnets, outbound connectivity for bootstrap and the deployment agent.
- Terraform, AWS CLI v2, Git, Python 3 and Windows PowerShell.
- GitHub repository and permission to authorize an AWS connection.

```powershell
cd "$HOME\Downloads\UC03-Extracted\UC03-BlueGreen"
$env:AWS_PAGER = ""
aws --version
terraform -version
git --version
python --version
aws sts get-caller-identity
```

Configure authorized AWS credentials locally if necessary. Never commit credentials, session tokens, private keys, Terraform state or plan files.

### Git workflow

`develop` is the development branch and `main` is the production source branch. The lab release script commits directly to `main` for speed; a real team should use reviewed pull requests and branch protection. The verified repository is [ankit563-ai/uc03-bluegreen](https://github.com/ankit563-ai/uc03-bluegreen).

For a new empty repository only, initialize Git, review staged files for secrets, commit, add the remote and push both branches. For an existing clone, do not repeat initialization or remote creation.

```powershell
git branch -a
git remote -v
git log --oneline -6
```

### Terraform provisioning (fresh environment only)

The following commands describe initial setup. **Do not reapply them to the already deployed lab without reconciling CodeDeploy-created ASGs and any console/CLI changes.**

```powershell
terraform init
terraform fmt -check
terraform validate
terraform plan "-var=region=ap-southeast-2" "-var=repository=ankit563-ai/uc03-bluegreen" "-out=uc03.tfplan"
terraform apply uc03.tfplan
terraform output
```

Alternatively, the original package provides `setup.ps1`; explicitly supply `-Region ap-southeast-2` and `-Repository ankit563-ai/uc03-bluegreen`. The helper writes local variable configuration and applies automatically, so review it before running.

In AWS Developer Tools → Settings → Connections, authorize the GitHub connection for the repository. Confirm the connection is available. Open CodePipeline and start a release, then approve the production stage once tests pass. Wait until deployment completes before starting another execution.

```powershell
Start-Process (terraform output -raw website)
```

## 6. CI/CD workflow

| Stage | Input | Processing | Output |
|---|---|---|---|
| Source | GitHub `main` | Fetch selected revision | Source artifact in S3 |
| Build | Source artifact | Run smoke tests; package HTML, scripts and AppSpec | Build artifact in S3 |
| Approval | Successful build | Human reviews proposed production release | Approval or rejection |
| Deploy | Approved build artifact | Provision, install, validate and switch traffic | New production revision |

The source connection in the original configuration uses `DetectChanges = false`, so this lab is manually triggered, not an automatic deployment on every commit.

### BuildSpec

```yaml
version: 0.2
phases:
  build:
    commands:
      - python3 tests/test.py
      - chmod +x scripts/*.sh
artifacts:
  files:
    - appspec.yml
    - site/**/*
    - scripts/**/*
```

### AppSpec

```yaml
version: 0.0
os: linux
files:
  - source: site/
    destination: /var/www/html
file_exists_behavior: OVERWRITE
hooks:
  ApplicationStart:
    - location: scripts/start.sh
      timeout: 120
      runas: root
  ValidateService:
    - location: scripts/validate.sh
      timeout: 120
      runas: root
```

The agent downloads the revision and runs the hooks. ApplicationStart starts the web service; ValidateService checks the local HTTP response for a recognized version. Successful validation precedes the AllowTraffic lifecycle event.

## 7. Release and rollback

### Verified deployment sequence

```mermaid
flowchart LR
    A[BLUE V1: initial] --> B[GREEN V2: release] --> C[BLUE V1: rollback]
    style A fill:#eaf2ff,stroke:#1746a2,color:#1746a2
    style B fill:#e8f8ed,stroke:#167541,color:#167541
    style C fill:#eaf2ff,stroke:#1746a2,color:#1746a2
```

| Operation | Deployment ID | Observed result |
|---|---|---|
| Green release | `d-IE2MFRRBM` | Succeeded; GREEN V2 served by ALB |
| Blue rollback | `d-3UFSZ6L1A` | Succeeded; BLUE V1 restored |

### Release procedure (for a new demonstration)

Only run if the current deployment is finished. Check the desired Git version first: the release helper errors when there is no change to commit.

```powershell
powershell -ExecutionPolicy Bypass -File .\release.ps1 -Version green
aws codepipeline start-pipeline-execution --name uc03-bluegreen --region ap-southeast-2
```

After the current execution's Build stage succeeds, approve the pending Approval action in CodePipeline. The equivalent CLI command is:

```powershell
$approval = aws codepipeline get-pipeline-state --name uc03-bluegreen --region ap-southeast-2 --query "stageStates[?stageName=='Approval'].actionStates[0] | [0]" --output json | ConvertFrom-Json
if ($approval.latestExecution.status -eq 'InProgress' -and $approval.latestExecution.token) {
    aws codepipeline put-approval-result --pipeline-name uc03-bluegreen --stage-name Approval --action-name $approval.actionName --result 'summary=Verified release,status=Approved' --token $approval.latestExecution.token --region ap-southeast-2
}
```

Verify the current pipeline execution and that its source revision matches the intended commit before approving. CodeDeploy creates the replacement instance, downloads the artifact, installs the application, validates it and switches production traffic. The previous fleet is removed according to the deployment configuration.

### Rollback procedure

After the Green deployment has completed, restore Blue V1:

```powershell
powershell -ExecutionPolicy Bypass -File .\release.ps1 -Version blue
aws codepipeline start-pipeline-execution --name uc03-bluegreen --region ap-southeast-2
```

Review and approve the new execution as above. This is a **redeployment of the previous application version**, not an instant switch back to retained infrastructure. The starter config also enables automatic rollback for failures and stopped deployments; a deliberate failure-triggered rollback has not been demonstrated.

### Verification commands (read-only)

```powershell
aws codepipeline get-pipeline-state --name uc03-bluegreen --region ap-southeast-2 --query 'stageStates[].{Stage:stageName,Status:latestExecution.status}' --output table
aws deploy get-deployment --deployment-id d-IE2MFRRBM --region ap-southeast-2 --query 'deploymentInfo.status' --output text
aws deploy get-deployment --deployment-id d-3UFSZ6L1A --region ap-southeast-2 --query 'deploymentInfo.status' --output text
curl.exe -I (terraform output -raw website)
curl.exe (terraform output -raw website)
```

## 8. Testing and verified results

### Automated application smoke test

```python
from pathlib import Path
page = Path('site/index.html').read_text()
assert '<title>UC03 Production</title>' in page
assert any(v in page for v in ('BLUE V1','GREEN V2'))
print('PASS: application smoke tests')
```

Run locally using `python tests/test.py`. The same test runs in CodeBuild. This is a basic static-content smoke test, not a comprehensive unit or integration test suite.

| Test | Actual observed result |
|---|---|
| Python smoke test | PASS; exit code 0 |
| Terraform validation | Valid configuration |
| Terraform formatting | No errors shown |
| CI/CD stages | 4/4 Succeeded |
| Green deployment | Succeeded |
| Blue rollback | Succeeded |
| HTTP response after rollback | 200 OK |
| Application version after rollback | BLUE V1 |
| Post-deployment availability | 30/30 requests passed (100% sampled) |
| Production instance | `i-0982f6cc134e89f1b`, healthy |
| CloudWatch alarms | 3/3 OK at verification |
| S3 public access protection | All four flags true |

Ten visible HTTP timing samples in the terminal log ranged from 0.399 to 0.673 seconds, with an average of approximately 0.479 seconds. These client-side timings include network overhead and are not the same as CloudWatch TargetResponseTime.

### Continuous availability evidence

To test a future release across traffic switching, run this in a separate PowerShell window before starting the pipeline and stop only after the deployment completes. Use Ctrl+C to end sampling. The CSV retains completed samples.

```powershell
$url = terraform output -raw website
$report = 'deployment-availability.csv'
while ($true) {
    $body = curl.exe -sS --max-time 5 -w "`n%{http_code}" $url
    $exit = $LASTEXITCODE
    $http = if ($body) { @($body)[-1] } else { '000' }
    $version = if ($body -match 'GREEN V2') { 'GREEN V2' } elseif ($body -match 'BLUE V1') { 'BLUE V1' } else { 'UNKNOWN' }
    $row = [pscustomobject]@{Time=(Get-Date -Format o); HTTP=$http; Version=$version; Pass=($exit -eq 0 -and $http -eq '200' -and $version -ne 'UNKNOWN')}
    $row | Export-Csv $report -Append -NoTypeInformation
    $row
    Start-Sleep 2
}
```

The recorded 30-request result was collected after deployment. It does not establish continuous zero downtime during the actual switch.

## 9. Monitoring and security

### Monitoring

| Alarm | Metric | Configured threshold | Last observed state |
|---|---|---|---|
| UC03-HealthyHosts | HealthyHostCount | Minimum below 1, two 60-second periods | OK |
| UC03-HTTP-5XX | HTTPCode_ELB_5XX_Count | At least 1, one 60-second period | OK |
| UC03-ResponseTime | TargetResponseTime | Average above 2 seconds, two 60-second periods | OK |

```powershell
aws cloudwatch describe-alarms --alarm-name-prefix UC03- --region ap-southeast-2 --query 'MetricAlarms[].{Name:AlarmName,Metric:MetricName,State:StateValue}' --output table
```

The alarms were created using AWS CLI; they are not known to be managed by Terraform. The HTTP alarm measures load-balancer-generated 5XX errors, not all target-generated errors. Email notifications and alarm-triggered rollback have not been verified.

### Security controls

- Public ALB security group permits inbound TCP port 80 from IPv4 internet clients.
- EC2 security group permits inbound TCP port 80 only from the ALB security group; the verified inbound rules have no public SSH or direct public HTTP entry.
- Four distinct IAM roles exist for CodePipeline, CodeBuild, CodeDeploy and EC2.
- S3 public access blocking is enabled for all four settings.
- The original launch template requires IMDSv2 and supports Systems Manager access.
- Manual approval gates production releases.

The lab uses HTTP, not HTTPS. The original IAM policies include some broad permissions, and an additional launch-template permission policy was added during troubleshooting. A complete least-privilege audit or vulnerability scan has not been performed.

## 10. Troubleshooting

| Observed issue | Investigation and resolution |
|---|---|
| Region access denied | Used authorized Sydney region instead of restricted regions |
| CodeBuild capacity unavailable | Checked service quota; subsequent builds succeeded |
| CodeDeploy IAM permission error | Checked service role and added required launch-template/PassRole permissions |
| Apache / CodeDeploy agent inactive | Investigated initialization; updated bootstrap to install dependencies and start services; later lifecycle events succeeded |
| Old website still visible | Checked lifecycle events and waited for healthy replacement and traffic switching |
| CodeDeploy succeeded, pipeline still in progress | Checked Deploy action execution; pipeline subsequently reported Succeeded |
| CloudWatch insufficient data | Generated HTTP requests; alarm subsequently reported OK |

The package-conflict diagnosis during initialization was a likely cause, not conclusively proven by full cloud-init logs. Preserve the corrected bootstrap from the working repository when reproducing the project. A successful launch requires the agent and Apache to be active.

```bash
sudo systemctl is-active httpd codedeploy-agent
sudo tail -n 80 /var/log/cloud-init-output.log
```

Run Linux commands through an authorized EC2 Session Manager session, not directly in Windows PowerShell.

## 11. Cost and cleanup

The lab uses small EC2 instances and one desired instance per fleet in the starter design. Blue-Green temporarily adds replacement capacity. EC2, ALB, storage, logs, alarms and build usage can incur charges; do not assume the deployment is free.

Two unused ASGs from failed deployments were submitted for deletion after checking the active deployment group and registered production targets. Final deletion confirmation remains outstanding.

```powershell
aws autoscaling describe-auto-scaling-groups --region ap-southeast-2 --query 'AutoScalingGroups[].{Name:AutoScalingGroupName,Desired:DesiredCapacity,Instances:Instances[].InstanceId}' --output table
```

**After examination only:** save evidence, confirm no execution is active, inspect the project-specific ASGs, review the original `cleanup.ps1`, and reconcile Terraform state and local variables before destruction. CodeDeploy-created replacement groups and CLI-created CloudWatch alarms may be outside Terraform state. Remove the three project alarms explicitly if they are no longer required. The original cleanup helper deletes resources permanently; do not run it on a shared or production account without reviewing the scope. Verify that project EC2 instances, ASGs, ALB, target group, artifact bucket, CI/CD resources, IAM resources, alarms and logs are removed. Keep GitHub and sanitized evidence for submission. Check AWS Billing for residual charges.

## 12. Limitations and improvements

- One instance per fleet is a cost-conscious lab configuration, not a highly available production architecture.
- Use private application subnets, TLS/HTTPS, controlled egress and an appropriate multi-AZ fleet in a production design.
- Replace direct production branch commits with reviewed pull requests and stronger test/security gates.
- Pin and bake dependencies into a tested AMI to reduce replacement bootstrap time.
- Add infrastructure-managed monitoring, notifications, target-generated 5XX alarms, and a least-privilege IAM review.
- Record continuous availability across both release and rollback and test a deliberate failure-triggered rollback.
- Reconcile Terraform drift caused by replacement ASGs and CLI changes before further provisioning.

## 13. Submission evidence

| Evidence | Status / link |
|---|---|
| Source and README | [GitHub repository](https://github.com/ankit563-ai/uc03-bluegreen) |
| Production website | [ALB URL](http://uc03-bluegreen-596695139.ap-southeast-2.elb.amazonaws.com) — available only while infrastructure is running |
| Pipeline | [AWS CodePipeline](https://ap-southeast-2.console.aws.amazon.com/codesuite/codepipeline/pipelines?region=ap-southeast-2) |
| Green release | [Deployment d-IE2MFRRBM](https://console.aws.amazon.com/codedeploy/home?region=ap-southeast-2#/deployments/d-IE2MFRRBM) |
| Blue rollback | [Deployment d-3UFSZ6L1A](https://console.aws.amazon.com/codedeploy/home?region=ap-southeast-2#/deployments/d-3UFSZ6L1A) |
| Monitoring | [CloudWatch](https://ap-southeast-2.console.aws.amazon.com/cloudwatch/home?region=ap-southeast-2#alarmsV2:) |
| Verification log | `UC03-Final-Verification.txt` (local) |
| Availability report | `website-test-report.csv` (local) |
| Rollback video | `UC03_Rollback_Demonstration.mp4` — illustrated narration based on verified results, not live screen capture |

AWS console links require authorized account access. Add actual release and rollback screen recordings and screenshots to the submission if required; do not present illustrations as live recordings.

## References

- [AWS CodeDeploy documentation](https://docs.aws.amazon.com/codedeploy/latest/userguide/welcome.html)
- [AWS CodePipeline documentation](https://docs.aws.amazon.com/codepipeline/latest/userguide/welcome.html)
- [AWS CodeBuild documentation](https://docs.aws.amazon.com/codebuild/latest/userguide/welcome.html)
- [Terraform AWS provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

## Conclusion

UC03 successfully demonstrates an AWS CI/CD pipeline with automated smoke tests, manual production approval, Blue-Green traffic switching, a successful Green V2 release and a successful redeployment of Blue V1. The verified application responded successfully to all 30 sampled requests after deployment, and the three configured monitoring alarms reported OK. Continuous zero-downtime measurement and production-grade hardening remain future verification work.

---
**Project repository:** [ankit563-ai/uc03-bluegreen](https://github.com/ankit563-ai/uc03-bluegreen)  
**Use Case:** UC03 | DevOps Engineering ESE
