# Skill Workflow Examples

This directory contains example conversations demonstrating the autodeploy skill workflow.

## Example 1: Node.js API Deployment

**User Request:**
> "Deploy my Express API to production. It connects to PostgreSQL and uses Redis for caching."

**Skill Response:**

```
Analyzing project...

Project Type: SourceApp
Language: node
Version: 18 (from engines.node)
Package Manager: npm
Build Command: npm run build
Start Command: node dist/index.js
Port: 3000 (default)

Environment Variables Detected:
- DATABASE_URL (required, secret)
- REDIS_URL (required, secret)
- NODE_ENV (production)

Health Check: /health endpoint recommended

Deploying to: Coolify (default for Node.js with Nixpacks)

Generating manifest...
```

**Generated Manifest:**

```yaml
apiVersion: deploy-intent/v1
kind: SourceApp

metadata:
  name: express-api
  description: REST API with PostgreSQL and Redis

spec:
  source:
    provider: github
    repository: owner/express-api
    branch: main

  runtime:
    language: node
    version: "18"
    packageManager: npm

  build:
    strategy: nixpacks
    buildCommand: npm run build
    startCommand: node dist/index.js

  runtimeConfig:
    port: 3000
    visibility: public
    healthCheck:
      type: http
      path: /health
      intervalSeconds: 30
      timeoutSeconds: 5
      retries: 3
    resources:
      memoryLimit: 512m
      cpuLimit: "0.5"

  secrets:
    - key: DATABASE_URL
      placeholder: ${DATABASE_URL}
      description: PostgreSQL connection string
    - key: REDIS_URL
      placeholder: ${REDIS_URL}
      description: Redis connection string

  targets:
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}
```

---

## Example 2: Static Site Deployment

**User Request:**
> "I have a Vite + React app in the `web` folder. Build it and deploy at app.example.com."

**Skill Response:**

```
Inspecting project...

Project Type: StaticSite
Framework: Vite
Output Directory: dist
Build Command: npm run build
Preview Command: npm run preview
Port: 3000

Detected Environment Variables:
- VITE_API_URL (if applicable)

Generating manifest...
```

**Generated Manifest:**

```yaml
apiVersion: deploy-intent/v1
kind: StaticSite

metadata:
  name: marketing-site
  description: Vite + React marketing site

spec:
  source:
    provider: github
    repository: owner/monorepo
    branch: main
    path: /web

  runtime:
    language: node
    packageManager: npm

  build:
    strategy: nixpacks
    buildCommand: npm run build

  runtimeConfig:
    port: 3000
    visibility: public

  domains:
    - fqdn: app.example.com
      https: true

  targets:
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}
```

---

## Example 3: Docker Compose Stack

**User Request:**
> "Deploy this Docker Compose stack. It has a Next.js app, PostgreSQL, and Redis."

**Skill Response:**

```
Inspecting docker-compose.yml...

Services detected:
- web (Next.js app, port 3000, needs build)
- postgres (PostgreSQL 15, external)
- redis (Redis 7, external)

Dependencies: web → postgres, redis

⚠️  External Services Warning:
This stack depends on PostgreSQL and Redis which are NOT managed
by the deployment manifest. You must:
1. Have these running externally
2. Provide DATABASE_URL and REDIS_URL via secrets

Generating manifest...
```

**Generated Manifest:**

```yaml
apiVersion: deploy-intent/v1
kind: ComposeApp

metadata:
  name: fullstack-app
  description: Next.js with PostgreSQL and Redis

spec:
  source:
    provider: github
    repository: owner/fullstack-app
    branch: main

  runtime:
    language: docker

  compose:
    file: ./docker-compose.yml

  runtimeConfig:
    visibility: public
    restartPolicy: unless-stopped

  volumes:
    - name: postgres_data
      type: volume
      path: /var/lib/postgresql/data

  secrets:
    - key: DATABASE_URL
      placeholder: ${DATABASE_URL}
      description: PostgreSQL connection (provided externally)
    - key: REDIS_URL
      placeholder: ${REDIS_URL}
      description: Redis connection (provided externally)

  targets:
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}
```

