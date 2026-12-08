# PulseWatch

[![CI](https://github.com/ababitsbence/pulsewatch-uptime-monitor/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/ababitsbence/pulsewatch-uptime-monitor/actions/workflows/ci.yml)

A self-hosted uptime and health monitoring platform. Register endpoints, get scheduled health checks, and see status history in a dashboard, with Prometheus metrics and Kubernetes manifests included.

> **Status:** work in progress. See the roadmap below.

## About The Project

PulseWatch lets a user register HTTP and TCP endpoints, checks them on a schedule, and stores the results so uptime and response times can be reviewed over time. It is built as a portfolio project to demonstrate a Java backend together with the DevOps tooling around it: containerization, CI/CD, observability, and Kubernetes.

### Features

- [x] JWT authentication
- [x] Monitor management with per-user isolation (HTTP and TCP, configurable interval and timeout)
- [x] Scheduled health checks with stored result history
- [x] SSRF protection for user-supplied URLs
- [x] React dashboard: monitor list with live status, create, edit, delete and check history
- [x] One-command Docker Compose stack (API, web app, PostgreSQL)
- [x] CI pipeline: tests, image build and Compose smoke test
- [x] Prometheus metrics and a provisioned Grafana dashboard in the Compose stack
- [x] Image publishing (GHCR) and vulnerability scan
- [x] Kubernetes manifests (Kustomize) and a one-command local `kind` setup
- [x] Kubernetes smoke test on `kind` in CI
- [x] Test coverage reports (JaCoCo, Vitest) in CI, with a minimum for the frontend

## Screenshots

| Monitors | Monitor detail |
|---|---|
| ![Monitor list](docs/screenshots/monitors.png) | ![Monitor detail](docs/screenshots/detail.png) |

## Built With

- **Backend:** Java 25, Spring Boot 4, Spring Security (JWT), Spring Data JPA, Flyway
- **Database:** PostgreSQL
- **Frontend:** React (Vite), Bootstrap, React Router
- **Observability:** Micrometer, Prometheus, Grafana
- **CI/CD:** GitHub Actions, GitHub Container Registry (GHCR), Trivy
- **Infrastructure:** Docker, Docker Compose, nginx, Kubernetes (Kustomize, kind)
- **Testing:** JUnit 5, Mockito, Testcontainers, Vitest, React Testing Library

## Prerequisites

- [Docker](https://www.docker.com/), running
- JDK 25, only needed to run the backend tests or the API outside Docker (Maven is not needed, the wrapper is included)
- Node 22 or newer, only needed for frontend development
- [kind](https://kind.sigs.k8s.io/) and [kubectl](https://kubernetes.io/docs/tasks/tools/), only needed for the Kubernetes setup

## How to Run

### 1. Clone the repository

```
git clone https://github.com/ababitsbence/pulsewatch-uptime-monitor.git
cd pulsewatch-uptime-monitor
```

### 2. Start the stack

```
# Windows PowerShell
.\run.ps1

# macOS / Linux
./run.sh
```

On first run the script creates a `.env` file with a random database password and JWT signing secret (see `.env.example`), builds the images and starts PostgreSQL, the API, the web app, Prometheus and Grafana. It waits until every service reports healthy.

If PowerShell blocks the script, run `powershell -ExecutionPolicy Bypass -File .\run.ps1`. If a port (8080, 8081, 9090 or 3001) is already in use, change the left-hand number of its port mapping in `compose.yaml`.

### 3. Open the app

Open **http://localhost:8080**, register an account and create your first monitor.

To check the API directly:

```
curl.exe http://localhost:8081/actuator/health
```

On macOS/Linux, use `curl` instead of `curl.exe`.

Expected response: `{"groups":["liveness","readiness"],"status":"UP"}`

### 4. Stop

```
docker compose down       # stop, keep the data
docker compose down -v    # stop and delete the database
```

The database is not published to the host. The web app is on port 8080 (all interfaces). The API (8081), Prometheus (9090) and Grafana (3001) are bound to `127.0.0.1` only.

## Running Tests

```
# Backend (Docker must be running, the tests start a PostgreSQL container with Testcontainers)
cd backend
./mvnw test        # Windows PowerShell: .\mvnw.cmd test

# Frontend
cd frontend
npm install
npm test
```

### Coverage

```
# Backend: report in backend/target/site/jacoco/index.html
cd backend
./mvnw verify        # Windows PowerShell: .\mvnw.cmd verify

# Frontend: report in frontend/coverage/index.html
cd frontend
npm run test:coverage
```

In CI, every run shows a coverage table in the job summary and uploads the full HTML reports as the artifacts `backend-coverage` and `frontend-coverage` (kept for 14 days). The frontend tests fail if coverage drops below 90% statements, 80% branches, 90% functions or 90% lines.

## Frontend Development

```
cd frontend
npm install
npm run dev      # http://localhost:5173, proxies /api to the API on port 8081
npm test
npm run lint
npm run build
```

Start the stack with `run.ps1` / `run.sh` first, so the dev server has an API to talk to. In the Compose stack, nginx serves the built app and proxies `/api/` to the API, so the browser only ever talks to one origin and no CORS configuration is needed.

## API

| Method | Path | Auth | Description |
|---|---|---|---|
| POST | `/api/auth/register` | none | Create an account (`email`, `password` of 8-72 characters) |
| POST | `/api/auth/login` | none | Returns a JWT bearer token |
| GET | `/api/users/me` | Bearer token | Returns the current user |
| GET | `/api/monitors` | Bearer token | List your monitors, newest first |
| POST | `/api/monitors` | Bearer token | Create a monitor |
| GET | `/api/monitors/{id}` | Bearer token | Get one of your monitors |
| PUT | `/api/monitors/{id}` | Bearer token | Replace a monitor (omitting `enabled` sets it to `true`) |
| DELETE | `/api/monitors/{id}` | Bearer token | Delete a monitor |
| GET | `/api/monitors/{id}/results` | Bearer token | Check history, newest first (`?limit=` 1 to 200, default 50) |

Errors use one JSON format: `{"status": 401, "message": "...", "details": {}}`.

Example (macOS / Linux):

```
curl -X POST http://localhost:8081/api/auth/register -H "Content-Type: application/json" -d '{"email":"me@example.com","password":"supersecret"}'
curl -X POST http://localhost:8081/api/auth/login -H "Content-Type: application/json" -d '{"email":"me@example.com","password":"supersecret"}'
curl http://localhost:8081/api/users/me -H "Authorization: Bearer <accessToken>"
```

Windows PowerShell:

```
$body = @{ email = "me@example.com"; password = "supersecret" } | ConvertTo-Json
Invoke-RestMethod -Method Post -Uri http://localhost:8081/api/auth/register -ContentType "application/json" -Body $body
$login = Invoke-RestMethod -Method Post -Uri http://localhost:8081/api/auth/login -ContentType "application/json" -Body $body
Invoke-RestMethod -Uri http://localhost:8081/api/users/me -Headers @{ Authorization = "Bearer $($login.accessToken)" }
```

Create and list monitors (macOS / Linux):

```
curl -X POST http://localhost:8081/api/monitors -H "Authorization: Bearer <accessToken>" -H "Content-Type: application/json" -d '{"name":"Example","target":"https://example.com","type":"HTTP","intervalSeconds":60,"timeoutSeconds":10}'
curl http://localhost:8081/api/monitors -H "Authorization: Bearer <accessToken>"
```

### Monitor fields and validation

| Field | Rule |
|---|---|
| `name` | required, up to 100 characters |
| `type` | `HTTP` or `TCP` |
| `target` | HTTP: an `http`/`https` URL with a host and no credentials. TCP: `host:port`, port 1 to 65535 |
| `intervalSeconds` | 30 to 86400 |
| `timeoutSeconds` | 1 to 60, and smaller than `intervalSeconds` |
| `expectedStatus` | HTTP only, 100 to 599, defaults to 200 |
| `enabled` | optional, defaults to `true` |

Example request body:

```
{"name":"Example","target":"https://example.com","type":"HTTP","intervalSeconds":60,"timeoutSeconds":10}
```

### Health checks

A background scheduler looks for due monitors every 5 seconds and runs their checks concurrently (virtual threads, at most 50 at a time). A monitor is due when it has no result newer than its interval, so a new monitor is checked within a few seconds.

- **HTTP:** a `GET` request; the check is UP if the status equals `expectedStatus` (default 200). Redirects are not followed, and the response body is never read.
- **TCP:** UP if a connection to `host:port` succeeds within the timeout.
- Every outcome is stored with its time, status (`UP`/`DOWN`), response time and, for failures, a short error message.

Results example (macOS / Linux):

```
curl "http://localhost:8081/api/monitors/<id>/results?limit=10" -H "Authorization: Bearer <accessToken>"
```

The scheduler keeps its "running now" state in memory, so run a single instance of the API.

## Security Notes

- Passwords are hashed with BCrypt and never returned by the API.
- Login returns the same error for an unknown email and a wrong password, and does the same hashing work for both, to reduce what response time can reveal.
- The JWT signing secret comes from the environment, with no default value.
- Tokens are signed with HS256 and expire after one hour.
- The web app keeps the token in `sessionStorage`, so it is cleared when the tab closes. Scripts on the page can read it, so the nginx config sends a strict Content-Security-Policy (scripts only from the app's own origin) together with other security headers. An httpOnly cookie would be the stronger alternative.
- Monitors are scoped to the logged-in user in every query. Another user's monitor returns 404, the same as one that does not exist, so ids cannot be probed.
- The database enforces the same limits as the API (allowed types, minimum interval, timeout smaller than interval) as a second line of defence.
- SSRF protection: monitor targets that resolve to loopback, private, link-local (including the cloud metadata address), carrier-grade NAT, multicast or other reserved addresses are rejected when the monitor is saved, and checked again before every check, because DNS answers can change later. Error messages never include the resolved address. Set `APP_SSRF_ALLOW_PRIVATE_TARGETS=true` to monitor internal services on a private network.
- Known gap: the HTTP client resolves the name once more when it connects, so a very fast DNS change between the guard's lookup and the connection could still get through (redirects are disabled, which limits the impact). Pinning the checked address is tracked as an issue.
- Not implemented yet: rate limiting on login and refresh tokens.

## Observability

The Compose stack includes Prometheus and Grafana, both configured from files in `deploy/`, so there is nothing to click together by hand.

| Service | URL | Notes |
|---|---|---|
| Prometheus | http://localhost:9090 | Scrapes the API every 15 seconds, keeps 15 days of data. Check **Status > Targets**. |
| Grafana | http://localhost:3001 | User `admin`, password is `GRAFANA_ADMIN_PASSWORD` in `.env`. Open the **PulseWatch overview** dashboard in the PulseWatch folder. |

The API exposes metrics at `/actuator/prometheus`. Besides the standard JVM, HTTP server and connection pool metrics, it records every health check:

- `pulsewatch_checks_total{type, status}`: number of checks run, by monitor type (`HTTP`/`TCP`) and result (`UP`/`DOWN`)
- `pulsewatch_check_duration_seconds{type, status}`: check duration histogram (buckets from 50 ms to 10 s)

There is deliberately no per-monitor label, so the number of time series stays constant however many monitors users create.

The dashboard shows whether the API is up, checks per second, the success ratio, check duration percentiles, request rate, JVM heap, database connections, CPU and threads.

### Security of the observability stack

- The metrics endpoint is unauthenticated, because Prometheus scrapes it inside the Compose network. nginx forwards only `/api/`, so it is not reachable through the web app (CI verifies this).
- The API, Prometheus and Grafana ports are published on `127.0.0.1` only, so they are not reachable from other machines. If you deploy this on a server, keep it that way and put an authenticating reverse proxy in front.
- The Grafana admin password is generated by `run.ps1` / `run.sh` and stored in the git-ignored `.env`. Sign-up and usage reporting are disabled.

## Container Images

Every push to `main` builds the two images, scans them with [Trivy](https://trivy.dev/) and publishes them to the GitHub Container Registry:

| Image | Contents |
|---|---|
| `ghcr.io/ababitsbence/pulsewatch-api` | Spring Boot API |
| `ghcr.io/ababitsbence/pulsewatch-web` | nginx with the built React app |

Tags: `latest` (current `main`), `sha-<short commit>` for every build, and `1.2.3` / `1.2` for release tags (`v1.2.3`).

```
docker pull ghcr.io/ababitsbence/pulsewatch-api:latest
docker pull ghcr.io/ababitsbence/pulsewatch-web:latest
```

Vulnerability scanning:

- Pull requests: the CI job **Image vulnerability scan** builds both images and fails on any HIGH or CRITICAL vulnerability that has a fix available. Vulnerabilities without a fix are ignored, because there is nothing to update to.
- `main`: the publish workflow runs the same scan before pushing, so an image with a fixable HIGH or CRITICAL vulnerability is never published.
- The Trivy action is pinned to a full commit SHA instead of a version tag, because tags can be moved. Dependabot keeps the pin up to date.

## Kubernetes

The `deploy/k8s/` folder deploys the same stack to Kubernetes with [Kustomize](https://kustomize.io/). It is tested on a local [kind](https://kind.sigs.k8s.io/) cluster (Kubernetes running in Docker containers).

```
deploy/k8s/
├── base/               Namespace, PostgreSQL StatefulSet, API and web Deployments and Services
├── overlays/kind/      Uses locally built images instead of the published ones
├── kind-up.ps1         Create the cluster and deploy (Windows)
└── kind-up.sh          Create the cluster and deploy (macOS / Linux)
```

```mermaid
flowchart LR
    Client -->|"port-forward :8080"| WebSvc["Service web"]
    WebSvc --> WebPod["web pod: nginx"]
    WebPod -->|"/api/"| ApiSvc["Service api :8081"]
    ApiSvc --> ApiPod["api pod: Spring Boot"]
    ApiPod --> DbSvc["Service db (headless)"]
    DbSvc --> DbPod["db-0: PostgreSQL + volume"]
```

### Run it locally

Docker must be running, and `kind` and `kubectl` must be installed (Windows: `winget install Kubernetes.kind Kubernetes.kubectl`, then open a new terminal). Stop the Compose stack first (`docker compose down`), because both use port 8080.

```
# Windows PowerShell
.\deploy\k8s\kind-up.ps1

# macOS / Linux
./deploy/k8s/kind-up.sh
```

The first run takes a few minutes. The script:

1. creates a kind cluster named `pulsewatch` (it reuses an existing one),
2. builds the API and web images from this checkout and loads them into the cluster,
3. creates the `pulsewatch-secrets` Secret with a random database password and JWT secret (it keeps an existing one),
4. applies `deploy/k8s/overlays/kind` and waits until the database, API and web app are ready.

Then open the app through a port-forward:

```
kubectl --context kind-pulsewatch -n pulsewatch port-forward svc/web 8080:8080
```

Browse to **http://localhost:8080**. Running the script again rebuilds the images and restarts the API and web pods. To remove everything:

```
kind delete cluster --name pulsewatch
```

### Design notes

- **Secrets are not in git.** The Deployments read them from a Secret named `pulsewatch-secrets` (keys `postgres-password` and `jwt-secret`). On another cluster, create it yourself:
  ```
  kubectl create namespace pulsewatch
  kubectl -n pulsewatch create secret generic pulsewatch-secrets --from-literal=postgres-password=<password> --from-literal=jwt-secret=<at least 32 random characters>
  kubectl apply -k deploy/k8s/base
  ```
  The base uses the published images (`ghcr.io/ababitsbence/pulsewatch-api` and `pulsewatch-web`, tag `latest`). An overlay can pin a tag with Kustomize's `images:` field.
- **The API runs a single replica**, updated with the `Recreate` strategy, because the scheduler keeps its state in memory and a second replica would run every check twice (see issue #20).
- **The API waits for the database** in an init container. Without it, the API exits at startup when it cannot connect and Kubernetes has to restart it.
- **Hardening:** every container runs as a non-root user with all capabilities dropped and no privilege escalation. The API and web containers also have a read-only root filesystem, with a temporary directory mounted on `/tmp`. All containers have resource requests and limits.
- **Tested in CI:** the job **Kubernetes smoke test** runs `deploy/k8s/kind-up.sh` on a fresh kind cluster, then registers a user, logs in and creates a monitor through the web Service, waits for the first stored check result, checks that no container has restarted, and finally deletes the database pod to verify that the account survives (persistent volume).
- **Probes:** the API uses the Spring Boot liveness and readiness endpoints (`/actuator/health/liveness` and `/actuator/health/readiness`), the database uses `pg_isready`, and the web app checks `/`.
- **Not included yet:** Prometheus and Grafana in the cluster and an Ingress.
- **Image versions:** Dependabot does not update Kubernetes manifests, so the PostgreSQL version in `deploy/k8s/base` is kept in sync with `compose.yaml` by hand.
## Architecture

```mermaid
flowchart LR
    Browser -->|"HTTP :8080"| Web["web: nginx + React app"]
    Web -->|"/api/ proxied"| API["api: Spring Boot, port 8081"]
    API --> DB[("PostgreSQL")]
    API -->|"scheduled HTTP and TCP checks"| Targets["Monitored endpoints"]
    Prom["prometheus: port 9090"] -->|"scrape /actuator/prometheus"| API
    Graf["grafana: port 3001"] -->|"PromQL queries"| Prom
```

The browser only talks to nginx. nginx serves the built React app and forwards `/api/` to the Spring Boot API, which stores users, monitors and check results in PostgreSQL and runs the scheduled checks against the monitored endpoints.

## Project Structure

```
pulsewatch-uptime-monitor/
├── .github/            CI and image publishing workflows (GitHub Actions), Dependabot config
├── backend/            Spring Boot API (Dockerfile, Maven wrapper, tests)
├── frontend/           React dashboard (Vite, nginx image)
├── deploy/             Prometheus and Grafana config, Kubernetes manifests (Kustomize)
├── docs/               Screenshots
├── .env.example        Template for the .env file
├── compose.yaml        API, web app, PostgreSQL, Prometheus and Grafana
├── run.ps1             Start the stack (Windows)
├── run.sh              Start the stack (macOS / Linux)
└── README.md
```

## Roadmap

- [x] Project skeleton and Docker image
- [x] JWT authentication
- [x] Monitor management API
- [x] Health check engine and scheduler
- [x] SSRF protection
- [x] React dashboard
- [x] Docker Compose stack with run scripts
- [x] CI: tests, image build and Compose smoke test
- [x] Prometheus metrics and Grafana dashboard
- [x] CI: image publishing (GHCR) and vulnerability scan
- [x] Kubernetes manifests (Kustomize) and local kind setup
- [x] Kubernetes smoke test on kind in CI
- [x] Coverage reports in CI (JaCoCo, Vitest)

Further ideas are tracked as GitHub Issues.

## License

This project was built as a personal portfolio piece and is not licensed for production use.