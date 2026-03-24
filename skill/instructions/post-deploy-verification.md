# Post-Deploy Verification Instructions

This document teaches Claude how to verify a deployment was successful and report results.

## Verification Workflow

```
┌─────────────────────────────────────────────────────────────┐
│  1. Trigger deployment via MCP                               │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  2. Poll deployment status until complete                   │
│     (max 5 minutes, poll every 10 seconds)                 │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  3. Check deployment status                                 │
│     completed | failed | cancelled                          │
└─────────────────────────────────────────────────────────────┘
                              │
                    ┌─────────┴─────────┐
                    ▼                   ▼
              ┌──────────┐       ┌──────────┐
              │ SUCCESS  │       │ FAILURE  │
              └────┬─────┘       └────┬─────┘
                   │                   │
                   ▼                   ▼
┌──────────────────────────┐  ┌──────────────────────────────┐
│  4. Verify health        │  │  4. Get failure logs         │
│     HTTP /health         │  │     trigger_deploy           │
│     or configured check   │  │     or get_logs              │
└──────────────────────────┘  └──────────────────────────────┘
                   │                   │
                   ▼                   ▼
         ┌──────────────────┐  ┌────────────────────────────┐
         │ Report success   │  │ Diagnose failure            │
         │ with URL/logs   │  │ and recovery steps          │
         └──────────────────┘  └────────────────────────────┘
```

## Step 1: Trigger Deployment

### Coolify MCP Call

```typescript
const deployment = await server.handleToolCall('trigger_deploy', {
  applicationId: 'app_xxx',
  commitHash: undefined,  // latest
  forceRebuild: false
})
```

### Dokploy MCP Call

```typescript
const deployment = await server.handleToolCall('trigger_deploy', {
  applicationId: 'app_xxx'
})
```

## Step 2: Poll for Completion

### Status Polling Loop

```typescript
async function waitForDeployment(
  applicationId: string,
  maxWaitMs: number = 300000,  // 5 minutes
  pollIntervalMs: number = 10000  // 10 seconds
): Promise<DeploymentStatus> {
  const startTime = Date.now()

  while (Date.now() - startTime < maxWaitMs) {
    const status = await server.handleToolCall('get_deployment_status', {
      applicationId
    })

    if (status.deployment.status === 'completed') {
      return 'completed'
    }
    if (status.deployment.status === 'failed') {
      return 'failed'
    }
    if (status.deployment.status === 'cancelled') {
      return 'cancelled'
    }

    // Still deploying, wait
    await sleep(pollIntervalMs)
  }

  return 'timeout'
}
```

## Step 3: Interpret Deployment Status

### Status Meanings

| Status | Meaning | Next Action |
|--------|---------|-------------|
| `completed` | Deployment succeeded | Verify health |
| `failed` | Deployment failed | Get logs, diagnose |
| `cancelled` | Manually cancelled | Ask user for next step |
| `timeout` | Polling timed out | Check status manually |

## Step 4: Health Verification

### For HTTP-based Apps

```typescript
async function verifyHttpHealth(url: string, expectedStatus: number = 200) {
  try {
    const response = await fetch(url, {
      method: 'GET',
      signal: AbortSignal.timeout(30000)  // 30 second timeout
    })

    if (response.status === expectedStatus) {
      return { success: true, status: response.status }
    }

    return {
      success: false,
      status: response.status,
      error: `Unexpected status code: ${response.status}`
    }
  } catch (error) {
    return {
      success: false,
      error: `Health check failed: ${error.message}`
    }
  }
}
```

### For Apps Without HTTP

```typescript
// For non-HTTP apps (workers, cron jobs, etc.)
async function verifyDeploymentLogs(applicationId: string) {
  const logs = await server.handleToolCall('get_logs', {
    applicationId,
    tail: 50
  })

  // Check for common success indicators
  const successPatterns = [
    /deployment completed/i,
    /started successfully/i,
    /listening on port/i,
    /ready on port/i
  ]

  const hasSuccessIndicator = successPatterns.some(pattern =>
    pattern.test(logs)
  )

  return {
    success: hasSuccessIndicator,
    logs: logs
  }
}
```

## Success Reporting Template

```
✅ Deployment Successful!

Application: my-app
Platform: coolify
URL: https://my-app.coolify.example.com
Deployment ID: dep_abc123
Status: completed
Duration: 2m 34s

Health Check: ✅ Passed
Endpoint: https://my-app.coolify.example.com/health
Status: 200 OK

Next Steps:
- Visit your app at the URL above
- Configure custom domain in platform dashboard
- Set up monitoring/alerting

Rollback: If issues occur, use /rollback command
```

## Failure Diagnosis

### Common Failure Types

| Failure | Symptoms | Diagnosis | Recovery |
|---------|----------|-----------|----------|
| Build failure | Exit code != 0 | Check build logs | Fix Dockerfile or build command |
| Runtime failure | Container exits | Check runtime logs | Fix env vars or start command |
| Port conflict | "port already in use" | Check port config | Change exposed port |
| Secret missing | App crashes | Check env vars | Add secret to platform |
| Health check fails | Timeout | Check health endpoint | Fix app or disable check |

### Getting Failure Logs

```typescript
const logs = await server.handleToolCall('get_logs', {
  applicationId: 'app_xxx',
  tail: 100  // Last 100 lines
})

console.log(logs)
```

### Diagnosis Template

```
❌ Deployment Failed

Application: my-app
Platform: coolify
Deployment ID: dep_abc123
Status: failed
Duration: 45s

Error Type: Build Failure (exit code 1)

Build Log Excerpt:
─────────────────────────────────────
> npm run build
npm error Cannot find module 'express'
npm error resolution error
─────────────────────────────────────

Diagnosis:
The build failed because 'express' is not listed in dependencies.
This is likely a dependency installation issue.

Suggested Fix:
1. Verify express is in package.json dependencies
2. Check if .npmrc has correct registry settings
3. Try running `npm install` locally first

Recovery Options:
1. Fix package.json and push again
2. Trigger rebuild with forceRebuild: true
3. Use different deployment strategy (prebuilt image)
```

## What Claude Must Never Do

1. **Claim success without health verification** - Always check the endpoint
2. **Ignore failed deployments** - Always report failure with logs
3. **Leave deployment in failed state without guidance** - Provide recovery steps
4. **Skip secret warnings** - Remind about missing secrets even on success

## Post-Deploy Checklist

- [ ] Deployment status is `completed`
- [ ] Health check returns expected status
- [ ] App is responding on expected port/URL
- [ ] Logs show no ERROR or FAILED patterns
- [ ] User has been informed of deployment URL
- [ ] Rollback instructions provided if needed
