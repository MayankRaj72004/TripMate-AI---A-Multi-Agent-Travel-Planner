# TripMate AI: AWS + Terraform + Ansible + Nagios

This folder adds infrastructure automation without moving or rewriting your existing application. The deployment targets the repository layout that currently exists:

- `Backend/app.py`: FastAPI entry point.
- `Backend/backend.py`: LangGraph agents and the PostgreSQL checkpointer.
- `Backend/tools/`: Tavily and flight integrations.
- `Frontend/templates` and `Frontend/static`: the HTML/CSS/JavaScript frontend currently served by FastAPI.

The existing FastAPI application serves the frontend from the same process. Therefore the starter deployment builds one Docker image and exposes port `8000`; it does not assume that there is a React `package.json` or a separate frontend build step.

## Target architecture

```text
                         Terraform
             creates VPC, public subnet, routes,
             security groups, EC2 instances, EIP
                            |
             +--------------+----------------+
             |                               |
       App EC2 (t3.small)                Nagios EC2 (t3.micro)
       Docker + FastAPI                  Nagios Core + Apache
       port 8000                         port 80 (admin IP only)
             |                               |
             | <----- checks /health --------+
             |
       LangGraph agents
        /    |     \
    Groq   Tavily  AviationStack
             |
             +---- TLS / external URL ---- Render PostgreSQL

        Ansible connects to both EC2 instances over SSH,
        installs software, deploys the app, and configures checks.
```

## Responsibilities of each tool

| Tool | Responsibility in TripMate |
|---|---|
| Terraform | Creates the AWS network, security groups, two EC2 instances, and the app's Elastic IP. |
| Docker | Packages the FastAPI backend and the existing static frontend into one reproducible container image. |
| Ansible | Installs Docker/Nagios, clones the repository, injects environment variables, starts the app, and writes Nagios checks. |
| Nagios | Monitors whether the app host responds to ping, whether TCP port 8000 is reachable, and whether `/health` responds. |
| Render PostgreSQL | Remains your existing managed database; it is not recreated or migrated by Terraform. |

## 0. Put the files in the repository

Extract/copy the bundle's root-level `Dockerfile`, `compose.yaml`, `.dockerignore`, and `Backend/.env.example` into the root of your existing TripMate repository. Copy the bundle's `DevOps/` folder into the same repository root.

The final layout should look like:

```text
TripMate-AI---A-Multi-Agent-Travel-Planner/
├── Backend/
│   ├── app.py
│   ├── backend.py
│   ├── requirements.txt
│   ├── tools/
│   └── .env.example             # sample only; do not put real secrets here
├── Frontend/
│   ├── static/
│   └── templates/
├── DevOps/
│   ├── terraform/aws/
│   └── ansible/
├── Dockerfile
├── compose.yaml
├── .dockerignore
└── .gitignore
```

Do not replace your existing `Backend/` or `Frontend/` directories with the sample directories in this bundle; the bundle only includes `Backend/.env.example` as an optional sample.

## 1. Prerequisites

You need:

- An AWS account and an IAM identity allowed to create VPC, subnet, internet gateway, route table, security groups, EC2 instances and Elastic IPs.
- AWS CLI and Terraform installed on the machine running Terraform.
- An EC2 key pair imported into the **same AWS region** selected in Terraform.
- Ubuntu 24.04 in WSL2 or a Linux VM to run Ansible. Ansible's control node is not natively supported on Windows.
- Your existing Render PostgreSQL database and its **External Database URL**.
- Groq, Tavily and AviationStack API keys.

Configure AWS CLI using an IAM access key/profile (never place AWS keys in `.tf` files):

```bash
aws configure
aws sts get-caller-identity
```

### Create an SSH key pair

From Windows PowerShell, one option is:

```powershell
ssh-keygen -t ed25519 -f "$env:USERPROFILE\.ssh\tripmate-aws"
```

Import the contents of `tripmate-aws.pub` into EC2 > Key Pairs in `ap-south-1`, with the key name `tripmate-aws`. Copy the private key to your WSL/Linux Ansible controller and protect it:

```bash
mkdir -p ~/.ssh
cp /mnt/c/Users/<WINDOWS_USER>/.ssh/tripmate-aws ~/.ssh/tripmate-aws
chmod 600 ~/.ssh/tripmate-aws
```

Do not upload or commit the private key.

## 2. Provision AWS using Terraform

Open a terminal in `DevOps/terraform/aws`:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

- `aws_region`: keep `ap-south-1` if that is where you want to deploy.
- `key_name`: exact imported EC2 key pair name.
- `admin_cidr`: your public IP followed by `/32` (for example `198.51.100.25/32`). This restricts SSH and the Nagios dashboard to your IP.
- Instance sizes: `t3.small` for the Python/Docker app and `t3.micro` for the monitoring host are starter choices. Increase memory if Docker image builds run out of memory.

Run:

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

Review the plan before typing `yes`. It creates billable AWS resources.

Get the addresses:

```bash
terraform output
terraform output -raw app_public_ip
terraform output -raw nagios_public_ip
terraform output -raw render_postgres_allowlist_cidr
```

Keep the app Elastic IP output. It stays stable while attached and is the outbound public IP that Render will see for database connections from this EC2 instance.

