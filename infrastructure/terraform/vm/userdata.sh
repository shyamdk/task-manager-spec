#!/bin/bash
# Cloud-init script for Task Manager VM setup

set -e

# Update system
apt-get update
apt-get upgrade -y

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
usermod -aG docker ubuntu

# Install Docker Compose
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Create application directory
mkdir -p /opt/task-manager/data
chown ubuntu:ubuntu /opt/task-manager

# Mount data volume
if [ -e /dev/oracleoci/oraclevdb ]; then
    # Format if not already formatted
    if ! blkid /dev/oracleoci/oraclevdb; then
        mkfs.ext4 /dev/oracleoci/oraclevdb
    fi

    # Mount volume
    mkdir -p /mnt/data
    echo "/dev/oracleoci/oraclevdb /mnt/data ext4 defaults,nofail 0 2" >> /etc/fstab
    mount -a

    # Link to application data directory
    ln -s /mnt/data /opt/task-manager/data
fi

# Install Python and dependencies
apt-get install -y python3-pip python3-venv

# Create docker-compose.yml
cat > /opt/task-manager/docker-compose.yml <<'EOF'
version: '3.8'

services:
  backend:
    image: task-manager-backend:latest
    ports:
      - "8000:8000"
    environment:
      - AUTH_MODE=oci
      - DATABASE_URL=sqlite:///./data/tasks.db
    volumes:
      - ./data:/app/data
    restart: unless-stopped

  frontend:
    image: task-manager-frontend:latest
    ports:
      - "8501:8501"
    environment:
      - API_BASE_URL=http://backend:8000/api/v1
      - AUTH_MODE=oci
    restart: unless-stopped
    depends_on:
      - backend
EOF

# Create systemd service
cat > /etc/systemd/system/task-manager.service <<'EOF'
[Unit]
Description=Task Manager Application
Requires=docker.service
After=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=/opt/task-manager
ExecStart=/usr/local/bin/docker-compose up -d
ExecStop=/usr/local/bin/docker-compose down
User=ubuntu

[Install]
WantedBy=multi-user.target
EOF

# Enable and start service
systemctl daemon-reload
systemctl enable task-manager.service

# Install OCI CLI for OCI IAM integration
curl -L https://raw.githubusercontent.com/oracle/oci-cli/master/scripts/install/install.sh -o install_oci_cli.sh
bash install_oci_cli.sh --accept-all-defaults

echo "Task Manager VM setup complete!"
