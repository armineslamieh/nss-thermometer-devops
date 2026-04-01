#!/bin/bash
set -e

apt update -y
apt install -y docker.io git
systemctl enable docker
systemctl start docker