## 3. Allow the AWS app to connect to Render PostgreSQL

Do **not** create another database in AWS for this setup. Your Render PostgreSQL database remains the system of record.

1. Open Render Dashboard and select your existing PostgreSQL database.
2. Open its Info/Networking or Access Control section.
3. Add the Terraform output `render_postgres_allowlist_cidr`, which looks like `x.x.x.x/32`, to the external IP allow list.
4. Preserve any other IP entries you still need for local development. Do not accidentally remove them.
5. Copy the database's **External Database URL**, not its Render internal URL.

The EC2 instance is outside Render, so it must use the external URL. External Render PostgreSQL connections require TLS; the backend already appends `sslmode=require` if it is missing. Do not set `sslmode=disable`.

## 4. Prepare Ansible inventory and secrets

Run these steps from `DevOps/ansible` on Ubuntu/WSL2 or a Linux VM:

```bash
sudo apt update
sudo apt install -y ansible
cp inventory.ini.example inventory.ini
```

Edit `inventory.ini` with the two Terraform IP outputs and the private key path. For example:

```ini
[app]
tripmate_app ansible_host=APP_EIP ansible_user=ubuntu ansible_ssh_private_key_file=~/.ssh/tripmate-aws

[nagios]
tripmate_nagios ansible_host=NAGIOS_PUBLIC_IP ansible_user=ubuntu ansible_ssh_private_key_file=~/.ssh/tripmate-aws

[all:vars]
ansible_python_interpreter=/usr/bin/python3
```

Verify SSH connectivity:

```bash
ansible all -m ping
```

Create the encrypted credentials file:

```bash
cp group_vars/all/vault.yml.example group_vars/all/vault.yml
nano group_vars/all/vault.yml
ansible-vault encrypt group_vars/all/vault.yml
```

Fill in these values before encrypting:

- `groq_api_key`
- `tavily_api_key`
- `aviationstack_api_key`
- `render_database_url` (the full External Database URL copied from Render)
- `default_origin_iata` (for example `DEL`)
- `nagios_web_password` (choose a strong password)

Keep `vault.yml` encrypted. Never commit a plaintext version.

## 5. Deploy the application with Ansible and Docker

```bash
ansible-playbook playbooks/deploy_app.yml --ask-vault-pass
```

The playbook:

1. Installs Docker Engine, the Compose v2 plugin, Git and curl.
2. Enables the Docker service.
3. Clones/updates this public GitHub repository under `/opt/tripmate/app`.
4. Renders the encrypted variables into `/opt/tripmate/app/Backend/.env` with file permission `0600`.
5. Runs `docker compose up -d --build`.
6. Waits for the FastAPI `/health` endpoint to return HTTP 200.

Open the app using the Terraform `app_url` output, for example `http://APP_EIP:8000`.

The Dockerfile intentionally starts Uvicorn with `--host 0.0.0.0`. Your current `app.py` local-run block uses `127.0.0.1`, which is suitable for local execution but not reachable from outside the container.

## 6. Install Nagios and register TripMate checks

```bash
ansible-playbook playbooks/install_nagios.yml --ask-vault-pass
```

Open the Terraform `nagios_url` output, for example `http://NAGIOS_PUBLIC_IP/nagios4`, and sign in as:

- Username: `nagiosadmin`
- Password: the value of `nagios_web_password` in the encrypted Ansible Vault file.

Nagios will show the TripMate host and two services:

- `TripMate API health endpoint`: calls `http://APP_EIP:8000/health`.
- `TripMate API TCP port 8000`: checks whether the app's TCP port is reachable.

The playbook uses Ubuntu's packaged Nagios Core 4 layout and enables Digest authentication for the dashboard. The AWS security group also restricts port 80 to your administrator IP. For a real production deployment, put the Nagios UI behind HTTPS/VPN and do not expose an unauthenticated monitoring console.

You can run both Ansible playbooks in one command:

```bash
ansible-playbook playbooks/site.yml --ask-vault-pass
```

## 7. Verify the database connection and logs

From the app EC2 instance (SSH):

```bash
sudo docker ps
sudo docker logs --tail 100 tripmate-api
sudo docker exec tripmate-api python -c "import os, psycopg; c=psycopg.connect(os.environ['DATABASE_URL'], connect_timeout=10); print('Render PostgreSQL connection: OK'); c.close()"
```

The application imports `Backend/backend.py` during FastAPI startup. That module reads `DATABASE_URL`, opens a psycopg connection and calls `PostgresSaver.setup()`. If the Render URL is wrong or the EC2 IP is not on the allow list, inspect the container logs and the Render database access-control page.

The `/health` endpoint currently confirms the API process is serving requests; it is not a detailed database-health endpoint. The separate `psycopg.connect` command above tests database connectivity directly.

## 8. Updating the application

Push code changes to the repository's `main` branch and rerun:

```bash
ansible-playbook playbooks/deploy_app.yml --ask-vault-pass
```

Ansible updates the checkout and rebuilds/restarts the Docker Compose service.

## 9. Clean up AWS resources after the demo

Terraform resources continue to incur charges while they exist. From `DevOps/terraform/aws`:

```bash
terraform destroy
```

This removes the AWS VPC/EC2/Elastic IP resources managed by this configuration. It does **not** delete your Render PostgreSQL database or its data.
