# Production Monitoring, Alerting & Auto-Healing on Kubernetes (SRE)

## Overview
This project demonstrates a **production-grade SRE monitoring, alerting, and auto-healing system** built on **Azure Kubernetes Service (AKS)** using **Infrastructure as Code, CI/CD automation, and cloud-native observability tools**.

The focus is not just deploying applications — but **keeping them reliable under failure**.

---

## Key Objectives
- Provision AKS infrastructure using **Terraform**
- Deploy containerized applications via **GitHub Actions CI/CD**
- Implement **real-time monitoring** with Prometheus & Grafana
- Configure **alerting** using Alertmanager
- Enable **auto-healing & scaling** using Kubernetes + HPA
- Follow **SRE & DevOps best practices**

---

## High-Level Architecture

![Architecture Diagram](docs/architecture.png)

### Flow Summary:
1. Developer pushes code to GitHub
2. The GitHub Actions pipeline is started manually
3. Terraform provisions:
   - Resource Group
   - Azure Container Registry (ACR)
   - Azure Kubernetes Service (AKS)
4. Application image is built & pushed to ACR
5. App deployed to AKS
6. Prometheus scrapes metrics
7. Grafana visualizes dashboards
8. Alertmanager routes alerts, optionally to Slack
9. Kubernetes restarts failed pods, and the HPA scales between 2 and 6 replicas

---

## Technology Stack

### Cloud & Infrastructure
- **Microsoft Azure**
- **Azure Kubernetes Service (AKS)**
- **Azure Container Registry (ACR)**

### IaC & Automation
- **Terraform**
- **GitHub Actions** (Azure service principal authentication)

### Containers & Orchestration
- **Docker**
- **Kubernetes**
- **Helm**

### Observability & SRE
- **Prometheus**
- **Grafana**
- **Alertmanager**
- **Horizontal Pod Autoscaler (HPA)**

---

## Alerts

| Alert | Fires when | Severity |
|---|---|---|
| `SreAppDown` | No healthy app target for 2 minutes | critical |
| `SreAppHighErrorRate` | More than 5% of requests return 5xx for 5 minutes | critical |
| `SreAppHighLatency` | p95 latency above 500ms for 10 minutes | warning |
| `SreAppPodRestarting` | A pod restarts more than twice in 15 minutes | warning |
| `SreAppHpaAtMax` | The autoscaler sits at its maximum for 10 minutes | warning |

Rules are in [k8s/monitoring/alert-rules.yaml](k8s/monitoring/alert-rules.yaml). What to do for each one is in the [runbook](docs/RUNBOOK.md).

---

## Deploying

The pipeline only runs when started by hand (**Actions > SRE AKS CI/CD Pipeline > Run workflow**), because it creates **billable Azure resources**. Set these repository secrets first:

| Secret | Required | Purpose |
|---|---|---|
| `AZURE_CREDENTIALS` | Yes | Service principal JSON with `clientId`, `clientSecret`, `tenantId` and `subscriptionId`. It must be able to create role assignments |
| `SLACK_WEBHOOK_URL` | No | Sends alerts to Slack. Without it, alerts only show in the Alertmanager UI |

To remove everything the project created, delete the resource group:

```bash
az group delete --name rg-sre-monitoring-dev
```

---

## Documentation
- [Architecture](docs/ARCHITECTURE.md): how the parts fit together and why
- [Runbook](docs/RUNBOOK.md): access, alert response and rollback
- [Failure drills](docs/INCIDENTS.md): break it on purpose and watch it recover

---

## Repository Structure

```text
.
├── .github/workflows/
│   └── sre-aks-ci-cd.yml   # Provision, build, deploy
├── app/                    # Node.js app exposing health probes and /metrics
├── docs/                   # Architecture, runbook, failure drills
├── k8s/
│   ├── app/                # Deployment, Service, HPA
│   └── monitoring/         # Helm values, ServiceMonitor, alert rules
├── scripts/
│   └── load-test.sh        # Generates load to trigger autoscaling
└── terraform/              # Resource group, ACR, AKS
    ├── environments/dev/
    └── modules/
```
