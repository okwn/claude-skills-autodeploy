# Node.js Application Deployment Playbook

This playbook guides Claude through deploying a Node.js application.

## When to Use This Playbook

Use when project has:
- `package.json` with Node.js dependencies
- No `Dockerfile` (nixpacks handles the build)
- Single service (not multi-container)

## Step 1: Inspect the Project

Claude MUST read and analyze:

### Required Files

```bash
cat package.json
cat .env.example 2>/dev/null || echo "No .env.example found"
```

### Analysis Checklist

```javascript
// From package.json
{
  "name": "my-app",                    // → metadata.name
  "engines": { "node": ">=18" },      // → runtime.version
  "scripts": {
    "build": "npm run build",         // → build.buildCommand
    "start": "node dist/index.js"     // → build.startCommand
  },
  "dependencies": { ... }              // → Required env vars hints
}
```

### Detection Output

```
Project Type: SourceApp
Language: node
Version: 18 (from engines.node)
Package Manager: npm
Build Command: npm run build
Start Command: node dist/index.js
Port: 3000 (default, verify from start script)
```

## Step 2: Identify Requirements

### Environment Variables

Look in:
- `package.json` dependencies for hints
- `.env.example` for explicit vars
- Code for `process.env.*` references

### Common Node.js Env Vars

| Variable | Description | Required |
|----------|-------------|----------|
| `NODE_ENV` | Environment | ✅ |
| `PORT` | HTTP port | If custom |
| `DATABASE_URL` | Database connection | If applicable |
| `JWT_SECRET` | Auth secret | If applicable |
| `REDIS_URL` | Cache connection | If applicable |

## Step 3: Generate Manifest

### Minimal Manifest (Node.js API)

```yaml
apiVersion: deploy-intent/v1
kind: SourceApp

metadata:
  name: express-api
  description: REST API service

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
    restartPolicy: unless-stopped

  targets:
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}
```

### Complete Manifest (with secrets and domain)

```yaml
apiVersion: deploy-intent/v1
kind: SourceApp

metadata:
  name: express-api
  description: REST API service
  version: 1.0.0
  owner: backend-team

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

## Step 4: Execute Deployment

### MCP Call Sequence

```typescript
// 1. List projects to verify
const { projects } = await server.handleToolCall('list_projects', {})

// 2. Create application
const app = await server.handleToolCall('create_application_public_repo', {
  projectId: 'proj_xxx',
  name: 'express-api',
  repository: 'owner/express-api',
  branch: 'main',
  buildStrategy: 'nixpacks',
  port: 3000
})

// 3. Set environment variables
await server.handleToolCall('bulk_set_envs', {
  applicationId: app.application.id,
  envVars: [
    { key: 'NODE_ENV', value: 'production' },
    { key: 'DATABASE_URL', value: '${DATABASE_URL}', isSecret: true }
  ]
})

// 4. Assign domain (if configured)
await server.handleToolCall('assign_domain', {
  applicationId: app.application.id,
  fqdn: 'api.example.com',
  https: true
})

// 5. Trigger deployment
const deployment = await server.handleToolCall('trigger_deploy', {
  applicationId: app.application.id
})
```

## Step 5: Verify Deployment

### Wait for Completion

```typescript
async function waitForNodeDeploy(appId: string) {
  // Poll for 5 minutes
  for (let i = 0; i < 30; i++) {
    await sleep(10000)  // 10 second intervals

    const status = await server.handleToolCall('get_deployment_status', {
      applicationId: appId
    })

    if (status.deployment.status === 'completed') {
      return verifyHealth('https://api.example.com/health')
    }
    if (status.deployment.status === 'failed') {
      const logs = await server.handleToolCall('get_logs', { applicationId: appId })
      throw new Error(`Deployment failed: ${logs}`)
    }
  }
  throw new Error('Deployment timed out')
}
```

## Common Node.js Issues

| Issue | Cause | Solution |
|-------|-------|----------|
| `Cannot find module 'express'` | Missing dependency | Check package.json |
| `Port already in use` | Port conflict | Change PORT env var |
| `EACCES permission denied` | Running as root | Use non-root user |
| `Segmentation fault` | Memory issue | Increase memory limit |

## What Claude Must Never Do

1. **Deploy without inspecting package.json**
2. **Skip health check configuration**
3. **Assume default port without reading code**
4. **Deploy with missing secrets**

## Rollback Procedure

```
If deployment fails:

1. Get logs: get_logs(applicationId)
2. Identify error from logs
3. Fix issue in code or config
4. Push fix to repository
5. Trigger new deployment: trigger_deploy(applicationId, { forceRebuild: true })

If critical failure:
1. User confirms rollback
2. Trigger previous deployment via platform dashboard
```
