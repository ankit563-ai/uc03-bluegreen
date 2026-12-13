param([ValidateSet('blue','green')][string]$Version='green')
$ErrorActionPreference='Stop'
$p=Join-Path $PSScriptRoot 'site/index.html'
$s=Get-Content $p -Raw
if($Version -eq 'green') {$s=$s.Replace('BLUE V1','GREEN V2').Replace('#eaf2ff','#e8f8ed').Replace('#1746a2','#167541')} else {$s=$s.Replace('GREEN V2','BLUE V1').Replace('#e8f8ed','#eaf2ff').Replace('#167541','#1746a2')}
[IO.File]::WriteAllText($p,$s)
git add site/index.html
git commit -m "Release $Version"
if($LASTEXITCODE -ne 0){throw 'Commit failed or version unchanged'}
git push origin main
if($LASTEXITCODE -ne 0){throw 'Push failed'}
