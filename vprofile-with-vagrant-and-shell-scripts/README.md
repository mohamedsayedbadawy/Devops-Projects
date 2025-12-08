# VProfile Multi-Tier Web Application Stack

![VProfile Multi-Tier Architecture](architecture-diagram.png)

A complete, production-ready multi-tier web application infrastructure automated with Vagrant and Shell provisioning scripts. This project demonstrates a full-stack deployment with web server, application server, message queue, caching layer, and database tier.

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Infrastructure Components](#infrastructure-components)
- [Network Configuration](#network-configuration)
- [Application Details](#application-details)
- [Troubleshooting](#troubleshooting)
- [Security Considerations](#security-considerations)
- [Contributing](#contributing)

## 🎯 Overview

This project provisions a complete multi-tier application stack using **Vagrant** and **VirtualBox**, featuring:

- **Web Tier**: Nginx reverse proxy with SSL/TLS support
- **Application Tier**: Apache Tomcat 9 with Java-based web application
- **Message Queue**: RabbitMQ for asynchronous messaging
- **Caching Layer**: Memcached for session and data caching
- **Database Tier**: MariaDB (MySQL) for persistent data storage

All components are automatically configured and connected through automated shell provisioning scripts.

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      Client Browser                          │
└──────────────────────┬──────────────────────────────────────┘
                       │ HTTP/HTTPS
                       ▼
┌─────────────────────────────────────────────────────────────┐
│  VM1: Nginx Web Server (192.168.56.11)                      │
│  - Reverse Proxy                                             │
│  - SSL/TLS Termination                                       │
│  - Load Balancing                                            │
└──────────────────────┬──────────────────────────────────────┘
                       │ HTTP :8080
                       ▼
┌─────────────────────────────────────────────────────────────┐
│  VM2: Tomcat Application Server (192.168.56.12)             │
│  - Java Web Application (VProfile v2)                       │
│  - Apache Tomcat 9.0.112                                    │
│  - JDK 17                                                    │
└──────┬────────────────┬─────────────────┬───────────────────┘
       │                │                 │
       │ :5672          │ :11211          │ :3306
       ▼                ▼                 ▼
┌──────────────┐ ┌──────────────┐ ┌──────────────────┐
│ VM3: RabbitMQ│ │VM4: Memcached│ │ VM5: MariaDB     │
│ (56.13)      │ │ (56.14)      │ │ (56.15)          │
│              │ │              │ │                  │
│ Message      │ │ Session &    │ │ Database:        │
│ Queue        │ │ Data Cache   │ │ accounts         │
└──────────────┘ └──────────────┘ └──────────────────┘
```

## 💻 Prerequisites

Before you begin, ensure you have the following installed on your host machine:

| Software | Version | Purpose |
|----------|---------|---------|
| **VirtualBox** | 6.1+ | Virtualization platform |
| **Vagrant** | 2.2+ | VM provisioning and management |
| **Git** | Any | Clone repository (optional) |

### System Requirements

- **RAM**: Minimum 8GB (16GB recommended)
- **Disk Space**: At least 20GB free
- **CPU**: 4+ cores recommended
- **OS**: Windows, macOS, or Linux

## 🚀 Quick Start

### 1. Clone or Download the Repository

```bash
git clone <repository-url>
cd vprofile-with-vagrant-and-shell-scripts
```

### 2. Start All VMs

```bash
vagrant up
```

This command will:
- Download the required base boxes (Ubuntu 22.04 and CentOS 9)
- Create and configure 5 virtual machines
- Run provisioning scripts to install and configure all services
- Takes approximately 15-30 minutes on first run

### 3. Access the Application

Once provisioning is complete:

- **Web Application (HTTP)**: http://192.168.56.11
- **Web Application (HTTPS)**: https://192.168.56.11
- **Tomcat Manager**: http://192.168.56.12:8080/manager
  - Username: `admin`
  - Password: `admin`
- **RabbitMQ Management**: http://192.168.56.13:15672
  - Username: `guest`
  - Password: `guest`

### 4. Manage VMs

```bash
# Check status of all VMs
vagrant status

# SSH into a specific VM
vagrant ssh webserver
vagrant ssh tomcat-tier
vagrant ssh rabbitMQ-tier
vagrant ssh memcached-tier
vagrant ssh DataBase-tier

# Stop all VMs
vagrant halt

# Restart all VMs
vagrant reload

# Destroy all VMs (clean up)
vagrant destroy -f
```

## 🔧 Infrastructure Components

### VM1: Nginx Web Server (`vprofile-web01`)

**Hostname**: `webserver-nginx`  
**IP Address**: `192.168.56.11`  
**OS**: Ubuntu 22.04 LTS  
**Resources**: 1 CPU, 800MB RAM

**Features**:
- Reverse proxy to Tomcat application server
- Self-signed SSL certificate for HTTPS
- HTTP to Tomcat proxy on port 80
- HTTPS to Tomcat proxy on port 443
- Modern SSL/TLS configuration (TLSv1.2, TLSv1.3)

**Configuration Files**:
- Nginx config: `/etc/nginx/sites-available/default`
- SSL certificate: `/etc/nginx/ssl/nginx.crt`
- SSL key: `/etc/nginx/ssl/nginx.key`

---

### VM2: Tomcat Application Server (`vprofile-app01`)

**Hostname**: `tomcat-tier`  
**IP Address**: `192.168.56.12`  
**OS**: Ubuntu 22.04 LTS  
**Resources**: 1 CPU, 4200MB RAM

**Features**:
- Apache Tomcat 9.0.112
- OpenJDK 17 (JRE & JDK)
- Maven for application building
- VProfile v2 web application deployed as ROOT
- Tomcat Manager and Host Manager enabled

**Application Configuration**:
- **Database**: MariaDB at `192.168.56.15:3306`
- **Cache**: Memcached at `192.168.56.14:11211`
- **Message Queue**: RabbitMQ at `192.168.56.13:5672`

**Access Points**:
- Application: http://192.168.56.12:8080
- Manager App: http://192.168.56.12:8080/manager
- Host Manager: http://192.168.56.12:8080/host-manager

**Credentials**:
- Manager GUI: `admin` / `admin`
- Manager Script: `robot` / `admin`

---

### VM3: RabbitMQ Message Queue (`vprofile-rmq01`)

**Hostname**: `rabbitMQ-tier`  
**IP Address**: `192.168.56.13`  
**OS**: CentOS Stream 9  
**Resources**: 1 CPU, 600MB RAM

**Features**:
- RabbitMQ Server with Erlang runtime
- Management plugin enabled
- Guest user configured for remote access
- Firewall configured for AMQP and Management UI

**Ports**:
- **5672**: AMQP protocol (application connections)
- **15672**: Management UI (web interface)

**Credentials**:
- Username: `guest`
- Password: `guest`
- Permissions: Full administrator access

**Connection String**:
```
amqp://guest:guest@192.168.56.13:5672/
```

---

### VM4: Memcached Cache Server (`vprofile-mc01`)

**Hostname**: `memcached-tier`  
**IP Address**: `192.168.56.14`  
**OS**: CentOS Stream 9  
**Resources**: 1 CPU, 900MB RAM

**Features**:
- Memcached daemon listening on all interfaces
- 64MB cache memory
- 1024 maximum connections
- Firewall configured for TCP and UDP

**Ports**:
- **11211**: TCP (primary cache protocol)
- **11111**: UDP (secondary protocol)

**Configuration**:
- Cache Size: 64 MB
- Max Connections: 1024
- Listen Address: 0.0.0.0 (all interfaces)

**Test Connection**:
```bash
telnet 192.168.56.14 11211
```

---

### VM5: MariaDB Database (`vprofile-db01`)

**Hostname**: `DataBase-tier`  
**IP Address**: `192.168.56.15`  
**OS**: CentOS Stream 9  
**Resources**: 1 CPU, 2048MB RAM

**Features**:
- MariaDB Server (MySQL-compatible)
- Pre-configured `accounts` database
- Imported schema and sample data
- Remote access enabled
- Performance tuning applied

**Database Details**:
- **Database Name**: `accounts`
- **Username**: `admin`
- **Password**: `admin123`
- **Port**: `3306`
- **Max Connections**: 200
- **Buffer Pool**: 256MB

**Connection String**:
```bash
mysql -h 192.168.56.15 -u admin -padmin123 accounts
```

**Data Source**:
Database schema and data imported from:
```
~/sourcecodeseniorwr/src/main/resources/db_backup.sql
```

## 🌐 Network Configuration

All VMs are connected via a **private network** using VirtualBox's host-only adapter:

| VM | Hostname | IP Address | Ports |
|----|----------|------------|-------|
| **Web Server** | webserver-nginx | 192.168.56.11 | 80, 443 |
| **App Server** | tomcat-tier | 192.168.56.12 | 8080 |
| **RabbitMQ** | rabbitMQ-tier | 192.168.56.13 | 5672, 15672 |
| **Memcached** | memcached-tier | 192.168.56.14 | 11211, 11111 |
| **Database** | DataBase-tier | 192.168.56.15 | 3306 |

**Network Subnet**: `192.168.56.0/24`

## 📱 Application Details

### VProfile Web Application

The application is a Java-based web application built with:
- **Framework**: Spring MVC
- **Build Tool**: Apache Maven
- **Runtime**: Apache Tomcat 9
- **Java Version**: JDK 17

**Source Code**: https://github.com/abdelrahmanonline4/sourcecodeseniorwr.git

**Application Properties** (`application.properties`):

```properties
# Database Configuration
jdbc.driverClassName=com.mysql.jdbc.Driver
jdbc.url=jdbc:mysql://192.168.56.15:3306/accounts?useUnicode=true&characterEncoding=UTF-8&zeroDateTimeBehavior=convertToNull
jdbc.username=admin
jdbc.password=admin123

# Memcached Configuration
memcached.active.host=192.168.56.14
memcached.active.port=11211
memcached.standBy.host=192.168.56.14
memcached.standBy.port=11211

# RabbitMQ Configuration
rabbitmq.address=192.168.56.13
rabbitmq.port=5672
rabbitmq.username=guest
rabbitmq.password=guest
```

## 🔍 Troubleshooting

### Common Issues

#### VMs Not Starting

```bash
# Check VirtualBox is running
VBoxManage --version

# Check Vagrant status
vagrant status

# Try reloading
vagrant reload
```

#### Network Connectivity Issues

```bash
# SSH into a VM and test connectivity
vagrant ssh tomcat-tier

# Test database connection
ping 192.168.56.15
telnet 192.168.56.15 3306

# Test RabbitMQ connection
telnet 192.168.56.13 5672

# Test Memcached connection
telnet 192.168.56.14 11211
```

#### Application Not Loading

```bash
# SSH into Tomcat server
vagrant ssh tomcat-tier

# Check Tomcat status
sudo systemctl status tomcat

# Check Tomcat logs
sudo tail -f /opt/apache/apache-tomcat-9.0.112/logs/catalina.out

# Restart Tomcat
sudo systemctl restart tomcat
```

#### Database Connection Errors

```bash
# SSH into database server
vagrant ssh DataBase-tier

# Check MariaDB status
sudo systemctl status mariadb

# Test database connection
sudo mysql -u admin -padmin123 accounts

# Check database tables
sudo mysql -u root -e "USE accounts; SHOW TABLES;"
```

### Service Status Commands

```bash
# Nginx
vagrant ssh webserver
sudo systemctl status nginx

# Tomcat
vagrant ssh tomcat-tier
sudo systemctl status tomcat

# RabbitMQ
vagrant ssh rabbitMQ-tier
sudo systemctl status rabbitmq-server
sudo rabbitmqctl status

# Memcached
vagrant ssh memcached-tier
sudo systemctl status memcached

# MariaDB
vagrant ssh DataBase-tier
sudo systemctl status mariadb
```

## 🔒 Security Considerations

> [!WARNING]
> This setup is designed for **development and testing purposes only**. Do not use in production without proper security hardening.

### Current Security Limitations

1. **Default Credentials**: All services use default/weak passwords
2. **Self-Signed SSL**: Nginx uses a self-signed certificate
3. **Open Firewall**: Services are accessible from the host network
4. **No Authentication**: Memcached has no authentication
5. **Guest User**: RabbitMQ guest user has full access

### Production Hardening Recommendations

- [ ] Change all default passwords to strong, unique passwords
- [ ] Use proper SSL/TLS certificates from a trusted CA
- [ ] Implement network segmentation and firewall rules
- [ ] Enable authentication on Memcached
- [ ] Create dedicated RabbitMQ users with limited permissions
- [ ] Enable database SSL connections
- [ ] Implement application-level security (authentication, authorization)
- [ ] Regular security updates and patching
- [ ] Enable audit logging on all services
- [ ] Use secrets management (e.g., HashiCorp Vault)

## 📂 Project Structure

```
vprofile-with-vagrant-and-shell-scripts/
├── Vagrantfile                      # Main Vagrant configuration
├── provisioners/                    # Shell provisioning scripts
│   ├── nginx_setup.sh              # Nginx web server setup
│   ├── tomcat_setup.sh             # Tomcat application server setup
│   ├── rabbitmq_setup.sh           # RabbitMQ message queue setup
│   ├── memcached_setup.sh          # Memcached cache server setup
│   └── mysql_setup.sh              # MariaDB database setup
├── .vagrant/                        # Vagrant metadata (auto-generated)
└── README.md                        # This file
```

## 🛠️ Customization

### Modify VM Resources

Edit the `Vagrantfile` to adjust CPU and memory:

```ruby
web.vm.provider "virtualbox" do |vb|
  vb.cpus = 2        # Change CPU count
  vb.memory = 1024   # Change RAM in MB
end
```

### Change IP Addresses

Update the private network IPs in `Vagrantfile`:

```ruby
web.vm.network "private_network", ip: '192.168.56.11'
```

**Important**: If you change IPs, also update:
- Application properties in `tomcat_setup.sh`
- Nginx proxy configuration in `nginx_setup.sh`

### Add More VMs

Add new VM definitions in the `Vagrantfile`:

```ruby
config.vm.define "new-vm" do |vm|
  vm.vm.box = 'generic/ubuntu2204'
  vm.vm.network "private_network", ip: '192.168.56.20'
  vm.vm.hostname = "new-vm"
  vm.vm.provider "virtualbox" do |vb|
    vb.name = "vprofile-new01"
    vb.cpus = 1
    vb.memory = 1024
  end
  vm.vm.provision "shell", path: "provisioners/new_setup.sh"
end
```

## 🤝 Contributing

Contributions are welcome! Here's how you can help:

1. **Fork** the repository
2. **Create** a feature branch (`git checkout -b feature/improvement`)
3. **Commit** your changes (`git commit -am 'Add new feature'`)
4. **Push** to the branch (`git push origin feature/improvement`)
5. **Create** a Pull Request

### Areas for Improvement

- Add monitoring and logging (Prometheus, Grafana, ELK)
- Implement CI/CD pipeline integration
- Add automated testing scripts
- Create Ansible playbooks as alternative to shell scripts
- Add Docker/Kubernetes deployment option
- Implement high availability configurations
- Add backup and restore scripts

## 📝 License

This project is provided as-is for educational and development purposes.

## 📧 Support

For issues and questions:
- Check the [Troubleshooting](#troubleshooting) section
- Review Vagrant logs: `vagrant up --debug`
- Check individual VM logs via SSH
- Open an issue in the repository

## 🙏 Acknowledgments

- **VProfile Application**: Based on the VProfile project
- **Vagrant**: HashiCorp for the excellent provisioning tool
- **VirtualBox**: Oracle for the virtualization platform
- **Open Source Community**: For all the amazing tools used in this stack

---

**Built with ❤️ for DevOps Learning and Practice**
