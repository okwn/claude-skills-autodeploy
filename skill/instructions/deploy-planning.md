# Deploy Planning Instructions

This document teaches Claude how to create a `deploy.intent.yaml` manifest from project analysis.

## Planning Workflow

```
┌─────────────────────────────────────────────────────────────┐
│  1. Determine deployment kind                               │
│     static | source | dockerfile | dockerimage | compose   │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  2. Determine build strategy                               │
│     nixpacks | heroku-buildpacks | dockerfile | prebuilt   │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  3. Map project details to manifest fields                 │
│     source, runtime, build, runtimeConfig, etc.           │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  4. Identify secrets and warn if missing                   │
│     Any ${VARIABLE} patterns found?                         │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  5. Add domain and SSL config (if provided)                 │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
                    ┌─────────────────────┐
                    │  deploy.intent.yaml  │
                    └─────────────────────┘
```

## Step 1: Determine Deployment Kind

Based on project analysis, select the appropriate `kind`:

| Kind | When to Use | Example |
|------|-------------|---------|
| `StaticSite` | Pre-built static content (no server) | Vite build output, Gatsby, Eleventy |
| `SourceApp` | Dynamic app built from source | Node.js API, Python Flask, Go app |
| `DockerfileApp` | App with custom Dockerfile | Any project with Dockerfile |
| `DockerImageApp` | Prebuilt container image | External images, microservices |
| `ComposeApp` | Multi-container stack | Full-stack apps, databases |

### Kind Selection Examples

```
Project: Next.js app with `npm run build` output to /dist
Kind: StaticSite (if using next export) OR SourceApp (if SSR)

Project: Express API with no Dockerfile
Kind: SourceApp (nixpacks will auto-detect Node.js)

Project: Any project with Dockerfile in root
Kind: DockerfileApp

Project: docker-compose.yml with multiple services
Kind: ComposeApp
```

## Step 2: Determine Build Strategy

| Strategy | Use When | Platform Support |
|----------|----------|-----------------|
| `nixpacks` | Source code, auto-detect runtime | Coolify ✅, Dokploy ✅ |
| `heroku-buildpacks` | Legacy Heroku-style builds | Coolify ✅, Dokploy ❌ |
| `dockerfile` | Custom Dockerfile exists | Coolify ✅, Dokploy ✅ |
| `prebuilt` | No build needed, just run image | Coolify ✅, Dokploy ✅ |

### Strategy Selection Examples

```
Project: Node.js with package.json, no Dockerfile
Strategy: nixpacks (automatic detection)

Project: Python with requirements.txt, no Dockerfile
Strategy: nixpacks (automatic detection)

Project: Any project with Dockerfile
Strategy: dockerfile

Project: External image (nginx:latest)
Strategy: prebuilt
```

## Step 3: Map to Manifest Fields

### Minimal Manifest for Source App

```yaml
apiVersion: deploy-intent/v1
kind: SourceApp

metadata:
  name: my-app                    # from package.json name (kebab-case)
  description: My application     # optional

spec:
  source:
    provider: github              # usually github
    repository: owner/repo       # REQUIRED
    branch: main                  # default: main

  runtime:
    language: node                # from analysis
    version: "18"                # from package.json engines or default
    packageManager: npm          # from analysis

  build:
    strategy: nixpacks            # default for source apps
    buildCommand: npm run build  # from package.json scripts
    startCommand: npm start      # from package.json scripts

  runtimeConfig:
    port: 3000                   # from analysis or default
    visibility: public            # default

  targets:
    - platform: coolify           # or dokploy
      projectId: ${COOLIFY_PROJECT_ID}
```

### Full Manifest with Domains and Secrets

```yaml
apiVersion: deploy-intent/v1
kind: SourceApp

metadata:
  name: express-api
  description: REST API service
  version: 1.0.0
  owner: platform-team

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
    startCommand: npm start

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
    restartPolicy: unless-stopped

  domains:
    - fqdn: api.example.com
      https: true

  env:
    - key: NODE_ENV
      value: production
    - key: PORT
      value: "3000"

  secrets:
    - key: DATABASE_URL
      placeholder: ${DATABASE_URL}
      description: PostgreSQL connection string
    - key: JWT_SECRET
      placeholder: ${JWT_SECRET}
      description: JWT signing secret

  targets:
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}

  verification:
    enabled: true
    type: http
    url: https://api.example.com/health
    expectedStatus: 200
```

## Step 4: Identify Secrets

### Secret Detection

Look for these patterns in project files:

| Pattern | Likely Secret | Action |
|---------|--------------|--------|
| `DATABASE_URL=` | Database connection | Add to secrets |
| `JWT_SECRET=` | JWT signing key | Add to secrets |
| `API_KEY=` | External API key | Add to secrets |
| `PASSWORD=` | Password | Add to secrets |
| `SECRET=` | Generic secret | Add to secrets |

### Secret Warning Template

```
⚠️  Secrets Detected But Not Configured

The following secrets are referenced in this project but are not in the deployment manifest:

- DATABASE_URL (referenced in .env.example)
- JWT_SECRET (referenced in .env.example)

Before deploying, you must:
1. Add these to your platform's secret storage
2. Set the values in the deployment manifest with ${VARIABLE_NAME}
3. Or provide them during deployment

Deploying without these secrets may cause runtime failures.
```

## Step 5: Domain and SSL Configuration

### When Domain Is Provided

```yaml
domains:
  - fqdn: app.example.com
    https: true
```

### When Domain Is NOT Provided

Claude should warn:
```
ℹ️  No Custom Domain Configured

This deployment will use the default domain provided by your platform.
To add a custom domain:
1. Update the manifest with your domain in spec.domains
2. Configure DNS (A record or CNAME)
3. SSL certificates will be automatically provisioned
```

## Manifest Generation Examples

### Static Site (Vite)

```yaml
apiVersion: deploy-intent/v1
kind: StaticSite

metadata:
  name: marketing-site
  description: Marketing website

spec:
  source:
    provider: github
    repository: owner/marketing-site
    branch: main

  runtime:
    language: node
    packageManager: npm

  build:
    strategy: nixpacks
    buildCommand: npm run build

  runtimeConfig:
    port: 3000
    visibility: public

  targets:
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}
```

### Docker Compose Stack

```yaml
apiVersion: deploy-intent/v1
kind: ComposeApp

metadata:
  name: fullstack-app
  description: Full-stack application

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

  targets:
    - platform: dokploy
      projectId: ${DOKPLOY_PROJECT_ID}
```

## What Claude Must Never Do

1. **Generate manifest without inspecting project** - Always analyze first
2. **Use hardcoded secrets** - Use `${PLACEHOLDER}` pattern
3. **Skip health check** - Always include unless explicitly not needed
4. **Deploy to wrong environment** - Default to production if not specified
5. **Ignore platform limitations** - Check Coolify vs Dokploy support

## Next Steps

1. Review generated manifest with user
2. Ask about missing secrets or domains
3. Proceed to platform-specific deployment
4. See [post-deploy-verification.md](post-deploy-verification.md)
