#!/bin/bash
set -euxo pipefail
dnf install -y httpd
systemctl enable --now httpd
echo '<h1>BLUE V1</h1>' > /var/www/html/index.html
dnf install -y ruby wget
cd /tmp
wget -O install https://aws-codedeploy-${region}.s3.${region}.amazonaws.com/latestv2/install
chmod +x install
./install auto
systemctl enable --now codedeploy-agent
