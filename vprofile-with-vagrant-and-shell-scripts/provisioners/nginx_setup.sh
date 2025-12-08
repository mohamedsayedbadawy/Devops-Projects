#!/bin/bash
# Nginx Web Server Setup Script for Ubuntu
# Save this as: nginx_setup.sh in your vagrant project directory

# Switch to root user environment
sudo -i bash << 'SCRIPT_END'

set -e

echo "=========================================="
echo "=== Provisioning Nginx Web Server: $(hostname) ==="
echo "=========================================="

echo "Step 1: Updating system packages..."
apt update

echo "Step 2: Installing Nginx..."
apt install -y nginx

echo "Step 3: Creating SSL directory..."
mkdir -p /etc/nginx/ssl

echo "Step 4: Generating self-signed SSL certificate..."
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/nginx/ssl/nginx.key \
    -out /etc/nginx/ssl/nginx.crt \
    -subj "/C=US/ST=State/L=City/O=Organization/OU=IT/CN=192.168.56.11"

echo "Step 5: Configuring Nginx default site..."
cat <<'EOF' > /etc/nginx/sites-available/default
# HTTP Server
server {
    listen 80;
    server_name 192.168.56.11;
    
    # Proxy all HTTP requests directly to Tomcat
    location / {
        proxy_pass http://192.168.56.12:8080/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_redirect off;
    }
}

# HTTPS Server
server {
    listen 443 ssl;
    server_name 192.168.56.11;
    
    # SSL Configuration
    ssl_certificate     /etc/nginx/ssl/nginx.crt;
    ssl_certificate_key /etc/nginx/ssl/nginx.key;
    
    # SSL Security Settings
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;
    
    # Proxy all HTTPS requests directly to Tomcat
    location / {
        proxy_pass http://192.168.56.12:8080/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_redirect off;
    }
}
EOF

echo "Step 6: Testing Nginx configuration..."
nginx -t

echo "Step 7: Enabling and starting Nginx..."
systemctl enable nginx
systemctl restart nginx

echo "Step 8: Verifying Nginx status..."
systemctl status nginx --no-pager

echo ""
echo "=========================================="
echo "Nginx Setup Completed Successfully!"
echo "=========================================="
echo "HTTP URL:  http://192.168.56.11"
echo "HTTPS URL: https://192.168.56.11"
echo ""
echo "SSL Certificate: /etc/nginx/ssl/nginx.crt"
echo "SSL Key:         /etc/nginx/ssl/nginx.key"
echo ""
echo "Proxying to Tomcat: 192.168.56.12:8080"
echo "=========================================="

SCRIPT_END