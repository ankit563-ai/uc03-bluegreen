$ErrorActionPreference='Stop'
$region=terraform output -raw region
if($LASTEXITCODE -ne 0){throw 'Run from initialized project'}
$confirmation=Read-Host 'Confirm no deployment is running. Delete ALL UC03 resources? Type DELETE'
if($confirmation -ne 'DELETE'){return}
aws deploy delete-deployment-group --application-name uc03-bluegreen --deployment-group-name production --region $region
# CodeDeploy creates ASGs outside Terraform. Find only project-tagged groups or groups using the project launch template.
$groups=(aws autoscaling describe-auto-scaling-groups --region $region --output json | ConvertFrom-Json).AutoScalingGroups
foreach($g in $groups){
 if($g.AutoScalingGroupName -ne 'uc03-bluegreen-initial' -and (($g.Tags | Where-Object {$_.Key -eq 'Project' -and $_.Value -eq 'uc03-bluegreen'}) -or ($g.LaunchTemplate.LaunchTemplateName -like 'uc03-bluegreen-*'))){
 aws autoscaling delete-auto-scaling-group --auto-scaling-group-name $g.AutoScalingGroupName --force-delete --region $region
 if($LASTEXITCODE -ne 0){throw 'ASG cleanup failed'}
 aws autoscaling wait group-not-exists --auto-scaling-group-names $g.AutoScalingGroupName --region $region
 }
}
terraform destroy -auto-approve
if($LASTEXITCODE -ne 0){throw 'Destroy failed; inspect errors and retry'}
aws logs delete-log-group --log-group-name /aws/codebuild/uc03-bluegreen --region $region
