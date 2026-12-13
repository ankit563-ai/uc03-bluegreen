param([Parameter(Mandatory=$true)][string]$Repository,[string]$Region='us-east-1')
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
aws sts get-caller-identity
if($LASTEXITCODE -ne 0){throw 'Configure AWS CLI credentials first'}
@{repository=$Repository;region=$Region} | ConvertTo-Json | Set-Content -Encoding ascii terraform.auto.tfvars.json
terraform init
if($LASTEXITCODE -ne 0){throw 'Init failed'}
terraform validate
if($LASTEXITCODE -ne 0){throw 'Validation failed'}
terraform apply -auto-approve
if($LASTEXITCODE -ne 0){throw 'Apply failed'}
terraform output
Start-Process "https://$Region.console.aws.amazon.com/codesuite/settings/connections?region=$Region"
