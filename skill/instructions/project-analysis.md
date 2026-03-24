# Project Analysis Instructions

This document teaches Claude how to inspect a local project to determine its deployment requirements.

## Analysis Workflow

```
┌─────────────────────────────────────────────────────────────┐
│  1. Read package.json (or equivalent)                        │
│     → What language? What package manager?                    │
│     → What scripts exist?                                     │
│     → What dependencies are required?                         │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  2. Check for Dockerfile                                      │
│     → Exists? Custom build needed                            │
│     → What port does it expose?                              │
│     → Any build arguments?                                   │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  3. Check for docker-compose.yml                              │
│     → Multi-container app?                                   │
│     → What services? What ports?                             │
│     → What volumes? What networks?                           │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  4. Check for nixpacks.toml or Procfile                      │
│     → Explicit buildpack configuration?                       │
│     → Custom build/start commands?                            │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  5. Check .env.example                                       │
│     → What environment variables are needed?                 │
│     → Which are secrets?                                     │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
                    ┌─────────────────────┐
                    │  Detection Result   │
                    │  + Requirements     │
                    └─────────────────────┘
```

## Step 1: Analyze package.json (or equivalent)

### For Node.js Projects

Read `package.json` and extract:

```json
{
  "name": "my-app",
  "engines": { "node": ">=18" },
  "scripts": {
    "dev": "next dev",
    "build": "next build",
    "start": "next start",
    "preview": "npm run build && npm run start"
  },
  "dependencies": {
    "express": "^4.18.0",
    "next": "^14.0.0"
  }
}
```

**What Claude learns:**

| Field | Value | Deployment Implication |
|-------|-------|----------------------|
| `engines.node` | `>=18` | Node 18+ runtime needed |
| `scripts.build` | `next build` | Build command is `npm run build` |
| `scripts.start` | `next start` | Start command is `npm start` |
| `express` | dependency | Node.js framework, likely API |
| `next` | dependency | Next.js (may need SSR or static export config) |

### For Python Projects

Check for `requirements.txt`, `Pipfile`, or `pyproject.toml`:

```txt
# requirements.txt
fastapi==0.104.0
uvicorn[standard]==0.24.0
psycopg2-binary==2.9.9
```

**What Claude learns:**

| Field | Value | Deployment Implication |
|-------|-------|----------------------|
| `fastapi` | dependency | Python API framework |
| `uvicorn` | dependency | ASGI server needed |
| `psycopg2` | dependency | PostgreSQL driver needed |

### For Other Languages

Check for language-specific files:

| Language | Files to Check |
|----------|--------------|
| Go | `go.mod`, `main.go` |
| Rust | `Cargo.toml` |
| Ruby | `Gemfile` |
| PHP | `composer.json`, `index.php` |
| Java | `pom.xml`, `build.gradle` |

## Step 2: Check for Dockerfile

### If Dockerfile Exists

Read the Dockerfile and look for:

```dockerfile
FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build
EXPOSE 3000
CMD ["node", "dist/index.js"]
```

**What Claude learns:**

| Element | Value | Deployment Implication |
|---------|-------|----------------------|
| `FROM` | `node:18-alpine` | Node 18 runtime |
| `EXPOSE` | `3000` | Container port is 3000 |
| `CMD` | `node dist/index.js` | Start command |

### Dockerfile Detection Checklist

- [ ] What base image?
- [ ] What port is exposed?
- [ ] Are there build arguments?
- [ ] What's the entry point?
- [ ] Are there multi-stage builds?
- [ ] Is it production-ready (multi-stage, no dev deps)?

## Step 3: Check for Docker Compose

### If docker-compose.yml Exists

```yaml
version: '3.8'
services:
  web:
    build: .
    ports:
      - "3000:3000"
    environment:
      - NODE_ENV=production
    depends_on:
      - db
  db:
    image: postgres:15
    volumes:
      - postgres_data:/var/lib/postgresql/data
volumes:
  postgres_data:
```

**What Claude learns:**

| Element | Value | Deployment Implication |
|---------|-------|----------------------|
| `services` | `web`, `db` | Two-service app |
| `web.ports` | `3000:3000` | HTTP on port 3000 |
| `web.depends_on` | `db` | Database dependency |
| `db.image` | `postgres:15` | External PostgreSQL |
| `volumes` | `postgres_data` | Persistent storage |

### Compose Detection Checklist

- [ ] How many services?
- [ ] Which are built vs prebuilt images?
- [ ] What ports are exposed?
- [ ] What environment variables are needed?
- [ ] What volumes are required?
- [ ] Any external dependencies (databases, caches)?

## Step 4: Check Build Configuration

### Nixpacks (nixpacks.toml)

```toml
[nixpacks]
build_plan = """
  - nixpkgs#nodejs_18
  - nixpkgs#yarn
"""
start_cmd = "./start.sh"
```

### Heroku (Procfile)

```procfile
web: npm start
worker: node worker.js
```

## Step 5: Check Environment Variables

### .env.example

```bash
# Required
DATABASE_URL=postgresql://user:pass@host:5432/db
JWT_SECRET=your-secret-key

# Optional
LOG_LEVEL=info
PORT=3000
```

### What Claude Should Identify

| Category | Variables | Action |
|----------|-----------|--------|
| Required secrets | `DATABASE_URL`, `JWT_SECRET` | Warn if not in manifest |
| Configurable | `LOG_LEVEL`, `PORT` | Include with defaults |
| Build-time | `NODE_ENV=production` | Set during build |

## Detection Result Format

After analysis, Claude should produce:

```typescript
interface DetectionResult {
  projectType: 'static' | 'source' | 'dockerfile' | 'compose'
  language: string
  packageManager: string
  buildCommand?: string
  startCommand?: string
  port?: number
  healthCheckPath?: string
  requiredEnvVars: string[]
  missingSecrets: string[]
  warnings: string[]
}
```

## Example: Complete Analysis

**Input**: A Next.js project with the following files

**package.json**:
```json
{
  "name": "my-app",
  "scripts": {
    "dev": "next dev",
    "build": "next build",
    "start": "next start"
  },
  "dependencies": {
    "next": "^14.0.0",
    "react": "^18.0.0"
  }
}
```

**Analysis Result**:
```
Project Type: source (Next.js with nixpacks)
Language: node
Version: 18 (default if not specified)
Package Manager: npm
Build Command: npm run build
Start Command: npm start
Port: 3000 (Next.js default)
Health Check: / (or /api/health)
Required EnvVars: NODE_ENV, PORT
Warnings:
  - No .env.example found; assume all env vars are secrets
  - No health check endpoint explicitly defined
  - No custom domain specified
```

## What Claude Must Never Do

1. **Assume** a port without reading the code/config
2. **Skip** reading Dockerfile when it exists
3. **Deploy** without checking for required env vars
4. **Ignore** build failures in source-based deployments
5. **Assume** the app is production-ready without health checks

## Next Steps

After analysis, proceed to [deploy-planning.md](deploy-planning.md) to create the deployment manifest.
