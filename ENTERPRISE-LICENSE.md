# Enterprise License Configuration

This document explains how to configure enterprise licenses for Consul and Nomad.

## License Application Methods

### Method 1: Environment Variables (Recommended for Testing)

Set environment variables before starting the services:

```bash
export CONSUL_LICENSE="<your-consul-license-key>"
export NOMAD_LICENSE="<your-nomad-license-key>"
```

### Method 2: Configuration File

#### Consul License in Configuration

Add to your Consul configuration file (e.g., `/etc/consul.d/consul.hcl`):

```hcl
license_path = "/etc/consul.d/consul.hclic"
```

Then create the license file:

```bash
echo "<your-consul-license-key>" | sudo tee /etc/consul.d/consul.hclic
sudo chmod 640 /etc/consul.d/consul.hclic
```

#### Nomad License in Configuration

Add to your Nomad configuration file (e.g., `/etc/nomad.d/nomad.hcl`):

```hcl
license_path = "/etc/nomad.d/nomad.hclic"
```

Then create the license file:

```bash
echo "<your-nomad-license-key>" | sudo tee /etc/nomad.d/nomad.hclic
sudo chmod 640 /etc/nomad.d/nomad.hclic
```

### Method 3: API/CLI (After Cluster is Running)

#### Consul License via CLI

```bash
consul license put "<your-consul-license-key>"
```

Or from a file:

```bash
consul license put @consul.hclic
```

#### Nomad License via CLI

```bash
nomad license put "<your-nomad-license-key>"
```

Or from a file:

```bash
nomad license put @nomad.hclic
```

## Verifying License Status

### Consul

```bash
consul license get
```

### Nomad

```bash
nomad license get
```

## Automating License Application

### Using Terraform

You can automate license application using Terraform after the cluster is deployed:

```hcl
# Apply Consul license
resource "null_resource" "consul_license" {
  provisioner "local-exec" {
    command = "consul license put ${var.consul_license}"
    environment = {
      CONSUL_HTTP_ADDR = "http://${aws_instance.server[0].public_ip}:8500"
      CONSUL_HTTP_TOKEN = var.consul_bootstrap_token
    }
  }
  
  depends_on = [aws_instance.server]
}

# Apply Nomad license
resource "null_resource" "nomad_license" {
  provisioner "local-exec" {
    command = "nomad license put ${var.nomad_license}"
    environment = {
      NOMAD_ADDR = "http://${aws_instance.server[0].public_ip}:4646"
      NOMAD_TOKEN = var.nomad_bootstrap_token
    }
  }
  
  depends_on = [aws_instance.server]
}
```

### Using User Data Scripts

You can modify the user-data scripts to apply licenses automatically:

Add to `shared/data-scripts/user-data-server.sh` after the services start:

```bash
# Apply Consul License
if [ -n "$CONSUL_LICENSE" ]; then
  consul license put "$CONSUL_LICENSE"
fi

# Apply Nomad License
if [ -n "$NOMAD_LICENSE" ]; then
  nomad license put "$NOMAD_LICENSE"
fi
```

Then pass the licenses as environment variables in your Terraform configuration.

## Trial License

Enterprise binaries include a 6-hour trial license that allows you to:
- Evaluate enterprise features
- Test your deployment
- Verify compatibility

After 6 hours, you must apply a valid license to continue using enterprise features.

## Getting a License

- **Evaluation**: Contact HashiCorp Sales for an evaluation license
- **Purchase**: Visit https://www.hashicorp.com/contact-sales
- **Existing Customers**: Use your existing enterprise license keys

## Important Notes

1. **License Storage**: Store licenses securely (e.g., AWS Secrets Manager, HashiCorp Vault)
2. **License Rotation**: Plan for license renewal before expiration
3. **Monitoring**: Set up alerts for license expiration
4. **Backup**: Keep backup copies of your license keys in a secure location

## Troubleshooting

### License Not Applied

Check the service logs:

```bash
# Consul logs
sudo journalctl -u consul -f

# Nomad logs
sudo journalctl -u nomad -f
```

### License Expired

Apply a new license using any of the methods above. The service will continue running but enterprise features will be disabled until a valid license is applied.

### License Validation Failed

Ensure:
- The license string is complete and unmodified
- The license is valid for your product (Consul or Nomad)
- The license hasn't expired
- You're using the correct license for your deployment (e.g., not using a Consul license for Nomad)