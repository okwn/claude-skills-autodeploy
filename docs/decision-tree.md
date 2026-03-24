# Decision Tree: Coolify vs Dokploy

Use this decision tree when a user wants to deploy an application and you need to choose the right platform.

## Quick Decision

```
Is the project already on GitHub?
│
├── YES → Coolify or Dokploy (both integrate with GitHub)
│
└── NO → Dokploy (supports raw ZIP upload, Docker Compose prebuilt)
```

## Platform Selection Flowchart

```
START: What type of project?
│
├─► Static Site (HTML/CSS/JS only)
│   └─► Coolify (simpler, built-in nginx, lower resource usage)
│
├─► Node.js / Python / Go / Rust (source code, no Dockerfile)
│   │
│   └─► Does it need Nixpacks support?
│       │
│       ├─► YES (complex deps, special runtimes) → Coolify
│       │   (better Nixpacks integration)
│       │
│       └─► NO (simple deps) → Dokploy (simpler setup)
│
├─► Dockerfile-based deployment
│   │
│   ├─► Need docker-in-docker (DinD)? → Dokploy
│   │   (native Docker support, root full access)
│   │
│   └─► Standard Docker → Either works
│       (check other factors below)
│
├─► Docker Compose (multi-container)
│   │
│   ├─► Production-grade (PostgreSQL, Redis, queue)?
│   │   └─► Dokploy (persistent volumes, better for stateful)
│   │
│   └─► Development/simple → Coolify
│
└─► Prebuilt Image (just pull and run)
    └─► Dokploy (native Docker image support)
```

## Multi-Factor Decision Matrix

| Factor | Choose Coolify | Choose Dokploy |
|--------|---------------|----------------|
| **GitHub Integration** | ✅ Native, seamless | ✅ Native, also supports GitLab |
| **Self-Hosted Server** | Limited (Ubuntu 20.04+) | Full support, more flexible |
| **Docker-in-Docker** | ❌ Not supported | ✅ Native support |
| **Root Access Needed** | ❌ No | ✅ Yes |
| **Nixpacks Auto-Detect** | ✅ Excellent | ⚠️ Basic |
| **Docker Compose** | ✅ Supported | ✅ Better (persistent volumes) |
| **Prebuilt Images** | ⚠️ Requires Dockerfile | ✅ Direct `docker run` |
| **Low Memory Server** | ✅ Better (128MB+ OK) | ⚠️ 512MB+ recommended |
| **Database Management** | ⚠️ Limited | ✅ Built-in PostgreSQL, MongoDB, Redis, MySQL |
| **Cost** | Free (self-hosted) | Free (self-hosted) |

## Decision Scenarios

### Scenario 1: Simple Express API

```
Project: Express.js REST API
Server: 2GB RAM VPS
GitHub: Yes
Needs: Node.js, PostgreSQL connection

Decision: Coolify
Reason: Nixpacks handles Node auto-detect, simpler setup for single service
```

### Scenario 2: Monorepo with Multiple Services

```
Project: Monorepo with web (Next.js) + API (Express) + Worker (BullMQ)
Server: 4GB RAM dedicated
GitHub: Yes
Needs: Redis, PostgreSQL, Docker for worker

Decision: Dokploy
Reason: Docker-in-Docker for worker, persistent volumes for databases
```

### Scenario 3: PHP/Laravel Application

```
Project: Laravel PHP app
Server: Shared hosting or cPanel
GitHub: No (ZIP upload)

Decision: Dokploy
Reason: Supports raw ZIP upload, no GitHub required
```

### Scenario 4: Static Marketing Site

```
Project: Vite + React static export
Server: Minimal 512MB VPS
GitHub: Yes

Decision: Coolify
Reason: Lower resource usage, simpler nginx config, sufficient for static
```

### Scenario 5: Prebuilt Docker Image

```
Project: Already have a Docker image on Docker Hub
Server: 1GB RAM VPS
Needs: Just run the container

Decision: Dokploy
Reason: Can directly deploy prebuilt images without Dockerfile
```

## Environment-Based Decision

### High-Resource Server (4GB+ RAM, multi-core)

**Either platform works well.**

If you need:
- Database management tools → Dokploy
- GitHub Actions integration → Coolify
- Docker-in-Docker → Dokploy

### Low-Resource Server (512MB-1GB RAM)

**Coolify** is better optimized for resource constraints.

Avoid Dokploy unless you specifically need:
- Docker-in-Docker
- Database management

## Feature Comparison Detail

### Coolify Advantages

1. **Simpler UI** - More intuitive for beginners
2. **Better Nixpacks** - Auto-detects more runtimes and build configs
3. **Lower memory footprint** - Runs on 128-256MB servers
4. **Instant GitHub deploys** - Native webhook integration
5. **lighter-weight** - Single process, fewer resources

### Dokploy Advantages

1. **Docker-in-Docker** - Full container control
2. **Root access** - Can install system packages
3. **More databases** - PostgreSQL, MongoDB, MySQL, Redis built-in
4. **GitLab support** - Alternative to GitHub
5. **Persistent volumes** - Better for databases and stateful services
6. **Direct image deploy** - No Dockerfile needed for prebuilt images
7. **Better compose** - Production-grade Docker Compose support

## Unknown Platform Handling

When the user hasn't specified a platform and you're analyzing a new project:

```
1. Analyze project type (static, Node, Python, Docker, Compose)
2. Check server resources (low memory → Coolify)
3. Check if GitHub (both) or ZIP upload needed (Dokploy)
4. Check if needs Docker-in-Docker (Dokploy)
5. Check if needs database management (Dokploy)
6. Present recommendation with rationale
7. Ask user to confirm or override
```

## Quick Reference

| Project Type | Recommended Platform |
|--------------|---------------------|
| Static HTML | Coolify |
| Node.js (simple) | Coolify |
| Node.js (complex/DinD) | Dokploy |
| Python | Coolify |
| PHP/Laravel | Dokploy |
| Go/Rust binary | Either |
| Dockerfile | Either |
| Docker Compose (dev) | Coolify |
| Docker Compose (prod) | Dokploy |
| Prebuilt image | Dokploy |
| GitHub → Auto-deploy | Either |
| ZIP upload | Dokploy |

## Red Flags (Switch Platform)

**Switch FROM Coolify TO Dokploy when:**
- Need Docker-in-Docker
- Root access required
- Database management needed
- GitLab instead of GitHub
- Prebuilt image deployment

**Switch FROM Dokploy TO Coolify when:**
- Server has < 512MB RAM
- Only need simple Node/Python deployment
- Nixpacks detection is critical
- Simpler UI preferred
