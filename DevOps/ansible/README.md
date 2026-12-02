# Ansible: server configuration and deployment

Ansible connects to the EC2 instances over SSH and configures them after Terraform creates them.

## Files

- `ansible.cfg`: default inventory and privilege-escalation settings.
- `inventory.ini.example`: app and Nagios EC2 addresses plus SSH key path. Copy to `inventory.ini` and edit it.
- `group_vars/all/vault.yml.example`: example secret names. Copy to `vault.yml`, replace values, and encrypt it with Ansible Vault.
- `templates/backend.env.j2`: writes the runtime variables consumed by the existing FastAPI backend.
- `templates/tripmate.cfg.j2`: tells Nagios how to check the TripMate app.
- `playbooks/deploy_app.yml`: installs Docker, clones the repo, writes its environment file and starts Docker Compose.
- `playbooks/install_nagios.yml`: installs Nagios Core/Apache/plugins, enables Digest authentication and registers TripMate checks.
- `playbooks/site.yml`: runs both playbooks in sequence.

## Prepare the controller

Run Ansible from Ubuntu/WSL2 or a Linux VM (Ansible's control node is not natively supported on Windows). The EC2 targets are Ubuntu 24.04.

```bash
sudo apt update
sudo apt install -y ansible
ansible --version
```

Copy `inventory.ini.example` to `inventory.ini` and replace both addresses with Terraform outputs. Set the SSH private key path. The matching public key must be imported as the EC2 key pair selected in Terraform.

Test SSH/Ansible connectivity:

```bash
ansible all -m ping
```

## Store credentials with Ansible Vault

From this `ansible` directory:

```bash
cp group_vars/all/vault.yml.example group_vars/all/vault.yml
nano group_vars/all/vault.yml
ansible-vault encrypt group_vars/all/vault.yml
```

Keep `vault.yml` encrypted. Do not commit a plaintext copy. It contains the Render **External** PostgreSQL URL, Groq/Tavily/AviationStack API keys and the Nagios web password.

## Deploy

```bash
ansible-playbook playbooks/deploy_app.yml --ask-vault-pass
ansible-playbook playbooks/install_nagios.yml --ask-vault-pass
```

Or run both in order:

```bash
ansible-playbook playbooks/site.yml --ask-vault-pass
```

The app playbook waits for `http://127.0.0.1:8000/health` on the app EC2 instance. The Nagios playbook checks that same endpoint remotely and also checks TCP port 8000. The Nagios dashboard is available at `/nagios4`, and its server-side CGI authentication uses an `htdigest` user.
