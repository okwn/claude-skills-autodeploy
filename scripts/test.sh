#!/bin/bash
# Test script for claude-skill-autodeploy

set -e

echo "Running claude-skill-autodeploy tests..."

npm test -- --coverage

echo "Tests complete!"
