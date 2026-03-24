# Failure Recovery Guide

This guide covers diagnosing and recovering from common deployment failures.

## Failure Categories

1. [Build Failures](#build-failures)
2. [Environment Variable Issues](#environment-variable-issues)
3. [Port Configuration Problems](#port-configuration-problems)
4. [Domain/SSL Failures](#domainssl-failures)
5. [Database Connection Issues](#database-connection-issues)
6. [Resource Exhaustion](#resource-exhaustion)

---

## Build Failures

### Symptoms

- Deployment status shows `failed` or `build_error`
- Logs show npm/node/python errors during build phase
- "Module not found" or "Command not found" in logs

### Diagnosis

```bash
# Get build logs
await server.handleToolCall('get_logs', {
  applicationId: appId,
  tail: 100,
  stream: 'build'  # if supported
})
```

### Common Causes

| Error | Cause | Solution |
|-------|-------|----------|
| `node_modules not found` | Dependencies not installed | Check package.json, ensure npm ci runs |
| `npm ERR!` | Dependency conflict | Clear cache, update package.json |
| `Python module not found` | Missing requirements.txt | Add requirements.txt with dependencies |
| `exec format error` | Wrong base image architecture | Use correct base image (linux/amd64) |
| `Build timeout` | Build takes too long | Increase build timeout, optimize build |
| `Dockerfile not found` | Wrong path | Verify Dockerfile path in config |

### Recovery Steps

```
1. Get logs to identify specific error
2. Fix the root cause in code/repository
3. Push fix to GitHub
4. Trigger new deployment with forceRebuild: true
5. If persistent, check build timeout settings
```

### Build Timeout Settings

```yaml
# In deploy.intent.yaml
runtimeConfig:
  buildTimeoutSeconds: 600  # 10 minutes for complex builds
```

---

## Environment Variable Issues

### Symptoms

- App starts but returns 500 errors
- Logs show "undefined" values or config errors
- Health check passes but API calls fail

### Diagnosis

```bash
# Check configured env vars
await server.handleToolCall('get_env_vars', {
  applicationId: appId
})
```

### Common Causes

| Error | Cause | Solution |
|-------|-------|----------|
| `DATABASE_URL is undefined` | Secret not set | Set DATABASE_URL secret |
| `CORS error` | Wrong origin env var | Set CORS_ORIGIN correctly |
| `Auth not working` | JWT_SECRET missing | Set JWT_SECRET secret |
| `redirect_uri mismatch` | Wrong OAuth callback URL | Update OAUTH_CALLBACK_URL |

### Recovery Steps

```
1. Identify missing/wrong env var from logs
2. Check deploy.intent.yaml secrets section
3. Verify secret is set in platform's secret storage
4. If wrong value: update secret in platform
5. If missing: add to deploy.intent.yaml, redeploy
6. Restart app to pick up new env vars
```

### Force Redeploy After Env Change

```typescript
await server.handleToolCall('trigger_deploy', {
  applicationId: appId,
  forceRebuild: false  // env var change doesn't need rebuild
})
```

---

## Port Configuration Problems

### Symptoms

- App shows "starting" but never becomes healthy
- 502 Bad Gateway errors
- "Port already in use" in logs

### Diagnosis

```bash
# Check app configuration
await server.handleToolCall('get_application', {
  applicationId: appId
})
```

### Common Causes

| Error | Cause | Solution |
|-------|-------|----------|
| Port mismatch | App listens on 3000, config says 8080 | Match runtimeConfig.port to EXPOSE |
| Port in use | Another service on same port | Change to different port |
| APP_PORT vs PORT | App expects APP_PORT env var | Set APP_PORT environment variable |
| Listening on localhost | App only binds to 127.0.0.1 | Bind to 0.0.0.0 in app config |

### Recovery Steps

```
1. Verify app's expected port (check code or Dockerfile EXPOSE)
2. Check platform's port mapping
3. If mismatch:
   - Option A: Change app to listen on configured port
   - Option B: Update platform port config
4. Verify APP_PORT/PORT env vars match
5. Redeploy
```

### Port Configuration Example

```yaml
# In deploy.intent.yaml
runtimeConfig:
  port: 3000  # Must match app's listening port

env:
  - key: PORT
    value: "3000"  # If app uses PORT env var
```

---

## Domain/SSL Failures

### Symptoms

- Domain resolves but shows SSL error
- HTTPS cert shows "Not Secure"
- Redirect loop (too many redirects)
- Domain points to wrong app

### Diagnosis

```bash
# Check domain configuration
await server.handleToolCall('get_domains', {
  applicationId: appId
})
```

### Common Causes

| Error | Cause | Solution |
|-------|-------|----------|
| Cert not issued | DNS not pointing correctly | Verify DNS A record |
| Cert expired | Let's Encrypt cert expired | Trigger cert renewal |
| Redirect loop | HTTPS force redirect conflict | Disable HTTP or fix redirect rules |
| Wrong domain | DNS points to wrong IP | Update DNS A record |

### Recovery Steps

```
1. Verify DNS is pointing to correct server IP:
   dig +short yourdomain.com

2. Check SSL certificate status in platform dashboard

3. If cert missing:
   - Wait 5 minutes for Let's Encrypt issuance
   - Trigger new certificate request

4. If redirect loop:
   - Check app's force HTTPS middleware
   - Check platform's HTTPS redirect settings
   - Disable one if both are enabled

5. If wrong domain:
   - Update DNS
   - Wait for propagation
   - Update domain in platform
```

### DNS Propagation Check

```bash
# Check current DNS resolution
nslookup yourdomain.com
dig yourdomain.com

# Verify A record points to server
dig +short yourdomain.com
# Should return server's IP address
```

---

## Database Connection Issues

### Symptoms

- App starts but database operations fail
- "Connection refused" errors in logs
- "ECONNREFUSED" or "ETIMEDOUT" in logs
- App crashes after startup with DB errors

### Diagnosis

```bash
# Check database configuration
await server.handleToolCall('get_databases', {
  projectId: projectId
})

# Get recent logs
await server.handleToolCall('get_logs', {
  applicationId: appId,
  tail: 50
})
```

### Common Causes

| Error | Cause | Solution |
|-------|-------|----------|
| ECONNREFUSED | DB not running / wrong host | Check DATABASE_URL host |
| ETIMEDOUT | Firewall blocking | Check security group rules |
| Authentication failed | Wrong credentials | Update DATABASE_URL with correct creds |
| Database doesn't exist | DB not created | Create database first |
| Connection pool exhausted | Too many connections | Reduce pool size, restart app |

### Recovery Steps

```
1. Verify database is running:
   - Check platform's database dashboard
   - Get connection string from platform

2. Test connection string:
   - Try connecting with psql or mysql CLI
   - Verify host, port, credentials

3. If wrong connection string:
   - Update DATABASE_URL secret
   - Redeploy app

4. If database doesn't exist:
   - Create database via platform UI
   - Update connection string
   - Redeploy

5. If connection pool issue:
   - Set DB_POOL_SIZE env var
   - Restart app
```

### External vs Managed Database

```
⚠️  Important: External Database vs Managed Database

EXTERNAL (e.g., Supabase, PlanetScale):
- Connection string provided by external service
- You manage credentials
- Deploy manifest references but doesn't create

MANAGED (e.g., Dokploy's built-in PostgreSQL):
- Created by platform
- Connection string from platform dashboard
- Add to manifest's databases[] section
```

---

## Resource Exhaustion

### Symptoms

- App starts, then crashes after minutes/hours
- OOM (Out of Memory) in logs
- "Killed" in container logs
- CPU at 100% continuously

### Diagnosis

```bash
# Check resource usage
await server.handleToolCall('get_application', {
  applicationId: appId
})

# Look at recent deployments
await server.handleToolCall('list_deployments', {
  applicationId: appId,
  limit: 5
})
```

### Common Causes

| Error | Cause | Solution |
|-------|-------|----------|
| OOM Kill | Memory limit too low | Increase memoryLimit in config |
| Memory leak | App has bug | Fix memory leak in code |
| CPU spike | Infinite loop / regex bomb | Fix bug in code |
| Disk full | Logs filling disk | Set log rotation, limit log size |

### Recovery Steps

```
1. If OOM:
   - Increase memory limit (512m → 1Gi)
   - Check for memory leaks in app
   - Restart app to clear memory

2. If CPU spike:
   - Get thread/heap dump from logs
   - Check for infinite loops
   - Profile app to find hot path

3. If disk full:
   - SSH into server
   - Clear old logs: journalctl --vacuum-time=7d
   - Remove unused images: docker system prune
```

### Resource Limit Configuration

```yaml
# In deploy.intent.yaml
runtimeConfig:
  resources:
    memoryLimit: 1Gi      # Increase if OOM
    cpuLimit: "1"         # 1 core
    memoryReservation: 512m  # Soft limit
```

---

## Rollback Procedures

### When to Rollback

- Deployment succeeded but new version has critical bug
- Health check passes but app is behaving incorrectly
- Recent env var change caused issues
- Database migration failed

### Rollback via Platform UI

```
1. Go to platform dashboard
2. Navigate to application
3. Find "Deployments" or "Versions" section
4. Identify last working deployment
5. Click "Rollback" or "Redeploy"
6. Confirm rollback
7. Verify app becomes healthy
```

### Rollback via MCP (if supported)

```typescript
// Dokploy rollback
await server.handleToolCall('rollback_deployment', {
  applicationId: appId,
  deploymentId: 'prev-deployment-id'
})

// Coolify rollback
await server.handleToolCall('rollback', {
  applicationId: appId
})
```

### Rollback via Git (Manual)

If platform rollback not available:

```
1. Identify last working commit SHA
2. Update deploy.intent.yaml:
   spec:
     source:
       commit: "abc123"  # Last working commit
3. Trigger new deployment
```

---

## Health Check Failures

### Symptoms

- App shows "unhealthy" status
- Deployment never completes (stuck in "deploying")
- Health check timeout errors

### Diagnosis

```bash
# Check health check status
await server.handleToolCall('get_application', {
  applicationId: appId
})

# Test health endpoint manually
curl https://yourdomain.com/health
```

### Common Causes

| Error | Cause | Solution |
|-------|-------|----------|
| Health endpoint returns non-200 | Endpoint exists but wrong status | Fix /health to return 200 |
| Health endpoint timeout | App not responding fast enough | Increase timeoutSeconds |
| Connection refused | App not listening | Check port config |
| 404 on health endpoint | Endpoint doesn't exist | Add /health route to app |

### Recovery Steps

```
1. Test health endpoint manually
2. If endpoint missing: add /health route to app
3. If wrong status: fix endpoint to return 200
4. If timeout: increase timeoutSeconds
5. If app not listening: check port config
6. Redeploy after fixes
```

### Health Check Configuration

```yaml
# In deploy.intent.yaml
runtimeConfig:
  healthCheck:
    type: http
    path: /health
    intervalSeconds: 30
    timeoutSeconds: 10
    retries: 3
```

---

## Quick Reference: Recovery Command Sequence

```typescript
// 1. Get logs to diagnose
const logs = await server.handleToolCall('get_logs', {
  applicationId: appId,
  tail: 100
})

// 2. Get current application config
const app = await server.handleToolCall('get_application', {
  applicationId: appId
})

// 3. Get environment variables
const envVars = await server.handleToolCall('get_env_vars', {
  applicationId: appId
})

// 4. Trigger redeployment (with rebuild if needed)
const deploy = await server.handleToolCall('trigger_deploy', {
  applicationId: appId,
  forceRebuild: true  // true if build issue
})

// 5. Wait for deployment
await sleep(30000)  // 30 seconds

// 6. Check status
const status = await server.handleToolCall('get_deployment_status', {
  applicationId: appId
})
```
