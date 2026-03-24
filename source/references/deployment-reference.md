# Deployment Reference Summary

## Supported Platforms

### Coolify
- **Self-hosted**: Yes
- **Cloud offering**: Yes (coolify.io)
- **API**: REST API with Bearer auth
- **Containers**: Docker, Docker Compose
- **Git integrations**: GitHub, GitLab, Bitbucket

### Dokploy
- **Self-hosted**: Yes
- **Cloud offering**: Coming soon
- **API**: REST API with Bearer auth
- **Containers**: Docker, Docker Compose, Buildah
- **Git integrations**: GitHub, GitLab

## Common Deployment Patterns

### Pattern 1: Git-triggered Deployment
```
User pushes to branch → Platform detects → Builds → Deploys
```

### Pattern 2: API-triggered Deployment
```
AI Assistant → MCP Tool → Platform API → Deployment
```

### Pattern 3: Rollback
```
User/AI → Rollback request → Platform → Previous image/tag → Deploy
```

## Environment Variable Management

Both platforms support:
- Per-environment variables
- Secret storage (encrypted at rest)
- Variable inheritance (base → environment)
- .env file imports

## Deployment States

| State | Description |
|-------|-------------|
| `queued` | Deployment queued for processing |
| `building` | Docker image being built |
| `deploying` | Image being deployed to server |
| `running` | Application successfully running |
| `stopped` | Application stopped |
| `failed` | Deployment failed |

## Security Considerations

1. API keys should never be committed to version control
2. Use environment variables for secrets
3. Rotate API keys periodically
4. Restrict API key permissions where possible
5. Enable webhook signature verification

## Troubleshooting

### Common Issues

| Issue | Cause | Solution |
|-------|-------|----------|
| Deployment stuck | Build timeout | Increase timeout or optimize build |
| Image pull failed | Registry auth | Check credentials |
| Container won't start | Port conflict | Change port mapping |
| Environment vars missing | Not set in platform | Configure in dashboard |

### Log Analysis

1. Fetch logs via API: `GET /applications/{id}/logs`
2. Look for error keywords: ERROR, FAILED, Exception
3. Check build step vs runtime errors
4. Review container exit codes
