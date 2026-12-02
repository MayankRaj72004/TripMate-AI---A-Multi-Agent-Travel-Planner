# Terraform: AWS infrastructure

This directory provisions a small AWS network with two EC2 instances:

- `app`: runs the Dockerized FastAPI/TripMate application.
- `nagios`: runs Nagios Core and checks the app's `/health` endpoint.

It also creates a VPC, public subnet, internet gateway, route table, security groups, and a stable Elastic IP for the app server.

## Files

- `versions.tf`: Terraform and AWS provider version constraints.
- `provider.tf`: AWS provider configuration; credentials come from the AWS CLI/profile.
- `variables.tf`: region, EC2 key pair, administrator CIDR and instance sizes.
- `network.tf`: VPC, subnet, internet gateway and public route.
- `security.tf`: SSH, application and Nagios firewall rules.
- `compute.tf`: Ubuntu EC2 instances and the app Elastic IP.
- `outputs.tf`: public URLs/IPs and the Render `/32` allow-list value.
- `terraform.tfvars.example`: sample values; copy it to `terraform.tfvars` and edit it.

## Run

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars before continuing.
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

The `key_name` must already exist in EC2 > Key Pairs in the selected region. `admin_cidr` must be your current public IP followed by `/32`; do not use `0.0.0.0/0` for SSH.

After apply:

```bash
terraform output
terraform output -raw app_public_ip
terraform output -raw nagios_public_ip
terraform output -raw render_postgres_allowlist_cidr
```

When finished with the classroom deployment:

```bash
terraform destroy
```

Terraform's local state file can contain infrastructure metadata. Do not commit `.tfstate` files or real `terraform.tfvars` files.
