#!/bin/bash

# Memcached Setup Script for Vagrant
# This script installs and configures Memcached on CentOS 9
# Save this as: memcached_setup.sh in your vagrant project directory

echo "=========================================="
echo "Starting Memcached Setup..."
echo "=========================================="

# Update system packages
echo "Step 1: Updating system packages..."
sudo dnf update -y

# Install Memcached
echo "Step 2: Installing Memcached..."
sudo dnf install -y memcached

# Configure Memcached to listen on all interfaces
echo "Step 3: Configuring Memcached..."
sudo sed -i 's/OPTIONS=.*/OPTIONS="-l 0.0.0.0 -p 11211 -U 11111 -m 64 -c 1024"/' /etc/sysconfig/memcached

# Alternative: Create a custom config
sudo bash -c 'cat > /etc/sysconfig/memcached <<EOF
PORT="11211"
USER="memcached"
MAXCONN="1024"
CACHESIZE="64"
OPTIONS="-l 0.0.0.0 -U 11111"
EOF'

# Start and enable Memcached service
echo "Step 4: Starting Memcached service..."
sudo systemctl start memcached
sudo systemctl enable memcached
sudo systemctl status memcached --no-pager

# Configure firewall to allow Memcached connections
echo "Step 5: Configuring firewall..."
sudo firewall-cmd --permanent --add-port=11211/tcp
sudo firewall-cmd --permanent --add-port=11111/udp
sudo firewall-cmd --reload
sudo firewall-cmd --list-all

# Verify Memcached is running
echo "Step 6: Verifying Memcached installation..."
sudo systemctl is-active memcached

# Test Memcached connectivity
echo "Step 7: Testing Memcached..."
echo "stats" | nc localhost 11211 || echo "Netcat not installed, skipping test"

# Get IP address
MC_IP=$(hostname -I | awk '{print $2}')

echo ""
echo "=========================================="
echo "Memcached Setup Completed Successfully!"
echo "=========================================="
echo "Host: $MC_IP (or 192.168.56.14)"
echo "TCP Port: 11211"
echo "UDP Port: 11111"
echo "Memory: 64 MB"
echo "Max Connections: 1024"
echo ""
echo "Test connection from another machine:"
echo "telnet $MC_IP 11211"
echo "=========================================="
