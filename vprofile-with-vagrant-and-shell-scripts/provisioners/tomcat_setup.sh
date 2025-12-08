#!/bin/bash
# Complete Tomcat Setup Script for Ubuntu/Debian
# Save this as: tomcat_setup.sh in your vagrant project directory

# Switch to root user environment
sudo -i bash << 'SCRIPT_END'

set -e

echo "=========================================="
echo "=== Provisioning Tomcat Server: $(hostname) ==="
echo "=========================================="

if [ -f /etc/os-release ]; then
    . /etc/os-release
fi

###########################################################################
# UBUNTU / DEBIAN
###########################################################################
if [[ "$ID" = "ubuntu" || "$ID" = "debian" ]]; then

    echo "Step 1: Installing required packages..."
    apt update
    apt install -y curl wget tree vim htop tmux git net-tools fontconfig \
        openjdk-17-jre openjdk-17-jdk maven

    echo "Step 2: Creating tomcat user..."
    useradd -m -U -d /usr/local/tomcat -s /bin/false tomcat || true

    echo "Step 3: Downloading Apache Tomcat 9.0.112..."
    mkdir -p /opt/apache
    cd /opt/apache
    
    # Remove old download if exists
    rm -f apache-tomcat-9.0.112.tar.gz
    
    wget -q https://dlcdn.apache.org/tomcat/tomcat-9/v9.0.112/bin/apache-tomcat-9.0.112.tar.gz
    tar xzf apache-tomcat-9.0.112.tar.gz

    # Export CATALINA_HOME
    export CATALINA_HOME=/opt/apache/apache-tomcat-9.0.112
    export TOMCAT_DIR=$CATALINA_HOME
    
    echo "CATALINA_HOME set to: $CATALINA_HOME"

    echo "Step 4: Setting Tomcat permissions..."
    chown -R tomcat:tomcat $CATALINA_HOME
    chmod +x $CATALINA_HOME/bin/*.sh

    echo "Step 5: Configuring tomcat-users.xml..."
    cat <<'EOF' > "$CATALINA_HOME/conf/tomcat-users.xml"
<?xml version="1.0" encoding="UTF-8"?>
<!--
  Licensed to the Apache Software Foundation (ASF) under one or more
  contributor license agreements.  See the NOTICE file distributed with
  this work for additional information regarding copyright ownership.
  The ASF licenses this file to You under the Apache License, Version 2.0
  (the "License"); you may not use this file except in compliance with
  the License.  You may obtain a copy of the License at
      http://www.apache.org/licenses/LICENSE-2.0
  Unless required by applicable law or agreed to in writing, software
  distributed under the License is distributed on an "AS IS" BASIS,
  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
  See the License for the specific language governing permissions and
  limitations under the License.
-->
<tomcat-users xmlns="http://tomcat.apache.org/xml"
              xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
              xsi:schemaLocation="http://tomcat.apache.org/xml tomcat-users.xsd"
              version="1.0">
<!--
  By default, no user is included in the "manager-gui" role required
  to operate the "/manager/html" web application.  If you wish to use this app,
  you must define such a user - the username and password are arbitrary.
  Built-in Tomcat manager roles:
    - manager-gui    - allows access to the HTML GUI and the status pages
    - manager-script - allows access to the HTTP API and the status pages
    - manager-jmx    - allows access to the JMX proxy and the status pages
    - manager-status - allows access to the status pages only
  The users below are wrapped in a comment and are therefore ignored. If you
  wish to configure one or more of these users for use with the manager web
  application, do not forget to remove the <!.. ..> that surrounds them. You
  will also need to set the passwords to something appropriate.
-->
  <user username="admin" password="admin" roles="manager-gui"/>
  <user username="robot" password="admin" roles="manager-script"/>
<!--
  The sample user and role entries below are intended for use with the
  examples web application. They are wrapped in a comment and thus are ignored
  when reading this file. If you wish to configure these users for use with the
  examples web application, do not forget to remove the <!.. ..> that surrounds
  them. You will also need to set the passwords to something appropriate.
-->
<!--
  <role rolename="tomcat"/>
  <role rolename="role1"/>
  <user username="tomcat" password="<must-be-changed>" roles="tomcat"/>
  <user username="both" password="<must-be-changed>" roles="tomcat,role1"/>
  <user username="role1" password="<must-be-changed>" roles="role1"/>
-->
</tomcat-users>
EOF

    echo "Step 6: Removing Valve restrictions for manager apps..."
    sed -i '/<Valve/,/\/>/d' $CATALINA_HOME/webapps/manager/META-INF/context.xml
    sed -i '/<Valve/,/\/>/d' $CATALINA_HOME/webapps/host-manager/META-INF/context.xml

    echo "Step 7: Cloning application repository..."
    cd /tmp
    rm -rf sourcecodeseniorwr
    git clone https://github.com/abdelrahmanonline4/sourcecodeseniorwr.git

    echo "Step 8: Configuring application.properties BEFORE building..."
    cat <<'EOF' > /tmp/sourcecodeseniorwr/src/main/resources/application.properties
#JDBC Configutation for Database Connection
jdbc.driverClassName=com.mysql.jdbc.Driver
jdbc.url=jdbc:mysql://192.168.56.15:3306/accounts?useUnicode=true&characterEncoding=UTF-8&zeroDateTimeBehavior=convertToNull
jdbc.username=admin
jdbc.password=admin123

#Memcached Configuration For Active and StandBy Host
#For Active Host
memcached.active.host=192.168.56.14
memcached.active.port=11211
#For StandBy Host
memcached.standBy.host=192.168.56.14
memcached.standBy.port=11211

#RabbitMq Configuration
rabbitmq.address=192.168.56.13
rabbitmq.port=5672
rabbitmq.username=guest
rabbitmq.password=guest

#Elasticesearch Configuration
elasticsearch.host=vprosearch01
elasticsearch.port=9300
elasticsearch.cluster=vprofile
elasticsearch.node=vprofilenode
EOF

    echo "Step 9: Building application with Maven..."
    cd /tmp/sourcecodeseniorwr
    mvn clean install -DskipTests

    echo "Step 10: Deploying application WAR file..."
    # Remove default Tomcat webapps
    rm -rf $CATALINA_HOME/webapps/*
    
    # Deploy our application as ROOT
    cp target/vprofile-v2.war $CATALINA_HOME/webapps/ROOT.war
    chown -R tomcat:tomcat $CATALINA_HOME/webapps/

    echo "Step 11: Creating Tomcat systemd service..."
    cat <<EOF > /etc/systemd/system/tomcat.service
[Unit]
Description=Apache Tomcat Application Server
After=network.target

[Service]
User=tomcat
Group=tomcat
Environment=JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
Environment=CATALINA_HOME=$CATALINA_HOME
Environment=CATALINA_BASE=$CATALINA_HOME
ExecStart=$CATALINA_HOME/bin/catalina.sh run
ExecStop=$CATALINA_HOME/bin/shutdown.sh
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

    echo "Step 12: Starting Tomcat service..."
    systemctl daemon-reload
    systemctl enable tomcat
    systemctl start tomcat
    
    # Wait for Tomcat to start
    sleep 10
    systemctl status tomcat --no-pager

###########################################################################
# CENTOS / FEDORA
###########################################################################
elif [[ "$ID" = "centos" || "$ID" = "fedora" ]]; then

    echo "Step 1: Installing required packages..."
    dnf update -y
    dnf install -y curl wget vim htop tmux git net-tools \
        java-17-openjdk java-17-openjdk-devel maven firewalld

    echo "Step 2: Downloading Apache Tomcat 9.0.112..."
    cd /tmp
    rm -f apache-tomcat-9.0.112.tar.gz
    wget -q https://dlcdn.apache.org/tomcat/tomcat-9/v9.0.112/bin/apache-tomcat-9.0.112.tar.gz
    tar xzf apache-tomcat-9.0.112.tar.gz

    echo "Step 3: Creating tomcat user..."
    useradd --home-dir /usr/local/tomcat --shell /sbin/nologin tomcat || true

    echo "Step 4: Installing Tomcat..."
    mkdir -p /usr/local/tomcat
    cp -r /tmp/apache-tomcat-9.0.112/* /usr/local/tomcat/
    chown -R tomcat:tomcat /usr/local/tomcat
    chmod +x /usr/local/tomcat/bin/*.sh

    # Export CATALINA_HOME
    export CATALINA_HOME=/usr/local/tomcat
    export TOMCAT_DIR=$CATALINA_HOME
    
    echo "CATALINA_HOME set to: $CATALINA_HOME"

    echo "Step 5: Configuring tomcat-users.xml..."
    cat <<'EOF' > "$CATALINA_HOME/conf/tomcat-users.xml"
<?xml version="1.0" encoding="UTF-8"?>
<!--
  Licensed to the Apache Software Foundation (ASF) under one or more
  contributor license agreements.  See the NOTICE file distributed with
  this work for additional information regarding copyright ownership.
  The ASF licenses this file to You under the Apache License, Version 2.0
  (the "License"); you may not use this file except in compliance with
  the License.  You may obtain a copy of the License at
      http://www.apache.org/licenses/LICENSE-2.0
  Unless required by applicable law or agreed to in writing, software
  distributed under the License is distributed on an "AS IS" BASIS,
  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
  See the License for the specific language governing permissions and
  limitations under the License.
-->
<tomcat-users xmlns="http://tomcat.apache.org/xml"
              xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
              xsi:schemaLocation="http://tomcat.apache.org/xml tomcat-users.xsd"
              version="1.0">
<!--
  By default, no user is included in the "manager-gui" role required
  to operate the "/manager/html" web application.  If you wish to use this app,
  you must define such a user - the username and password are arbitrary.
  Built-in Tomcat manager roles:
    - manager-gui    - allows access to the HTML GUI and the status pages
    - manager-script - allows access to the HTTP API and the status pages
    - manager-jmx    - allows access to the JMX proxy and the status pages
    - manager-status - allows access to the status pages only
  The users below are wrapped in a comment and are therefore ignored. If you
  wish to configure one or more of these users for use with the manager web
  application, do not forget to remove the <!.. ..> that surrounds them. You
  will also need to set the passwords to something appropriate.
-->
  <user username="admin" password="admin" roles="manager-gui"/>
  <user username="robot" password="admin" roles="manager-script"/>
<!--
  The sample user and role entries below are intended for use with the
  examples web application. They are wrapped in a comment and thus are ignored
  when reading this file. If you wish to configure these users for use with the
  examples web application, do not forget to remove the <!.. ..> that surrounds
  them. You will also need to set the passwords to something appropriate.
-->
<!--
  <role rolename="tomcat"/>
  <role rolename="role1"/>
  <user username="tomcat" password="<must-be-changed>" roles="tomcat"/>
  <user username="both" password="<must-be-changed>" roles="tomcat,role1"/>
  <user username="role1" password="<must-be-changed>" roles="role1"/>
-->
</tomcat-users>
EOF

    echo "Step 6: Removing Valve restrictions for manager apps..."
    sed -i '/<Valve/,/\/>/d' $CATALINA_HOME/webapps/manager/META-INF/context.xml
    sed -i '/<Valve/,/\/>/d' $CATALINA_HOME/webapps/host-manager/META-INF/context.xml

    echo "Step 7: Cloning application repository..."
    cd /tmp
    rm -rf sourcecodeseniorwr
    git clone https://github.com/abdelrahmanonline4/sourcecodeseniorwr.git

    echo "Step 8: Configuring application.properties BEFORE building..."
    cat <<'EOF' > /tmp/sourcecodeseniorwr/src/main/resources/application.properties
#JDBC Configutation for Database Connection
jdbc.driverClassName=com.mysql.jdbc.Driver
jdbc.url=jdbc:mysql://192.168.56.15:3306/accounts?useUnicode=true&characterEncoding=UTF-8&zeroDateTimeBehavior=convertToNull
jdbc.username=admin
jdbc.password=admin123

#Memcached Configuration For Active and StandBy Host
#For Active Host
memcached.active.host=192.168.56.14
memcached.active.port=11211
#For StandBy Host
memcached.standBy.host=192.168.56.14
memcached.standBy.port=11211

#RabbitMq Configuration
rabbitmq.address=192.168.56.13
rabbitmq.port=5672
rabbitmq.username=guest
rabbitmq.password=guest

#Elasticesearch Configuration
elasticsearch.host=vprosearch01
elasticsearch.port=9300
elasticsearch.cluster=vprofile
elasticsearch.node=vprofilenode
EOF

    echo "Step 9: Building application with Maven..."
    cd /tmp/sourcecodeseniorwr
    mvn clean install -DskipTests

    echo "Step 10: Deploying application WAR file..."
    # Remove default Tomcat webapps
    rm -rf $CATALINA_HOME/webapps/*
    
    # Deploy our application as ROOT
    cp target/vprofile-v2.war $CATALINA_HOME/webapps/ROOT.war
    chown -R tomcat:tomcat $CATALINA_HOME/webapps/

    echo "Step 11: Creating Tomcat systemd service..."
    cat <<EOF > /etc/systemd/system/tomcat.service
[Unit]
Description=Apache Tomcat Application Server
After=network.target

[Service]
User=tomcat
Group=tomcat
WorkingDirectory=$CATALINA_HOME
Environment=JAVA_HOME=/usr/lib/jvm/jre
Environment=CATALINA_HOME=$CATALINA_HOME
Environment=CATALINA_BASE=$CATALINA_HOME
ExecStart=$CATALINA_HOME/bin/catalina.sh run
ExecStop=$CATALINA_HOME/bin/shutdown.sh
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

    echo "Step 12: Starting Tomcat service..."
    systemctl daemon-reload
    systemctl enable tomcat
    systemctl start tomcat

    echo "Step 13: Configuring firewall..."
    systemctl enable --now firewalld
    firewall-cmd --zone=public --add-port=8080/tcp --permanent
    firewall-cmd --reload
    
    # Wait for Tomcat to start
    sleep 10
    systemctl status tomcat --no-pager

fi

# Get IP address
APP_IP=$(hostname -I | awk '{print $2}')

echo ""
echo "=========================================="
echo "Tomcat Setup Completed Successfully!"
echo "=========================================="
echo "CATALINA_HOME: $CATALINA_HOME"
echo "Application URL: http://$APP_IP:8080"
echo "Application URL: http://192.168.56.12:8080"
echo ""
echo "Manager App: http://192.168.56.12:8080/manager"
echo "  Username: admin"
echo "  Password: admin"
echo ""
echo "Manager Script Access:"
echo "  Username: robot"
echo "  Password: admin"
echo ""
echo "Backend Services Connected:"
echo "  Database: 192.168.56.15:3306 (accounts)"
echo "  Memcached: 192.168.56.14:11211"
echo "  RabbitMQ: 192.168.56.13:5672"
echo "=========================================="

SCRIPT_END
