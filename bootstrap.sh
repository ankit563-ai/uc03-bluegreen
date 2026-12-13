#!/bin/bash
set -euxo pipefail
dnf install -y httpd ruby wget curl
systemctl enable --now httpd
printf '<h1 style="color:blue">BLUE V1 - initial production</h1>' > /var/www/html/index.html
cd /tmp
wget -O install https://aws-codedeploy-${region}.s3.${region}.amazonaws.com/latest/install
chmod +x install
./install auto
systemctl enable --now codedeploy-agent
