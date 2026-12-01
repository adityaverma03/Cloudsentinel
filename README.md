# CloudSentinel

**Automated AWS Deployment and Self-Healing Monitoring using Terraform, Ansible and Nagios**

INT333: DevOps Advance Configuration Management | Lovely Professional University
Student: Aditya Verma (12310333) | Mentor: Dr. Harpreet Kaur

---

## 1. Overview

CloudSentinel builds a small cloud environment with a single set of commands and keeps it healthy without manual work.

- **Terraform** provisions the AWS infrastructure (2 EC2 instances, key pair and security group).
- **Ansible** configures the servers (Nginx website, Nagios Core, NRPE agent) using reusable roles.
- **Nagios** monitors ping, HTTP, CPU load, disk usage and processes.
- **Self-healing:** when Nginx stops, a Nagios event handler restarts it automatically through NRPE.

## 2. Architecture

```
                Control node (terraform-ec2)
                 Terraform + Ansible run here
                          |
          terraform apply | ansible-playbook
                          v
        +-----------------+------------------+
        |                                    |
  Web server (web1)                  Nagios server (nagios1)
  Nginx + website                    Nagios Core + Apache
  NRPE agent (port 5666)  <-------   check_nrpe, ping, HTTP
        ^                                    |
        |   restart_nginx via NRPE           |
        +------------ event handler ---------+
```

## 3. Repository Structure

```
Cloudsentinel/
├── terraform/
│   ├── main.tf           # provider, AMI lookup, key pair, security group, 2 EC2 instances
│   ├── variables.tf      # region, key path, instance types
│   └── outputs.tf        # public and private IPs
├── ansible/
│   ├── ansible.cfg
│   ├── inventory.ini     # web1 and nagios1 (private IPs)
│   ├── site.yml          # main playbook
│   └── roles/
│       ├── web/          # Nginx + CloudSentinel website
│       ├── nrpe/         # NRPE agent, checks, restricted sudo for Nginx restart
│       └── nagios/       # Nagios Core, Apache auth, web1 checks, swap, self-heal script
└── .gitignore            # excludes tfstate, .terraform and key files
```

## 4. Prerequisites

- AWS account with an EC2 control node (Ubuntu 24.04) in `ap-south-1`
- IAM role (EC2 full access) attached to the control node
- Terraform, Ansible and AWS CLI installed on the control node
- SSH key pair: `ssh-keygen -t rsa -b 4096 -f ~/.ssh/cloudsentinel-key -N ""`

## 5. How to Run

```bash
# 1. Provision infrastructure
cd terraform
terraform init
terraform validate
terraform plan
terraform apply

# 2. Put the private IPs from the output into ansible/inventory.ini

# 3. Test connectivity
cd ../ansible
ansible all -m ping

# 4. Configure everything
ansible-playbook site.yml
```

Open the website at `http://<web_public_ip>` and Nagios at `http://<nagios_public_ip>/nagios4/`.

To remove everything:

```bash
cd terraform
terraform destroy
```

## 6. Monitoring Checks

| Host | Service | Method |
|---|---|---|
| web1 | PING | check_ping |
| web1 | HTTP | check_http |
| web1 | CPU Load | NRPE check_load |
| web1 | Disk Usage | NRPE check_disk |
| web1 | Total Processes | NRPE check_procs |
| web1 | Nginx Process | NRPE check_nginx (with event handler) |
| localhost | Load, Users, HTTP, PING, Root Partition, SSH, Swap, Processes | default Nagios checks |

## 7. Self-Healing Flow

1. Nginx stops on web1.
2. Nagios marks **Nginx Process** as CRITICAL (checked every minute).
3. The event handler `/usr/local/bin/cs_selfheal.sh` runs.
4. It calls `check_nrpe -c restart_nginx` on web1.
5. NRPE runs a single allowed command: `sudo systemctl restart nginx`.
6. Nagios marks the service OK again. Every step is written to `/var/log/nagios4/selfheal.log`.

## 8. Testing Summary

| Test | Result |
|---|---|
| terraform plan and apply create 4 resources | Passed |
| Ansible ping to both servers | Passed |
| Website opens on web1 public IP | Passed |
| Playbook re-run shows changed=0 (idempotent) | Passed |
| All 14 Nagios services OK | Passed |
| Stop Nginx: Nagios CRITICAL, then automatic recovery | Passed |
| selfheal.log records restart and recovery | Passed |

## 9. Problems Faced and Solutions

| Problem | Cause | Solution |
|---|---|---|
| Nagios dashboard showed Forbidden | Ubuntu default allows only private IPs | Replaced Apache config with a password-protected template via Ansible |
| Nagios failed to start: Invalid max_check_attempts | generic-host template has no such value | Used the linux-server host template |
| web1 shown DOWN, PING CRITICAL 100% | ICMP not allowed in the security group | Added ICMP rule in Terraform and applied (1 changed, 0 destroyed) |
| Swap Usage CRITICAL on Nagios server | No swap configured on the instance | Created a 1 GB swap file with Ansible |

## 10. Security Notes

- SSH (22), NRPE (5666) and ICMP are allowed only inside the VPC; only HTTP and Nagios web ports are public.
- Nagios web access needs a username and password.
- NRPE `allowed_hosts` accepts only the Nagios server.
- The `nagios` user may run only `systemctl restart nginx` as root (`/etc/sudoers.d`).
- The password in `roles/nagios/defaults/main.yml` is a demo value. In real use, store it with **Ansible Vault** and change it.
- `terraform.tfstate`, `.terraform/` and key files are excluded from Git.

## 11. Technologies

Terraform, Ansible, Nagios Core 4.4.6, NRPE, Nginx, Apache, AWS EC2 (Ubuntu 24.04), Git and GitHub.
