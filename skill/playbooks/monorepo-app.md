# Monorepo Application Deployment Playbook

This playbook guides Claude through deploying a package within a monorepo.

## When to Use This Playbook

Use when project has:
- `package.json` at root with `workspaces` field
- Sub-packages in `packages/` or `apps/` directories
- Turbo/pnpm/npm workspaces configuration
- Multiple services that may be deployed independently

## Step 1: Inspect the Project

### Required Files

```bash
cat package.json
ls packages/ 2>/dev/null || ls apps/ 2>/dev/null
cat turbo.json 2>/dev/null || cat pnpm-workspace.yaml 2>/dev/null || echo "No workspace config"
```

### Monorepo Structure Indicators

| Pattern | Workspace Type |
|---------|---------------|
| `"workspaces": ["packages/*"]` | npm workspaces |
| `pnpm-workspace.yaml` with `packages:` | pnpm workspaces |
| `turbo.json` with `$schema` | Turbo |
| `packages/api`, `apps/web` | Turborepo/PNPM |

### Detection Output

```
Project Type: SourceApp (from monorepo sub-package)
Monorepo Root: ./
Sub-package: packages/api
Workspace Type: pnpm
Language: node
Version: 18
Build Tool: turbo
Deploy Path: packages/api
```

## Step 2: Identify Sub-package to Deploy

Ask the user: **"Which sub-package would you like to deploy?"**

Common options:
- `packages/api` — Backend API service
- `apps/web` — Frontend application
- `apps/worker` — Background worker

## Step 3: Check Sub-package Structure

```bash
cat packages/api/package.json
ls packages/api/
```

Verify:
- `engines.node` version
- Build script (`buildCommand`)
- Start script (`startCommand`)
- Dependencies (express, next, etc.)

## Step 4: Generate Manifest

### Complete Manifest (Monorepo API)

```yaml
apiVersion: deploy-intent/v1
kind: SourceApp

metadata:
  name: monorepo-api
  description: API package from monorepo
  version: 1.0.0
  owner: platform-team

spec:
  source:
    provider: github
    repository: owner/my-app
    branch: main
    path: /packages/api          # Monorepo subdirectory

  runtime:
    language: node
    version: "18"
    packageManager: npm

  build:
    strategy: nixpacks
    installCommand: npm install -w packages/api
    buildCommand: npm run build -w packages/api
    startCommand: npm run start -w packages/api

  runtimeConfig:
    port: 4000
    visibility: public
    healthCheck:
      type: http
      path: /health
      intervalSeconds: 30
      timeoutSeconds: 5
      retries: 3
      startPeriodSeconds: 15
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
      value: "4000"

  secrets:
    - key: DATABASE_URL
      placeholder: ${DATABASE_URL}
      description: PostgreSQL connection string

  targets:
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}
      environment: production
    - platform: dokploy
      projectId: ${DOKPLOY_PROJECT_ID}
      environment: production

  verification:
    enabled: true
    type: http
    url: https://api.example.com/health
    expectedStatus: 200
```

### Reference Manifests

Full manifest examples are available in `shared/examples/`:
- `shared/examples/express-api.yaml` — Node.js source app
- `shared/examples/static-frontend.yaml` — Static site
- `shared/examples/compose-multi-service.yaml` — Multi-service compose
- `shared/examples/next-express-app.yaml` — Fullstack monorepo (Next.js + API)

## Step 5: Execute Deployment

### MCP Call Sequence (Coolify)

```typescript
// 1. Detect project type
const detection = await server.handleToolCall('detect_project_type', {
  projectPath: '/path/to/monorepo/packages/api'
})

// 2. List projects
const { projects } = await server.handleToolCall('list_projects', {})

// 3. Create application
const app = await server.handleToolCall('create_application_public_repo', {
  projectId: 'proj_xxx',
  name: 'monorepo-api',
  repository: 'owner/my-app',
  branch: 'main',
  buildStrategy: 'nixpacks',
  port: 4000,
  baseDirectory: '/packages/api',
  buildCommand: 'npm run build -w packages/api',
  startCommand: 'npm run start -w packages/api'
})

// 4. Set environment variables
await server.handleToolCall('bulk_set_envs', {
  applicationId: app.application.id,
  envVars: [
    { key: 'NODE_ENV', value: 'production' },
    { key: 'DATABASE_URL', value: '${DATABASE_URL}', isSecret: true }
  ]
})

// 5. Assign domain
await server.handleToolCall('assign_domain', {
  applicationId: app.application.id,
  fqdn: 'api.example.com',
  https: true
})

// 6. Trigger deployment
const deployment = await server.handleToolCall('trigger_deploy', {
  applicationId: app.application.id
})
```

## Common Monorepo Issues

| Issue | Cause | Solution |
|-------|-------|----------|
| `Workspace not found` | Wrong package name with `-w` | Use correct package path: `packages/api` |
| `Module not found` | Missing workspace install | Add `installCommand: npm install -w packages/api` |
| Build affects wrong package | Turbo builds all packages | Use `buildCommand: turbo run build --filter=api` |
| Port conflict | Multiple packages same port | Set unique `PORT` per package |

## What Claude Must Never Do

1. **Deploy the root package** — always deploy a specific sub-package
2. **Skip the `baseDirectory`** — must specify path within monorepo
3. **Deploy without workspace install** — monorepo deps are at root
4. **Assume build commands** — workspaces may need `-w package-name` flag
