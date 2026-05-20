#!/bin/bash

set -e

# Disable interactive apt prompts
export DEBIAN_FRONTEND=noninteractive

cd /ops

CONFIGDIR=/ops/shared/config

CONSULVERSION=1.18.2
CONSULENTERPRISE=true
VAULTVERSION=1.17.0
NOMADVERSION=1.8.1
NOMADENTERPRISE=true
CONSULTEMPLATEVERSION=0.39.0

CONSULTEMPLATECONFIGDIR=/etc/consul-template.d
CONSULTEMPLATEDIR=/opt/consul-template

# Dependencies
case $CLOUD_ENV in
  aws)
    sudo apt-get install -y software-properties-common
    ;;

  gce)
    sudo apt-get update && sudo apt-get install -y software-properties-common
    ;;

  azure)
    sudo apt-get install -y software-properties-common
    ;;

  *)
    exit "CLOUD_ENV not set to one of aws, gce, or azure - exiting."
    ;;
esac

sudo add-apt-repository universe && sudo apt-get update
sudo apt-get install -y unzip tree redis-tools jq curl tmux
sudo apt-get clean


# Disable the firewall

sudo ufw disable || echo "ufw not installed"

# Consul Template 

## Configure
sudo mkdir -p $CONSULTEMPLATECONFIGDIR
sudo chmod 755 $CONSULTEMPLATECONFIGDIR
sudo mkdir -p $CONSULTEMPLATEDIR
sudo chmod 755 $CONSULTEMPLATEDIR


# Docker
distro=$(lsb_release -si | tr '[:upper:]' '[:lower:]')
sudo apt-get install -y apt-transport-https ca-certificates gnupg2 
curl -fsSL https://download.docker.com/linux/debian/gpg | sudo apt-key add -
sudo add-apt-repository "deb [arch=amd64] https://download.docker.com/linux/${distro} $(lsb_release -cs) stable"
sudo apt-get update
sudo apt-get install -y docker-ce

# Java
sudo add-apt-repository -y ppa:openjdk-r/ppa
sudo apt-get update 
sudo apt-get install -y openjdk-8-jdk
JAVA_HOME=$(readlink -f /usr/bin/java | sed "s:bin/java::")


# Download and Install HashiCorp Enterprise Binaries
cd /tmp

# Install Consul (Enterprise or OSS)
if [ "$CONSULENTERPRISE" = true ]; then
	echo "Installing Consul Enterprise ${CONSULVERSION}"
	wget https://releases.hashicorp.com/consul/${CONSULVERSION}+ent/consul_${CONSULVERSION}+ent_linux_amd64.zip
	unzip consul_${CONSULVERSION}+ent_linux_amd64.zip
else
	echo "Installing Consul OSS ${CONSULVERSION}"
	wget https://releases.hashicorp.com/consul/${CONSULVERSION}/consul_${CONSULVERSION}_linux_amd64.zip
	unzip consul_${CONSULVERSION}_linux_amd64.zip
fi
sudo mv consul /usr/bin/
sudo chmod +x /usr/bin/consul
rm -f consul_*.zip

# Install Vault (OSS)
echo "Installing Vault ${VAULTVERSION}"
wget https://releases.hashicorp.com/vault/${VAULTVERSION}/vault_${VAULTVERSION}_linux_amd64.zip
unzip vault_${VAULTVERSION}_linux_amd64.zip
sudo mv vault /usr/bin/
sudo chmod +x /usr/bin/vault
rm -f vault_*.zip

# Install Nomad (Enterprise or OSS)
if [ "$NOMADENTERPRISE" = true ]; then
	echo "Installing Nomad Enterprise ${NOMADVERSION}"
	wget https://releases.hashicorp.com/nomad/${NOMADVERSION}+ent/nomad_${NOMADVERSION}+ent_linux_amd64.zip
	unzip nomad_${NOMADVERSION}+ent_linux_amd64.zip
else
	echo "Installing Nomad OSS ${NOMADVERSION}"
	wget https://releases.hashicorp.com/nomad/${NOMADVERSION}/nomad_${NOMADVERSION}_linux_amd64.zip
	unzip nomad_${NOMADVERSION}_linux_amd64.zip
fi
sudo mv nomad /usr/bin/
sudo chmod +x /usr/bin/nomad
rm -f nomad_*.zip

# Install Consul Template
echo "Installing Consul Template ${CONSULTEMPLATEVERSION}"
wget https://releases.hashicorp.com/consul-template/${CONSULTEMPLATEVERSION}/consul-template_${CONSULTEMPLATEVERSION}_linux_amd64.zip
unzip consul-template_${CONSULTEMPLATEVERSION}_linux_amd64.zip
sudo mv consul-template /usr/bin/
sudo chmod +x /usr/bin/consul-template
rm -f consul-template_*.zip

# Create systemd service files for Consul, Vault, and Nomad
# Consul service
sudo tee /etc/systemd/system/consul.service > /dev/null <<EOF
[Unit]
Description="HashiCorp Consul - A service mesh solution"
Documentation=https://www.consul.io/
Requires=network-online.target
After=network-online.target
ConditionFileNotEmpty=/etc/consul.d/consul.hcl

[Service]
Type=notify
User=root
Group=root
ExecStart=/usr/bin/consul agent -config-dir=/etc/consul.d/
ExecReload=/bin/kill --signal HUP \$MAINPID
KillMode=process
KillSignal=SIGTERM
Restart=on-failure
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
EOF

# Vault service
sudo tee /etc/systemd/system/vault.service > /dev/null <<EOF
[Unit]
Description="HashiCorp Vault - A tool for managing secrets"
Documentation=https://www.vaultproject.io/docs/
Requires=network-online.target
After=network-online.target
ConditionFileNotEmpty=/etc/vault.d/vault.hcl

[Service]
Type=notify
User=root
Group=root
ProtectSystem=full
ProtectHome=read-only
PrivateTmp=yes
PrivateDevices=yes
SecureBits=keep-caps
AmbientCapabilities=CAP_IPC_LOCK
CapabilityBoundingSet=CAP_SYSLOG CAP_IPC_LOCK
NoNewPrivileges=yes
ExecStart=/usr/bin/vault server -config=/etc/vault.d/vault.hcl
ExecReload=/bin/kill --signal HUP \$MAINPID
KillMode=process
KillSignal=SIGINT
Restart=on-failure
RestartSec=5
TimeoutStopSec=30
LimitNOFILE=65536
LimitMEMLOCK=infinity

[Install]
WantedBy=multi-user.target
EOF

# Nomad service
sudo tee /etc/systemd/system/nomad.service > /dev/null <<EOF
[Unit]
Description=Nomad
Documentation=https://www.nomadproject.io/docs/
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=root
Group=root
ExecReload=/bin/kill -HUP \$MAINPID
ExecStart=/usr/bin/nomad agent -config /etc/nomad.d
KillMode=process
KillSignal=SIGINT
LimitNOFILE=infinity
LimitNPROC=infinity
Restart=on-failure
RestartSec=2
TasksMax=infinity

[Install]
WantedBy=multi-user.target
EOF

# Create config directories
sudo mkdir -p /etc/consul.d
sudo mkdir -p /etc/vault.d
sudo mkdir -p /etc/nomad.d

# Reload systemd
sudo systemctl daemon-reload

cd /ops
