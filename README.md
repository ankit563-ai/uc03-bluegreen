# UC03 – Blue-Green CI/CD Pipeline

## Fast exam setup (Windows PowerShell)
Target: 30 minutes of hands-on setup, not a guaranteed end-to-end deployment duration. AWS provisioning, IAM propagation, builds and replacement EC2 launches can exceed this. Requires an active AWS account, sufficient IAM permissions, Terraform, AWS CLI, Git, default VPC with public subnets in at least two AZs, and GitHub account. Uses one t3.micro per fleet to minimize cost. All resources are billable; HTTP only for lab use. Never upload credentials or Terraform state.

1. Extract ZIP, open PowerShell inside UC03-BlueGreen. Run `aws --version`, `terraform -version`, `git --version`, `aws sts get-caller-identity`. If needed configure AWS CLI with `aws configure` or your institution's temporary credentials/session token.
2. Create an empty GitHub repository named `uc03-bluegreen` (no README). Replace YOURNAME below.

```powershell
 git init -b main
 git add .
 git commit -m "Blue V1 initial release"
 git remote add origin https://github.com/YOURNAME/uc03-bluegreen.git
 git push -u origin main
 git branch develop
 git push -u origin develop
 powershell -ExecutionPolicy Bypass -File .\setup.ps1 -Repository YOURNAME/uc03-bluegreen
```
If Git asks for identity, set `git config user.name "Your Name"` and `git config user.email "your-email"` then retry commit. Use GitHub browser authentication, not a password.

3. AWS Developer Tools > Settings > Connections > uc03-bluegreen > Update pending connection. Authorize GitHub and grant access to your repository. Open CodePipeline > uc03-bluegreen > Release change. The initial Blue page is also installed by launch-template user data. Wait for initial EC2 target health and agent installation (check EC2 system log if needed). Open the URL: `Start-Process (terraform output -raw website)`.
4. Approve the Approval stage after successful build. Wait for Deploy success. CodeDeploy copies the ASG, installs the artifact, registers the replacement in the ALB target group and removes the old fleet. This establishes a successful V1 revision for rollback. Do not start another release while a deployment is active.
5. Release V2: `powershell -ExecutionPolicy Bypass -File .\release.ps1 -Version green`. In CodePipeline click Release change, approve, wait for success, refresh ALB URL. The GitHub trigger is deliberately manual to avoid overlapping runs during the lab. For normal automatic triggers set DetectChanges to true before initial apply. Record the pipeline, target health, deployment ID and website before/after.
6. Rollback: `powershell -ExecutionPolicy Bypass -File .\release.ps1 -Version blue`. Release change, approve and wait. This is a new deployment of the previous version, not an instantaneous switch. Automatic rollback is also enabled for deployment failures after a successful revision exists. Do not claim automatic rollback was demonstrated unless you actually test a failing deployment.
7. Availability evidence: run the following in a second PowerShell window during deployment (Ctrl+C to stop):
```powershell
$url=terraform output -raw website
while ($true) { try { $r=Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 5; Write-Host (Get-Date) $r.StatusCode } catch { Write-Host (Get-Date) $_.Exception.Message }; Start-Sleep 2 }
```
Record results; zero downtime is a design objective, not a verified guarantee.
8. Cleanup after recording: wait for pipeline and deployment to finish, then `powershell -ExecutionPolicy Bypass -File .\cleanup.ps1`. Type DELETE. Verify EC2, Auto Scaling, ALB, target group, CodeDeploy, CodeBuild, CodePipeline, S3 and IAM in AWS console. Retain GitHub repo for submission. CodeDeploy creates replacement ASGs outside Terraform; cleanup script handles project-tagged copies. Do not reapply Terraform after successful deployments without reconciling ASG drift. If cleanup fails, inspect remaining resources and retry; check billing.

## Architecture
GitHub main -> CodePipeline -> CodeBuild (smoke tests) -> private S3 artifact -> manual approval -> CodeDeploy EC2 Blue/Green -> Auto Scaling replacement fleet -> ALB target registration/deregistration. IAM roles scoped to project artifacts; no inbound SSH; IMDSv2. Git branching: develop for changes, main for approved production. Release helper commits directly to main for speed; use PRs in production.

## Evidence to submit
Working pipeline, buildspec.yml, appspec.yml, release and rollback video, README, Terraform, health checks and cleanup evidence. No live AWS deployment has been executed or verified by the author of this package. Local Python smoke test and Bash syntax checks were performed. Terraform validation must be run on your computer.

References: https://docs.aws.amazon.com/codedeploy/latest/userguide/deployment-groups-create-blue-green.html and https://docs.aws.amazon.com/codepipeline/latest/userguide/connections-github.html
