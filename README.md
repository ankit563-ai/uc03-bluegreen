# UC03 - Blue-Green CI/CD Pipeline for a Production Web App

## Problem Statement
Traditional application releases can cause downtime.
This project implements Blue-Green deployment using
AWS DevOps services to maintain application availability
while releasing new application versions.

## Objectives
- Automated CI/CD pipeline
- Blue-Green deployment
- Manual production approval
- Automated application testing
- Health-based traffic switching
- Rollback to previous stable version
- Monitoring and security

## Technologies
- AWS CodePipeline
- AWS CodeBuild
- AWS CodeDeploy
- Amazon EC2
- EC2 Auto Scaling
- Application Load Balancer
- Amazon S3
- AWS IAM
- Amazon CloudWatch
- Terraform
- Git and GitHub
- Python
- Apache HTTP Server

## Architecture

Developer
    |
GitHub (main and develop)
    |
AWS CodePipeline
    |
AWS CodeBuild
    |
Automated Smoke Testing
    |
S3 Build Artifacts
    |
Manual Approval
    |
AWS CodeDeploy
    |
Blue-Green EC2 Auto Scaling Environments
    |
Application Load Balancer
    |
Production Users

## Deployment Results

Initial Version: BLUE V1
New Release: GREEN V2
Rollback Version: BLUE V1

Green Deployment ID: d-IE2MFRRBM
Rollback Deployment ID: d-3UFSZ6L1A

Both deployments completed successfully.

## Testing Results

Application smoke tests: PASS
Terraform validation: PASS
Website availability test: 30/30 PASS
Observed HTTP status: 200
Observed availability during test: 100%
Production target health: Healthy

Continuous zero-downtime testing across the full
deployment period remains to be documented.

## CI/CD Pipeline Results

Source: Succeeded
Build: Succeeded
Approval: Succeeded
Deploy: Succeeded

## Monitoring

CloudWatch alarms:
- UC03-HealthyHosts
- UC03-HTTP-5XX
- UC03-ResponseTime

## Security

- Dedicated IAM service roles
- EC2 instance role
- S3 public access blocked
- Security groups
- Manual production approval

## AWS Region

ap-southeast-2 (Sydney)

## Repository

https://github.com/ankit563-ai/uc03-bluegreen

## Production Website

http://uc03-bluegreen-596695139.ap-southeast-2.elb.amazonaws.com

## Conclusion

The project successfully demonstrates an automated
Blue-Green CI/CD pipeline, application testing,
production traffic switching and rollback through
redeployment of the previous stable version.
