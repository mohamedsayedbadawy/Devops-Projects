#!/bin/bash

# RabbitMQ Setup Script for Vagrant
# This script installs and configures RabbitMQ on CentOS 9
# Save this as: rabbitmq_setup.sh in your vagrant project directory

echo "=========================================="
echo "Starting RabbitMQ Setup..."
echo "=========================================="

# Update system packages
echo "Step 1: Updating system packages..."
sudo dnf update -y

# Install required dependencies
echo "Step 2: Installing dependencies..."
sudo dnf install -y curl wget gnupg2

# Install Erlang (required for RabbitMQ)
echo "Step 3: Installing Erlang..."
sudo dnf install -y erlang socat logrotate

# Import RabbitMQ signing key
echo "Step 4: Adding RabbitMQ repository..."
sudo rpm --import 'https://github.com/rabbitmq/signing-keys/releases/download/3.0/rabbitmq-release-signing-key.asc'
sudo rpm --import 'https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-erlang.E495BB49CC4BBE5B.key'
sudo rpm --import 'https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-server.9F4587F226208342.key'

# Add RabbitMQ repository
sudo tee /etc/yum.repos.d/rabbitmq.repo <<EOF
[rabbitmq-server]
name=rabbitmq-server
baseurl=https://packagecloud.io/rabbitmq/rabbitmq-server/el/9/\$basearch
repo_gpgcheck=1
gpgcheck=1
enabled=1
gpgkey=https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-server.9F4587F226208342.key
sslverify=1
sslcacert=/etc/pki/tls/certs/ca-bundle.crt
metadata_expire=300
pkg_gpgcheck=1
autorefresh=1
type=rpm-md

[rabbitmq-erlang]
name=rabbitmq-erlang
baseurl=https://packagecloud.io/rabbitmq/erlang/el/9/\$basearch
repo_gpgcheck=1
gpgcheck=1
enabled=1
gpgkey=https://github.com/rabbitmq/signing-keys/releases/download/3.0/cloudsmith.rabbitmq-erlang.E495BB49CC4BBE5B.key
sslverify=1
sslcacert=/etc/pki/tls/certs/ca-bundle.crt
metadata_expire=300
pkg_gpgcheck=1
autorefresh=1
type=rpm-md
EOF

# Install RabbitMQ
echo "Step 5: Installing RabbitMQ Server..."
sudo dnf install -y rabbitmq-server

# Start and enable RabbitMQ service
echo "Step 6: Starting RabbitMQ service..."
sudo systemctl start rabbitmq-server
sudo systemctl enable rabbitmq-server

# Wait for RabbitMQ to start
sleep 10

# Enable RabbitMQ Management Plugin
echo "Step 7: Enabling RabbitMQ Management Plugin..."
sudo rabbitmq-plugins enable rabbitmq_management

# Create 'guest' user and set password to 'guest' (for Tomcat connection)
echo "Step 8: Configuring 'guest' user for remote access..."
sudo rabbitmqctl delete_user guest || true
sudo rabbitmqctl add_user guest guest
sudo rabbitmqctl set_user_tags guest administrator
sudo rabbitmqctl set_permissions -p / guest ".*" ".*" ".*"

# Allow guest user to connect from remote hosts
echo "Step 9: Configuring RabbitMQ for remote connections..."
sudo bash -c 'cat > /etc/rabbitmq/rabbitmq.conf <<EOF
loopback_users = none
listeners.tcp.default = 5672
management.tcp.port = 15672
management.tcp.ip = 0.0.0.0
EOF'

# Restart RabbitMQ to apply changes
echo "Step 10: Restarting RabbitMQ service..."
sudo systemctl restart rabbitmq-server

# Wait for restart
sleep 10

# Configure firewall
echo "Step 11: Configuring firewall..."
sudo firewall-cmd --permanent --add-port=5672/tcp   # AMQP port
sudo firewall-cmd --permanent --add-port=15672/tcp  # Management UI port
sudo firewall-cmd --reload
sudo firewall-cmd --list-all

# Verify RabbitMQ status
echo "Step 12: Verifying RabbitMQ installation..."
sudo systemctl status rabbitmq-server --no-pager
sudo rabbitmqctl status
sudo rabbitmqctl list_users

# Get IP address
RMQ_IP=$(hostname -I | awk '{print $2}')

echo ""
echo "=========================================="
echo "RabbitMQ Setup Completed Successfully!"
echo "=========================================="
echo "Host: $RMQ_IP (or 192.168.56.13)"
echo "AMQP Port: 5672"
echo "Management UI Port: 15672"
echo ""
echo "User Credentials:"
echo "  Username: guest"
echo "  Password: guest"
echo "  Permissions: Full access (administrator)"
echo ""
echo "Management UI:"
echo "  http://$RMQ_IP:15672"
echo "  http://192.168.56.13:15672"
echo ""
echo "Connection String for Tomcat:"
echo "  amqp://guest:guest@$RMQ_IP:5672/"
echo "=========================================="
