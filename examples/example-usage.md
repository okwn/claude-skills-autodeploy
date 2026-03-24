# Claude Skill Autodeploy Examples

## Basic Deployment

```bash
# Deploy using Coolify
/deploy --app my-web-app --platform coolify --branch main

# Deploy using Dokploy
/deploy --app my-web-app --platform dokploy --branch main
```

## Check Deployment Status

```bash
# Check status of last deployment
/deploy status

# Check specific application
/deploy status --app my-web-app
```

## Rollback

```bash
# Rollback to previous version
/deploy rollback --app my-web-app
```

## View Logs

```bash
# Get deployment logs
/deploy logs --app my-web-app

# Follow live logs during deployment
/deploy logs --app my-web-app --follow
```

## Environment Management

```bash
# List environment variables
/deploy env list --app my-web-app

# Add environment variable
/deploy env add --app my-web-app --key NODE_ENV --value production

# Remove environment variable
/deploy env remove --app my-web-app --key DEBUG
```

## Configuration

Create `.deploy-config.json` in your project:

```json
{
  "defaultPlatform": "coolify",
  "applications": {
    "my-web-app": {
      "platform": "coolify",
      "serverId": "srv-123",
      "environment": "production"
    }
  }
}
```
