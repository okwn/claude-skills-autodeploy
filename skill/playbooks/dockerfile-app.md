# Dockerfile Application Deployment Playbook

This playbook guides Claude through deploying an application with a custom Dockerfile.

## When to Use This Playbook

Use when project has:
- `Dockerfile` in root or subdirectory
- Custom build instructions
- Non-standard runtime

## Step 1: Inspect the Project

Claude MUST read and analyze:

### Required Files

```bash
cat Dockerfile
cat Dockerfile.dev 2>/dev/null  # if exists
ls -la docker/ 2>/dev/null    # if exists
```

### Dockerfile Analysis Checklist

```dockerfile
# Example Dockerfile
FROM node:18-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production
COPY . .
RUN npm run build

FROM node:18-alpine AS runner
WORKDIR /app
COPY --from=builder --chown=nodejs:nodejs /app/dist ./dist
COPY --from=builder --chown=nodejs:nodejs /app/node_modules ./node_modules
USER nodejs
EXPOSE 3000
CMD ["node", "dist/index.js"]
```

### Analysis Output

| Element | Value | Manifest Field |
|---------|-------|---------------|
| `FROM node:18-alpine` | Base image | runtime.language: docker |
| Multi-stage build | Yes | Best practice indicator |
| `EXPOSE 3000` | Port 3000 | runtimeConfig.port: 3000 |
| `USER nodejs` | Non-root | Security indicator |
| `CMD` | Start command | (use directly) |

## Step 2: Identify Requirements

### From Dockerfile

- [ ] Base image (determines runtime)
- [ ] Exposed port
- [ ] Build arguments (if any)
- [ ] Environment variables
- [ ] Start command / entrypoint
- [ ] Multi-stage build?

### Common Build Arguments

```dockerfile
ARG NODE_ENV=production
ARG API_URL
```

### Security Checklist

```
✅ Dockerfile Security:
  [ ] Non-root user (USER instruction)
  [ ] Minimal base image (alpine/slim)
  [ ] No secrets in Dockerfile
  [ ] Multi-stage build (for Node)
```

## Step 3: Generate Manifest

### Minimal Manifest (Dockerfile App)

```yaml
apiVersion: deploy-intent/v1
kind: DockerfileApp

metadata:
  name: my-app
  description: Application with custom Dockerfile

spec:
  source:
    provider: github
    repository: owner/my-app
    branch: main

  runtime:
    language: docker

  build:
    strategy: dockerfile
    dockerfile: ./Dockerfile
    context: ./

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

### With Dockerfile in Subdirectory

```yaml
apiVersion: deploy-intent/v1
kind: DockerfileApp

metadata:
  name: api-service
  description: API service

spec:
  source:
    provider: github
    repository: owner/monorepo
    branch: main
    path: /services/api

  runtime:
    language: docker

  build:
    strategy: dockerfile
    dockerfile: ./services/api/Dockerfile
    context: ./services/api

  runtimeConfig:
    port: 4000
    visibility: public

  targets:
    - platform: dokploy
      projectId: ${DOKPLOY_PROJECT_ID}
```

### With Build Arguments

```yaml
apiVersion: deploy-intent/v1
kind: DockerfileApp

metadata:
  name: my-app
  description: Application with build args

spec:
  source:
    provider: github
    repository: owner/my-app
    branch: main

  runtime:
    language: docker

  build:
    strategy: dockerfile
    dockerfile: ./Dockerfile
    context: ./
    args:
      NODE_ENV: production
      API_URL: https://api.example.com

  runtimeConfig:
    port: 3000
    visibility: public

  targets:
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}
```

## Step 4: Execute Deployment

### MCP Call Sequence

```typescript
// 1. Create Dockerfile application
const app = await server.handleToolCall('create_application_dockerfile', {
  projectId: 'proj_xxx',
  name: 'my-app',
  repository: 'owner/my-app',
  branch: 'main',
  dockerfileLocation: './Dockerfile',
  buildArgs: {
    NODE_ENV: 'production'
  },
  port: 3000
})

// 2. Set environment variables
await server.handleToolCall('bulk_set_envs', {
  applicationId: app.application.id,
  envVars: [
    { key: 'NODE_ENV', value: 'production' }
  ]
})

// 3. Assign domain
await server.handleToolCall('assign_domain', {
  applicationId: app.application.id,
  fqdn: 'app.example.com',
  https: true
})

// 4. Trigger deployment
const deployment = await server.handleToolCall('trigger_deploy', {
  applicationId: app.application.id,
  forceRebuild: true  # Always rebuild for Dockerfile
})
```

## Step 5: Verify Deployment

### Docker Build Logs

Dockerfile deployments may take longer due to build time.

```typescript
async function waitForDockerfileDeploy(appId: string) {
  // Dockerfile builds can take 5-10 minutes
  for (let i = 0; i < 60; i++) {  # 10 minutes max
    await sleep(10000)

    const status = await server.handleToolCall('get_deployment_status', {
      applicationId: appId
    })

    if (status.deployment.status === 'completed') {
      return verifyHealth('https://app.example.com/health')
    }
    if (status.deployment.status === 'failed') {
      const logs = await server.handleToolCall('get_logs', { applicationId: appId })
      throw new Error(`Build/deploy failed: ${logs}`)
    }
  }
  throw new Error('Deployment timed out (possible build timeout)')
}
```

## Common Dockerfile Issues

| Issue | Cause | Solution |
|-------|-------|----------|
| Build timeout | Large image / slow network | Increase build timeout |
| Layer cache miss | Dependency changes | Multi-stage build |
| `exec format error` | Wrong architecture | Use correct base image |
| Port mismatch | EXPOSE vs env | Set PORT env var |

## Dockerfile Best Practices

```dockerfile
# Multi-stage for Node.js
FROM node:18-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production
COPY . .
RUN npm run build

FROM node:18-alpine AS runner
WORKDIR /app
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nodejs -u 1001
COPY --from=builder --chown=nodejs:nodejs /app/dist ./dist
COPY --from=builder --chown=nodejs:nodejs /app/node_modules ./node_modules
USER nodejs
EXPOSE 3000
ENV NODE_ENV=production
CMD ["node", "dist/index.js"]
```

## What Claude Must Never Do

1. **Skip reading Dockerfile** - Always analyze the actual file
2. **Ignore multi-stage builds** - May need specific build args
3. **Assume default port** - Always check EXPOSE instruction
4. **Skip forceRebuild** - Dockerfile changes need rebuild

## Rollback Procedure

Dockerfile deployments rollback to previous image:

1. Go to platform dashboard
2. Find previous working deployment
3. Click "Rollback"
4. Verify health
