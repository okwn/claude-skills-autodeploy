# Docker Compose Stack Deployment Playbook

This playbook guides Claude through deploying a Docker Compose application.

## When to Use This Playbook

Use when project has:
- `docker-compose.yml` or `docker-compose.yaml`
- Multiple services
- Databases, caches, or other dependencies
- Network configurations

## Step 1: Inspect the Project

Claude MUST read and analyze:

### Required Files

```bash
cat docker-compose.yml
cat docker-compose.prod.yml 2>/dev/null  # if exists
ls -la  # check for multiple compose files
```

### Compose Analysis Checklist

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
      - redis
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:3000/health"]
    deploy:
      resources:
        limits:
          memory: 512M

  db:
    image: postgres:15-alpine
    volumes:
      - postgres_data:/var/lib/postgresql/data
    environment:
      POSTGRES_PASSWORD: password

  redis:
    image: redis:7-alpine
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]

volumes:
  postgres_data:
```

### Analysis Output

| Element | Value | Manifest Field |
|---------|-------|---------------|
| `services` | web, db, redis | compose.specs |
| `web.ports` | 3000:3000 | runtimeConfig.port |
| `depends_on` | db, redis | (document deps) |
| `deploy.resources` | memory: 512M | runtimeConfig.resources |
| `healthcheck` | /health endpoint | runtimeConfig.healthCheck |
| `volumes` | postgres_data | volumes[] |

## Step 2: Identify Service Types

### Built Services (Need Build)

```yaml
services:
  web:
    build: .
    # Needs build context
  api:
    build:
      context: ./api
      dockerfile: Dockerfile.prod
    # Custom Dockerfile
```

### Prebuilt Services (Just Image)

```yaml
services:
  db:
    image: postgres:15-alpine
    # Just pull and run
  redis:
    image: redis:7-alpine
    # Just pull and run
```

### External vs Managed

| Service | Type | Deployment |
|---------|------|------------|
| `postgres:15` | External | Not deployed by manifest |
| `redis:7` | External | Not deployed by manifest |
| `web` (your app) | Built | Deployed via Dockerfile/nixpacks |

## Step 3: Generate Manifest

### Minimal Manifest (Compose Stack)

```yaml
apiVersion: deploy-intent/v1
kind: ComposeApp

metadata:
  name: fullstack-app
  description: Full-stack application with database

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
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}
```

### Full Manifest (with services and resources)

```yaml
apiVersion: deploy-intent/v1
kind: ComposeApp

metadata:
  name: fullstack-app
  description: Full-stack application
  version: 1.0.0
  owner: platform-team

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
    healthCheck:
      type: http
      path: /
      intervalSeconds: 30
      timeoutSeconds: 10
      retries: 3
    resources:
      memoryLimit: 1Gi
      cpuLimit: "1"

  domains:
    - fqdn: app.example.com
      https: true

  env:
    - key: NODE_ENV
      value: production
    - key: LOG_LEVEL
      value: info

  secrets:
    - key: DATABASE_URL
      placeholder: ${DATABASE_URL}
      description: PostgreSQL connection (includes password)
    - key: REDIS_PASSWORD
      placeholder: ${REDIS_PASSWORD}
      description: Redis auth password

  volumes:
    - name: postgres_data
      type: volume
      path: /var/lib/postgresql/data

  databases:
    - type: postgresql
      version: "15"
      ephemeral: false
      connectionUrlRef: DATABASE_URL
    - type: redis
      version: "7"
      ephemeral: false
      connectionUrlRef: REDIS_PASSWORD

  targets:
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}
      environment: production

  verification:
    enabled: true
    type: http
    url: https://app.example.com
    expectedStatus: 200

  rollback:
    preservePrevious: true
    maxVersions: 3
```

## Step 4: Execute Deployment

### MCP Call Sequence

```typescript
// 1. Create compose application
const app = await server.handleToolCall('create_application', {
  projectId: 'proj_xxx',
  name: 'fullstack-app',
  appType: 'compose',
  composeFile: composeFileContent  # from docker-compose.yml
})

// 2. Set environment variables
await server.handleToolCall('bulk_set_envs', {
  applicationId: app.application.id,
  envVars: [
    { key: 'DATABASE_URL', value: '${DATABASE_URL}', isSecret: true },
    { key: 'REDIS_PASSWORD', value: '${REDIS_PASSWORD}', isSecret: true },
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
  applicationId: app.application.id
})
```

### Dokploy Specific

```typescript
// For Dokploy, use compose-specific tools
const app = await server.handleToolCall('create_compose', {
  projectId: 'proj_xxx',
  name: 'fullstack-app',
  composeFile: composeFileContent
})

// Validate compose first
const validation = await server.handleToolCall('validate_compose', {
  composeFile: composeFileContent
})
console.log('Validation:', validation)
```

## Step 5: Verify Deployment

### Compose Deployment Considerations

1. **Multiple services** - Wait for all to be healthy
2. **Dependencies** - `depends_on` ensures order
3. **Volumes** - May take time to mount
4. **Health checks** - Each service has independent health

### Health Verification

```typescript
async function verifyComposeStack(url: string) {
  // Check main service
  const response = await fetch(url)

  // Get logs to verify all services started
  const logs = await server.handleToolCall('get_logs', {
    applicationId: appId,
    tail: 100
  })

  // Look for service indicators
  const servicesUp = [
    'web started',
    'postgres started',
    'redis started'
  ]

  return {
    success: response.status === 200,
    servicesUp: servicesUp.filter(s => logs.includes(s))
  }
}
```

## Compose Validation

### What to Validate

```bash
# Validate locally first
docker-compose config

# Check for:
# - services.build.context exists
# - image references are valid
# - ports are available
# - volumes exist or can be created
```

### Validation Warnings

```
⚠️  Compose Validation Warnings

[ ] Service 'web' has no health check
[ ] Service 'db' has no restart policy
[ ] Volume 'data' has no size limit
[ ] No resource limits set on 'worker'
```

## Common Compose Issues

| Issue | Cause | Solution |
|-------|-------|----------|
| Service crash loop | Depends_on race | Add health checks |
| Volume mount fails | Path issue | Check paths exist |
| Port conflict | Port in use | Change host port |
| Image pull fails | Registry auth | Add registry credentials |

## External Database Warning

```
⚠️  External Services Required

This compose stack depends on:
- PostgreSQL (external - provide DATABASE_URL)
- Redis (external - provide REDIS_PASSWORD)

These services are NOT managed by the deployment manifest.
You must:
1. Have these services running externally
2. Provide connection strings via secrets
```

## What Claude Must Never Do

1. **Deploy without reading compose file** - Always analyze first
2. **Ignore external dependencies** - Always warn about DBs/caches
3. **Skip validation** - Run `validate_compose` before deploy
4. **Assume all services healthy** - Check each service

## Rollback Procedure

Compose rollbacks restore previous stack:

1. Go to platform dashboard
2. Find previous deployment
3. Click "Rollback"
4. Verify all services restart healthy