---

## Example 4: Dockerfile Deployment

**User Request:**
> "My Go service has a Dockerfile in ./api/Dockerfile.prod. Deploy it."

**Skill Response:**

```
Inspecting Dockerfile...

Base Image: golang:1.21-alpine
Exposed Port: 8080
Multi-stage build: Yes
Non-root user: No (running as root - consider adding USER)

Analyzing project...

Project Type: DockerfileApp
Language: go
Dockerfile: ./api/Dockerfile.prod
Build Context: ./api
Exposed Port: 8080

Generating manifest...
```

**Generated Manifest:**

```yaml
apiVersion: deploy-intent/v1
kind: DockerfileApp

metadata:
  name: go-api
  description: Go service with custom Dockerfile

spec:
  source:
    provider: github
    repository: owner/monorepo
    branch: main
    path: /api

  runtime:
    language: docker

  build:
    strategy: dockerfile
    dockerfile: ./api/Dockerfile.prod
    context: ./api

  runtimeConfig:
    port: 8080
    visibility: public
    healthCheck:
      type: http
      path: /health
      intervalSeconds: 30
      timeoutSeconds: 5
      retries: 3

  targets:
    - platform: dokploy
      projectId: ${DOKPLOY_PROJECT_ID}
```

---

## Example 5: Failure Recovery

**User Request:**
> "The deployment failed. The logs say 'ECONNREFUSED' on DATABASE_URL."

**Skill Response:**

```
Diagnosis: Database connection refused

Possible causes:
1. DATABASE_URL not set (secret missing)
2. DATABASE_URL points to wrong host
3. Database server not running
4. Firewall blocking connection

Checking current configuration...

DATABASE_URL is set as secret placeholder: ${DATABASE_URL}

⚠️  Secret Not Populated:
The DATABASE_URL secret placeholder exists, but the actual
value is not set in the platform's secret storage.

Action Required:
1. Go to Coolify/Dokploy dashboard
2. Navigate to application → Secrets
3. Set DATABASE_URL to your PostgreSQL connection string
   Example: postgresql://user:pass@host:5432/dbname

4. After setting, trigger redeploy:
   trigger_deploy(applicationId, { forceRebuild: false })

Would you like me to help you set up an external database, or do you
have an existing PostgreSQL instance to connect to?
```

---

## Example 6: Platform Selection

**User Request:**
> "I want to deploy a PHP Laravel app. What should I use?"

**Skill Response:**

```
Analyzing requirements...

Project Type: PHP Laravel
Server Resources: Unknown
GitHub: Yes
Database: PostgreSQL (built-in managed)
Docker-in-Docker: Not needed
Memory Requirements: 512MB+ for Laravel

Recommendation: Dokploy

Rationale:
- Native PHP support via Dockerfile
- Built-in managed PostgreSQL (no external service needed)
- Persistent volumes for Laravel storage
- GitHub integration for auto-deploy

Alternative: Coolify
- Use if server has < 512MB RAM
- Requires external database setup

Do you want me to proceed with Dokploy, or do you have
specific server constraints I should consider?
```

---

## Example 7: Health Check Configuration

**User Request:**
> "My app doesn't have a /health endpoint. What should I do?"

**Skill Response:**

```
Analysis:
- App: Node.js Express API
- Port: 3000
- No /health endpoint found in routes

Options:

1. Add /health endpoint (Recommended)
   Add to your Express app:

   app.get('/health', (req, res) => {
     res.status(200).json({ status: 'ok' })
   })

2. Use TCP health check (alternative)
   Configure in manifest:

   runtimeConfig:
     healthCheck:
       type: tcp
       port: 3000
       intervalSeconds: 30

3. Use command health check (fallback)
   runtimeConfig:
     healthCheck:
       type: command
       command: ["curl", "-f", "http://localhost:3000"]
       intervalSeconds: 30

Which option would you prefer? Option 1 is recommended as it gives
you visibility into app health beyond just port availability.
```
