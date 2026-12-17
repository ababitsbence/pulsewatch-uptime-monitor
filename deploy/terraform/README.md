# Terraform: PulseWatch on AWS

Terraform code that creates a single EC2 instance running [k3s](https://k3s.io/) (a lightweight, single-node Kubernetes) in its own VPC in `eu-central-1` (Frankfurt). Later changes deploy PulseWatch onto it with the Kustomize manifests from `deploy/k8s`.

```
deploy/terraform/
├── bootstrap/   S3 bucket for the Terraform state (applied once, with a local state file)
└── aws/         VPC, security group, IAM role and the EC2 instance with k3s
```

## What it creates

- A VPC with one public subnet and an internet gateway. There is no NAT gateway, which would add a monthly cost for nothing here.
- A security group that allows **no SSH**. Only port 80 is open, and only for the addresses in `allowed_http_cidrs`. `0.0.0.0/0` is rejected.
- An IAM role with the `AmazonSSMManagedInstanceCore` policy, so that you can open a shell through SSM Session Manager instead of SSH.
- One EC2 instance (`t3.small` by default, Ubuntu 24.04) with an encrypted `gp3` root volume, IMDSv2 required, and standard CPU credits (no surprise charges for burst usage). A start-up script installs k3s at a pinned version.

A `t3.small` has 2 GiB of memory, which is about the minimum for k3s together with the API, the database and the web app. Smaller instance types run out of memory.

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) 1.10 or newer (the state locking uses S3 lock files)
- [AWS CLI](https://aws.amazon.com/cli/) with working credentials (`aws sts get-caller-identity` prints your account)
- The [Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html) for the AWS CLI (Windows: `winget install Amazon.SessionManagerPlugin`)

## 1. Create the state bucket (once)

```
cd deploy/terraform/bootstrap
terraform init
terraform apply
```

The output `state_bucket` is the name of the bucket (`pulsewatch-tfstate-<account id>`). It is versioned, encrypted, private, and accepts only TLS connections. It has `prevent_destroy` set, so `terraform destroy` in this folder fails on purpose.

## 2. Create the instance

```
cd ../aws
terraform init "-backend-config=bucket=<state_bucket>"
```

Copy `terraform.tfvars.example` to `terraform.tfvars` and put your own public IP address in it (`curl.exe https://checkip.amazonaws.com` prints it):

```
allowed_http_cidrs = ["203.0.113.10/32"]
```

Then:

```
terraform plan
terraform apply
```

The outputs show the instance id, its public IP address and the command to open a shell.

## 3. Open a shell and check k3s

```
aws ssm start-session --target <instance_id> --region eu-central-1
```

On the instance:

```
k3s kubectl get nodes          # one node in the Ready state
tail /var/log/cloud-init-output.log   # output of the start-up script
```

The node needs a minute or two after the instance starts. SSM shows the instance only after the SSM agent has registered.

## 4. Remove everything

An instance that keeps running keeps costing money, so destroy the stack when you are done:

```
cd deploy/terraform/aws
terraform destroy
```

## Variables

| Variable | Default | Meaning |
|---|---|---|
| `allowed_http_cidrs` | none, required | Addresses that may reach port 80 |
| `region` | `eu-central-1` | AWS region |
| `instance_type` | `t3.small` | EC2 instance type |
| `root_volume_size_gb` | `20` | Root volume size in GiB |
| `k3s_version` | pinned release | k3s release to install |
| `vpc_cidr`, `subnet_cidr` | `10.20.0.0/16`, `10.20.1.0/24` | Network ranges |

## Checks in CI

The workflow `.github/workflows/terraform.yml` runs `terraform fmt -check`, `terraform init -backend=false` and `terraform validate` for both folders, and a Trivy scan of the code that fails on HIGH or CRITICAL findings. It needs no AWS credentials. Two findings are skipped on purpose, with a comment next to the code: the instance's open outbound traffic, and the S3-managed encryption key of the state bucket.