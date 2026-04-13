# EnterpriseGrid — Micro-Module Business Ecosystem

[![Docker](https://img.shields.io/badge/Docker-20.10+-blue?logo=docker&logoColor=white)](https://www.docker.com/)
[![Nginx](https://img.shields.io/badge/Nginx-Latest-green?logo=nginx&logoColor=white)](https://nginx.org/)
[![Status](https://img.shields.io/badge/Status-Portfolio--Ready-brightgreen)](https://github.com/boniyeamin)

A professional, containerized multi-module web ecosystem designed for scalable business operations. This project demonstrates a production-grade microservice architecture featuring dedicated modules for HR, Payroll, Sales, Tax, and VAT, all orchestrated through a centralized Nginx reverse proxy.

## 🚀 Key Features

- **Modular Microservice Architecture**: 5 independent business modules (HR, Payroll, Sales, Tax, VAT) running in isolated containers.
- **Centralized Reverse Proxy**: Single entry point using Nginx for routing, security, and load balancing.
- **Automated DevOps Wrapper**: Custom `run.sh` script to manage the entire lifecycle (build, deploy, status, health, registry).
- **Registry Integration**: Seamless CI/CD-ready workflow for pushing images to Docker Hub (`boniyeamin` registry).
- **Network Isolation**: All modules communicate on a private internal Docker network, hidden from direct public access.
- **Health Monitoring**: Integrated status checks and HTTP endpoint validation across all routes.

---

## Modules

| Module | Path | Description |
|--------|------|-------------|
| HR | `/hr/` | Human Resources — employees, recruitment, leave |
| Payroll | `/parol/` | Payroll — salaries, deductions, payslips |
| Sales | `/sell/` | Sales — orders, customers, products |
| Tax | `/tax/` | Tax — filings, returns, compliance |
| VAT | `/vat/` | VAT — invoices, refunds, VAT returns |

---

## 🏗️ Architecture

```mermaid
graph TD
    Client[Browser/Client] -- 8080 --> Proxy[enterprisegrid-proxy: Nginx]
    
    subgraph Internal Docker Network (enterprisegrid_default)
        Proxy -- /hr/ --> HR[enterprisegrid-hr: Service]
        Proxy -- /parol/ --> Payroll[enterprisegrid-parol: Service]
        Proxy -- /sell/ --> Sales[enterprisegrid-sell: Service]
        Proxy -- /tax/ --> Tax[enterprisegrid-tax: Service]
        Proxy -- /vat/ --> VAT[enterprisegrid-vat: Service]
    end

    style Proxy fill:#f9f,stroke:#333,stroke-width:2px
    style HR fill:#bbf,stroke:#333
    style Payroll fill:#bbf,stroke:#333
    style Sales fill:#bbf,stroke:#333
    style Tax fill:#bbf,stroke:#333
    style VAT fill:#bbf,stroke:#333
```

The system employs a reverse proxy architecture. Only the **Nginx Proxy** is exposed to the host machine (Port 8080), while all underlying service modules are strictly isolated within the internal `enterprisegrid_default` network for enhanced security and simplified routing.

---

## Project Structure

```
EnterpriseGrid/
├── run.sh                 ← Management script (start/stop/rebuild/logs...)
├── MAINTENANCE.txt        ← Full maintenance guidelines
├── docker-compose.yml     ← Orchestrates all 6 containers
├── nginx/
│   └── nginx.conf         ← Reverse proxy routing config
├── hr/
│   ├── Dockerfile
│   ├── index.html
│   └── style.css
├── parol/
│   ├── Dockerfile
│   ├── index.html
│   └── style.css
├── sell/
│   ├── Dockerfile
│   ├── index.html
│   └── style.css
├── tax/
│   ├── Dockerfile
│   ├── index.html
│   └── style.css
└── vat/
    ├── Dockerfile
    ├── index.html
    └── style.css
```

---

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/) 20.10+
- [Docker Compose](https://docs.docker.com/compose/) v2.0+ (plugin)
- Port **8080** available on your host machine

Verify your setup:
```bash
docker --version
docker compose version
```

---

## Quick Start

```bash
# 1. Clone or enter the project folder
cd EnterpriseGrid

# 2. Make the script executable (first time only)
chmod +x run.sh

# 3. Build images and start all containers
./run.sh start
```

Open your browser and visit:
- `http://localhost:8080/hr/`
- `http://localhost:8080/parol/`
- `http://localhost:8080/sell/`
- `http://localhost:8080/tax/`
- `http://localhost:8080/vat/`

---

## Management Script — `run.sh`

All operations are managed through the `run.sh` script:

```bash
./run.sh <command>
```

| Command | Description |
|---------|-------------|
| `start` | Build images and start all 6 containers |
| `stop` | Stop all containers |
| `restart` | Restart all containers |
| `rebuild` | Force rebuild all images from scratch (use after editing files) |
| `status` | Show container status and test all HTTP endpoints |
| `health` | Check if all containers are running |
| `logs [service]` | Stream logs — all containers or a specific one |
| `update` | Pull latest base images and redeploy |
| `push`   | **Build and push images to boniyeamin's Docker Hub** |
| `login`  | Authenticate with Docker Hub |
| `clean` | Remove all containers, images, and volumes |
| `help` | Show usage information |

### Examples

```bash
./run.sh start              # Start everything
./run.sh stop               # Stop everything
./run.sh status             # Check status + HTTP 200 on each route
./run.sh health             # Quick container health check
./run.sh logs hr            # Tail logs for the HR module
./run.sh logs proxy         # Tail logs for the reverse proxy
./run.sh rebuild            # Rebuild after editing HTML/CSS
./run.sh update             # Update base nginx image
./run.sh clean              # Full teardown
```

---

## Editing Content

1. Edit the `index.html` or `style.css` in any module folder.
2. Rebuild and redeploy:

```bash
./run.sh rebuild
```

To update a single module only:

```bash
docker compose build hr
docker compose up -d hr
```

---

## Adding a New Module

1. Create a new folder with `index.html`, `style.css`, and `Dockerfile`:
   ```bash
   mkdir crm
   cp hr/Dockerfile crm/
   # add crm/index.html and crm/style.css
   ```

2. Add the service to `docker-compose.yml`:
   ```yaml
   crm:
     build:
       context: ./crm
     container_name: enterprisegrid-crm
     expose:
       - "80"
     restart: unless-stopped
   ```

3. Add the route in `nginx/nginx.conf` inside the `server {}` block:
   ```nginx
   location /crm/ {
       proxy_pass         http://crm/;
       proxy_set_header   Host $host;
       proxy_set_header   X-Real-IP $remote_addr;
   }
   ```

4. Also add `crm` to the `depends_on` list under the `proxy` service.

5. Rebuild:
   ```bash
   ./run.sh rebuild
   ```

---

## Troubleshooting

| Problem | Solution |
|---------|----------|
| Port 8080 already in use | Change `"8080:80"` to `"9090:80"` in `docker-compose.yml` |
| 502 Bad Gateway | Run `./run.sh health`, restart the failing module |
| Changes not visible | Run `./run.sh rebuild` |
| Container crash loop | Run `./run.sh logs <service>` to see errors |
| Out of disk space | Run `docker system prune -af` |

---

## 📚 Resources

- **[ARCHITECTURE.md](ARCHITECTURE.md)** — Deep-dive into system design, data flow, and ASCII visualizations.
- **[MAINTENANCE.txt](MAINTENANCE.txt)** — Full operation guidelines and security checklists.

---
- Daily / weekly / monthly checklists
- Backup and recovery procedures
- Security guidelines
- Nginx config management
- Escalation levels

---

## 📄 License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.

---
*Created by **Boni Yeamin** — [GitHub](https://github.com/boniyeamincse/EnterpriseGrid)*
