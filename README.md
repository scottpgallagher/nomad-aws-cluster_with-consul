# Set up a Nomad cluster on the major cloud platforms

This repo is a companion to the [Cluster Setup](https://developer.hashicorp.com/nomad/tutorials/cluster-setup) collection of tutorials, containing configuration files to create a Nomad cluster with ACLs enabled on AWS, GCP, and Azure.

## Enterprise Version

**This repository has been modified to use HashiCorp Enterprise versions of Consul and Nomad.**

### What's Changed

- **Consul Enterprise**: Installed instead of Consul OSS
- **Nomad Enterprise**: Installed instead of Nomad OSS
- **Vault**: Remains OSS version (can be changed to Enterprise if needed)

### Enterprise Features

The enterprise versions provide additional features including:

**Consul Enterprise:**
- Automated Backups
- Automated Upgrades
- Enhanced Read Scalability
- Redundancy Zones
- Advanced Federation
- Network Segments
- Namespaces
- SSO/OIDC
- Audit Logging

**Nomad Enterprise:**
- Automated Upgrades
- Enhanced Read Scalability
- Redundancy Zones
- Namespaces
- Resource Quotas
- Sentinel Policies
- Audit Logging
- Multi-region Federation

### License Requirements

⚠️ **IMPORTANT**: Enterprise versions require valid licenses to use beyond the trial period.

- **Trial Period**: Enterprise binaries include a 6-hour trial license for evaluation
- **Production Use**: You must provide a valid enterprise license
- **License Application**: Licenses can be applied via:
  - Environment variable: `CONSUL_LICENSE` / `NOMAD_LICENSE`
  - Configuration file: `license_path` parameter
  - API/CLI: `consul license put` / `nomad license put`

To obtain enterprise licenses:
- Contact HashiCorp Sales: https://www.hashicorp.com/contact-sales
- Or use your existing enterprise license if you have one

### Switching to OSS Versions

If you want to use the open-source versions instead:

1. Edit `shared/scripts/setup.sh`
2. Change the following variables:
   ```bash
   CONSULENTERPRISE=false
   NOMADENTERPRISE=false
   ```
3. Rebuild your Packer images

### Configuration Files

The configuration files in `shared/config/` work with both OSS and Enterprise versions. Enterprise-specific features (like namespaces, quotas, etc.) can be configured after deployment if needed.