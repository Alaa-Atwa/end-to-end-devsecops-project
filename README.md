# Jerney - End-to-End DevSecOps Project

A containerized 3-tier blog platform (React, Node.js, PostgreSQL) built to demonstrate a complete DevSecOps workflow: from application code, through a security-gated CI/CD pipeline, to a hardened Kubernetes deployment on AWS EKS, with a bare-metal EC2 path as an alternative deployment target.

This project was built to practice and showcase real-world DevOps and DevSecOps engineering practices rather than to be a feature-complete product. The application layer (blog posts and comments) is intentionally simple so the focus stays on the infrastructure, automation, and security tooling around it.

## Overview

- **Application**: A 3-tier blog platform - React (Vite) frontend, Node.js/Express REST API backend, PostgreSQL database.
- **Containerization**: Multi-stage, hardened Docker images for both frontend and backend, orchestrated locally with Docker Compose.
- **CI/CD**: A GitHub Actions pipeline with seven sequential stages covering linting, dependency auditing, image build/push, vulnerability scanning, IaC scanning, Dockerfile linting, and automated manifest updates.
- **Orchestration**: Kubernetes manifests designed for AWS EKS, including namespace isolation, EBS-backed persistent storage, NetworkPolicies, and Karpenter-aware node scheduling.
- **Alternative deployment**: Shell scripts for provisioning and configuring a traditional EC2 instance (Node.js, PostgreSQL, Nginx, PM2) without containers, showing both a cloud-native and a classic sysadmin deployment path.

## Architecture

```
                    ┌───────────────┐
                    │    Client     │
                    └───────┬───────┘
                            │
                    ┌───────▼───────┐
                    │   Frontend    │
                    │ React + Nginx │
                    │   Port 80     │
                    └───────┬───────┘
                            │ /api proxy
                    ┌───────▼───────┐
                    │    Backend    │
                    │ Node.js +     │
                    │  Express      │
                    │  Port 5000    │
                    └───────┬───────┘
                            │
                    ┌───────▼───────┐
                    │  PostgreSQL   │
                    │  Port 5432    │
                    └───────────────┘
```

On Kubernetes, the frontend and backend are separate Deployments behind their own Services, PostgreSQL runs as a single-replica Deployment backed by an EBS-backed PersistentVolumeClaim, and NetworkPolicies restrict traffic so the database only accepts connections from the backend, and the backend only accepts connections from the frontend.

## Tech Stack

| Layer | Technology |
|---|---|
| Frontend | React, Vite, Nginx |
| Backend | Node.js, Express |
| Database | PostgreSQL 16 |
| Containers | Docker, Docker Buildx (multi-stage builds), Docker Compose |
| Orchestration | Kubernetes (targeting AWS EKS with Karpenter autoscaling) |
| CI/CD | GitHub Actions |
| Registry | GitHub Container Registry (GHCR) |
| Security tooling | Trivy, Checkov, Hadolint, ESLint, npm audit |
| Alternative deployment | AWS CLI, Nginx, PM2, systemd |

## DevSecOps Practices

Security checks are built into the pipeline rather than bolted on afterward:

- **Static code analysis**: ESLint runs against both frontend and backend on every push and pull request.
- **Software Composition Analysis (SCA)**: `npm audit` checks both workspaces for known vulnerabilities in dependencies.
- **Container image scanning**: Trivy scans every built image for OS and library vulnerabilities at CRITICAL/HIGH severity.
- **Dockerfile linting**: Hadolint checks both Dockerfiles for best-practice violations.
- **Infrastructure-as-Code scanning**: Checkov scans the Kubernetes manifests (and is configured to scan Terraform when infrastructure code is added) for misconfigurations.
- **Supply chain metadata**: Images are built with Buildx and published with build provenance and an SBOM attached.
- **Kubernetes hardening**: containers run as non-root with dropped Linux capabilities, `allowPrivilegeEscalation` disabled, read-only root filesystems where the runtime allows it, and no auto-mounted service account tokens.
- **Network segmentation**: NetworkPolicies enforce zero-trust pod-to-pod communication - the database only accepts traffic from the backend, and the backend only accepts traffic from the frontend.
- **Secrets handling**: Kubernetes Secrets are used for database credentials, and the manifests document how this would be replaced with a proper secrets manager (External Secrets Operator or Sealed Secrets) in production.
- **Encrypted, expandable storage**: PostgreSQL uses a dedicated `gp3` EBS StorageClass with encryption enabled.
- **Least-privilege CI permissions**: The GitHub Actions workflow defaults to read-only `permissions` and only elevates specific jobs (image push, manifest commit) that need write access.

## CI/CD Pipeline

Defined in `.github/workflows/ci-cd.yml`, triggered on every push and pull request to `main`:

