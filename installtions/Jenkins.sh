#!/bin/bash

set -Eeuo pipefail

# Run as root
if [[ "$EUID" -ne 0 ]]; then
    echo "Please run using: sudo bash install-devops-tools.sh"
    exit 1
fi

# Check operating system
if [[ ! -f /etc/os-release ]]; then
    echo "Cannot identify operating system."
    exit 1
fi

source /etc/os-release

if [[ "$ID" != "ubuntu" ]]; then
    echo "This script supports Ubuntu only."
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive

echo "================================================"
echo "  END-TO-END JENKINS + DEVOPS INSTALLATION"
echo "================================================"

# 1. Update system
echo "[1/10] Updating Ubuntu..."

apt-get update
apt-get upgrade -y

# 2. Install Java and dependencies
echo "[2/10] Installing Java 21..."

apt-get install -y \
    openjdk-21-jdk \
    fontconfig \
    curl \
    wget \
    gnupg \
    ca-certificates \
    lsb-release \
    apt-transport-https \
    software-properties-common

java -version

# 3. Install Jenkins LTS
echo "[3/10] Installing Jenkins LTS..."

mkdir -p /usr/share/keyrings

curl -fsSL \
    https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key \
    -o /usr/share/keyrings/jenkins-keyring.asc

chmod 644 /usr/share/keyrings/jenkins-keyring.asc

echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
    > /etc/apt/sources.list.d/jenkins.list

apt-get update
apt-get install -y jenkins

# 4. Install Docker Engine
echo "[4/10] Installing Docker..."

install -m 0755 -d /etc/apt/keyrings

curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    -o /etc/apt/keyrings/docker.asc

chmod a+r /etc/apt/keyrings/docker.asc

UBUNTU_CODENAME="${UBUNTU_CODENAME:-$VERSION_CODENAME}"

cat > /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${UBUNTU_CODENAME}
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

apt-get update

apt-get install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

systemctl enable --now docker

# 5. Give Jenkins Docker permissions
echo "[5/10] Configuring Jenkins Docker permissions..."

getent group docker >/dev/null || groupadd docker

usermod -aG docker jenkins

# 6. Install AWS CLI
echo "[6/10] Installing AWS CLI..."

apt-get install -y awscli

# 7. Install Maven
echo "[7/10] Installing Maven..."

apt-get install -y maven

# 8. Install Terraform
echo "[8/10] Installing Terraform..."

wget -qO- https://apt.releases.hashicorp.com/gpg \
    | gpg --dearmor \
    -o /usr/share/keyrings/hashicorp-archive-keyring.gpg

chmod 644 /usr/share/keyrings/hashicorp-archive-keyring.gpg

echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com ${UBUNTU_CODENAME} main" \
    > /etc/apt/sources.list.d/hashicorp.list

apt-get update
apt-get install -y terraform

# 9. Start and enable services
echo "[9/10] Starting Jenkins and Docker..."

systemctl daemon-reload

systemctl enable jenkins
systemctl restart docker
systemctl restart jenkins

# 10. Configure firewall
echo "[10/10] Configuring firewall..."

if command -v ufw >/dev/null 2>&1; then
    if ufw status | grep -q "Status: active"; then
        ufw allow 8080/tcp
        echo "Jenkins port 8080 allowed in UFW."
    else
        echo "UFW is inactive. Not enabling it automatically."
    fi
fi

echo ""
echo "================================================"
echo "       INSTALLATION COMPLETED SUCCESSFULLY"
echo "================================================"

echo ""
echo "Installed versions:"
echo "------------------------------------------------"

java -version 2>&1 | head -n 1
jenkins --version
docker --version
docker compose version
aws --version
mvn --version | head -n 1
terraform --version | head -n 1

echo ""
echo "Service status:"
echo "------------------------------------------------"

systemctl is-active jenkins
systemctl is-active docker

echo ""
echo "Jenkins URL:"
echo "http://YOUR_EC2_PUBLIC_IP:8080"

echo ""
echo "Jenkins Initial Admin Password:"
echo "sudo cat /var/lib/jenkins/secrets/initialAdminPassword"

echo ""
echo "================================================"
echo "         ALL TASKS COMPLETED"
echo "================================================"


============================================================================



# Create script
nano install-devops-tools.sh

# Make executable
chmod +x install-devops-tools.sh

# Execute with automatic package approval
sudo bash install-devops-tools.sh


sudo usermod -aG docker jenkins
sudo systemctl restart jenkins