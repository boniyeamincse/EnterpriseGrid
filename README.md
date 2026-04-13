# Rohul — Multi-Module Business Web System

A containerized multi-module web application serving 5 business departments
through a single Nginx reverse proxy. Built with HTML, CSS, Docker, and Nginx.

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

## Architecture

```
Browser
   │
   ▼  port 8080
rohul-proxy  (nginx:alpine — reverse proxy)
   │
   ├──► rohul-hr      (nginx:alpine — /hr/)
   ├──► rohul-parol   (nginx:alpine — /parol/)
   ├──► rohul-sell    (nginx:alpine — /sell/)
   ├──► rohul-tax     (nginx:alpine — /tax/)
   └──► rohul-vat     (nginx:alpine — /vat/)
```

All module containers are on an internal Docker network and are not
directly accessible from the host. Only the proxy is exposed on port 8080.

---

## Project Structure

```
rohul/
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
cd rohul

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
     container_name: rohul-crm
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

## Maintenance

See [MAINTENANCE.txt](MAINTENANCE.txt) for the full maintenance guide including:
- Daily / weekly / monthly checklists
- Backup and recovery procedures
- Security guidelines
- Nginx config management
- Escalation levels

---

## License

Internal use only. &copy; 2026 Rohul.