1. **Lint** - ESLint runs in parallel for the frontend and backend.
2. **Dependency Audit (SCA)** - `npm audit` runs for both components.
3. **Build & Push** - Docker Buildx builds both images and pushes them to GHCR, tagged by commit SHA and branch, with provenance and SBOM generation enabled.
4. **Container Image Scan** - Trivy scans the freshly built images for known vulnerabilities.
5. **IaC Security Scan** - Checkov scans the Kubernetes manifests for security misconfigurations.
6. **Dockerfile Lint** - Hadolint checks both Dockerfiles.
7. **Update Manifest (GitOps-style)** - On pushes to `main`, the workflow rewrites the image tags in the Kubernetes manifest to the new commit SHA and commits the change back to the repository, keeping the deployment manifest in sync with the latest built image.

## Kubernetes Deployment

The manifest in `k8s/` provisions a complete, namespaced environment:

- A dedicated `jerney` namespace for resource isolation.
- A `gp3` EBS StorageClass and PersistentVolumeClaim for PostgreSQL.
- Deployments for the database, backend, and frontend, each with resource requests/limits, liveness and readiness probes, and pod-level security contexts.
- An init container on the backend that waits for the database to become reachable before starting.
- ClusterIP Services for the backend and database, and a NodePort Service for the frontend.
- Tolerations for Karpenter-managed node disruption, so pods can be safely rescheduled during node scaling events.
- NetworkPolicies enforcing which pods can talk to which.

## Project Structure

```
end-to-end-devsecops-project/
├── .github/workflows/
│   └── ci-cd.yml              # GitHub Actions DevSecOps pipeline
├── backend/                   # Node.js + Express API
│   ├── src/
│   │   ├── index.js           # App entry point
│   │   ├── db.js              # PostgreSQL connection and schema init
│   │   └── routes/            # Posts and comments routes
│   └── Dockerfile             # Multi-stage, non-root image
├── frontend/                  # React (Vite) client
│   ├── src/                   # Components and pages
│   ├── nginx.conf             # Nginx config with security headers and API proxy
│   └── Dockerfile             # Multi-stage, non-root image
├── k8s/
│   └── jerney.yml              # Namespace, storage, deployments, services, network policies
├── deploy/                    # Bare-metal EC2 deployment path
│   ├── create-ec2.sh          # Provisions an EC2 instance via AWS CLI
│   └── setup.sh                # Installs Node.js, PostgreSQL, Nginx, PM2 and starts the app
├── docker-compose.yml         # Local multi-container development environment
└── README.md
```

## Getting Started

### Run locally with Docker Compose

```bash
git clone https://github.com/Alaa-Atwa/end-to-end-devsecops-project.git
cd end-to-end-devsecops-project
docker compose up --build
```

The frontend will be available on `http://localhost`, proxying API requests to the backend, which connects to a PostgreSQL container.

### Run locally without Docker

**Backend**

```bash
cd backend
npm install
export DB_HOST=localhost DB_PORT=5432 DB_USER=jerney_user DB_PASSWORD=jerney_pass_2026 DB_NAME=jerney_db PORT=5000
npm start
```

**Frontend**

```bash
cd frontend
npm install
npm run dev
```

The Vite dev server runs on `http://localhost:3000` and proxies `/api` requests to the backend on `http://localhost:5000`.

### Deploy to Kubernetes

```bash
kubectl apply -f k8s/jerney.yml
kubectl get pods -n jerney
kubectl port-forward svc/jerney-frontend 8080:80 -n jerney
```

### Deploy to a plain EC2 instance

```bash
# From your local machine, after editing deploy/create-ec2.sh with your AWS details
bash deploy/create-ec2.sh

# Transfer the code and run the setup script on the instance
scp -r -i your-key.pem . ubuntu@<EC2_PUBLIC_IP>:~/jerney
ssh -i your-key.pem ubuntu@<EC2_PUBLIC_IP>
cd ~/jerney && chmod +x deploy/setup.sh && ./deploy/setup.sh
```

This installs Node.js, PostgreSQL, and Nginx, builds the frontend, and runs the backend under PM2 as a long-running, auto-restarting process.

## API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| GET | `/api/health` | Health check |
| GET | `/api/posts` | Get all posts |
| GET | `/api/posts/:id` | Get a single post with its comments |
| POST | `/api/posts` | Create a new post |
| PUT | `/api/posts/:id` | Update a post |
| DELETE | `/api/posts/:id` | Delete a post |
| GET | `/api/comments/post/:postId` | Get comments for a post |
| POST | `/api/comments` | Create a comment |
| DELETE | `/api/comments/:id` | Delete a comment |

## Roadmap

Planned additions to extend the infrastructure side of the project further:

- Terraform modules to provision the EKS cluster, VPC, and IAM roles as code.
- A Helm chart to replace the raw Kubernetes manifest.
- ArgoCD for full GitOps-based continuous deployment.
- Prometheus and Grafana for cluster and application observability.
- External Secrets Operator integration for production-grade secrets management.

## Author

Built by Alaa Atwa as a hands-on DevOps/DevSecOps portfolio project.
GitHub: [github.com/Alaa-Atwa](https://github.com/Alaa-Atwa)
