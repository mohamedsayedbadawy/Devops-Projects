#!/bin/bash
# MariaDB Database Setup Script for Vagrant
# This script installs MariaDB, creates database, and imports data
# Save this as: mysql_setup.sh in your vagrant project directory

echo "=========================================="
echo "Starting MariaDB Setup..."
echo "=========================================="

# Update system packages
echo "Step 1: Updating system packages..."
sudo dnf update -y

# Install MariaDB Server
echo "Step 2: Installing MariaDB Server..."
sudo dnf install -y mariadb-server git

# Start and enable MariaDB service
echo "Step 3: Starting MariaDB service..."
sudo systemctl start mariadb
sudo systemctl enable mariadb
sudo systemctl status mariadb --no-pager

# Wait for MariaDB to be ready
sleep 5

# Clone the repository with database backup
echo "Step 4: Cloning source code repository..."
cd ~
if [ -d "sourcecodeseniorwr" ]; then
    echo "Repository already exists, pulling latest changes..."
    cd sourcecodeseniorwr
    git pull
    cd ~
else
    git clone https://github.com/abdelrahmanonline4/sourcecodeseniorwr.git
fi

# Create database
echo "Step 5: Creating 'accounts' database..."
sudo mysql -u root -e "CREATE DATABASE IF NOT EXISTS accounts;"
sudo mysql -u root -e "SHOW DATABASES;"

# Import database backup
echo "Step 6: Importing database backup..."
DB_BACKUP_PATH=~/sourcecodeseniorwr/src/main/resources/db_backup.sql

if [ -f "$DB_BACKUP_PATH" ]; then
    sudo mysql -u root accounts < "$DB_BACKUP_PATH"
    echo "Database backup imported successfully!"
else
    echo "ERROR: Database backup file not found at $DB_BACKUP_PATH"
    exit 1
fi

# Create database user for remote access
echo "Step 7: Creating database user 'admin'..."
sudo mysql -u root <<MYSQL_SCRIPT
CREATE USER IF NOT EXISTS 'admin'@'%' IDENTIFIED BY 'admin123';
GRANT ALL PRIVILEGES ON accounts.* TO 'admin'@'%';
FLUSH PRIVILEGES;
SELECT User, Host FROM mysql.user WHERE User='admin';
MYSQL_SCRIPT

# Configure MariaDB to listen on all interfaces
echo "Step 8: Configuring MariaDB for remote access..."
sudo bash -c 'cat > /etc/my.cnf.d/mariadb-server.cnf <<EOF
[mysqld]
bind-address = 0.0.0.0
port = 3306

# Performance settings
max_connections = 200
innodb_buffer_pool_size = 256M
EOF'

# Restart MariaDB to apply changes
echo "Step 9: Restarting MariaDB service..."
sudo systemctl restart mariadb

# Configure firewall to allow MySQL connections
echo "Step 10: Configuring firewall..."
sudo firewall-cmd --permanent --add-port=3306/tcp
sudo firewall-cmd --reload
sudo firewall-cmd --list-all

# Verify database and tables
echo "Step 11: Verifying database setup..."
sudo mysql -u root -e "USE accounts; SHOW TABLES;"

# Get IP address
DB_IP=$(hostname -I | awk '{print $2}')
echo ""
echo "=========================================="
echo "MariaDB Setup Completed Successfully!"
echo "=========================================="
echo "Database: accounts"
echo "Username: admin"
echo "Password: admin123"
echo "Host: $DB_IP (or 192.168.56.15)"
echo "Port: 3306"
echo ""
echo "Connection string:"
echo "mysql -h $DB_IP -u admin -padmin123 accounts"
echo "=========================================="
