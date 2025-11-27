# Contributing to Kubernetes Cost Optimizer

Thank you for your interest in contributing to the Kubernetes Cost Optimizer project! This document provides guidelines and instructions for contributing.

## Code of Conduct

- Be respectful and inclusive
- Welcome diverse perspectives and experiences
- Focus on constructive feedback
- Report inappropriate behavior to the maintainers

## Getting Started

### Prerequisites
- Python 3.9+
- Docker and Docker Desktop
- Kubernetes cluster (local or cloud)
- kubectl configured
- Helm 3.0+

### Development Setup

```bash
# Clone the repository
git clone https://github.com/MFarasatZia/kubernetes-cost-optimizer.git
cd kubernetes-cost-optimizer

# Create virtual environment
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Install development dependencies (optional)
pip install pytest black flake8 mypy
```

### Running Locally

```bash
# Set environment variables
export LOG_LEVEL=DEBUG
export METRICS_PORT=8080
export PROMETHEUS_URL=http://localhost:9090

# Run the application
python src/main.py

# Application will start on http://localhost:8080
```

### Running Tests

```bash
# Unit tests (when added)
pytest tests/

# Code formatting
black src/

# Linting
flake8 src/

# Type checking
mypy src/
```

## Types of Contributions

### 1. Bug Reports

Found a bug? Please submit an issue with:
- Clear description of the bug
- Steps to reproduce
- Expected vs actual behavior
- Environment details (K8s version, OS, etc.)
- Screenshots or logs if applicable

### 2. Feature Requests

Have a feature idea? Submit an issue with:
- Clear description of the feature
- Use case and business value
- Proposed implementation approach
- Any alternative solutions considered

### 3. Documentation

Improve existing documentation by:
- Fixing typos and grammatical errors
- Clarifying confusing sections
- Adding code examples
- Updating outdated information
- Translating documentation

### 4. Code Contributions

Contributing code changes:

1. **Fork the repository**
   ```bash
   git clone https://github.com/yourusername/kubernetes-cost-optimizer.git
   cd kubernetes-cost-optimizer
   ```

2. **Create a feature branch**
   ```bash
   git checkout -b feature/your-feature-name
   # or
   git checkout -b fix/your-bug-fix
   ```

3. **Make your changes**
   - Follow coding standards (see below)
   - Write clear commit messages
   - Add tests for new functionality
   - Update documentation

4. **Commit your changes**
   ```bash
   git add .
   git commit -m "Add your descriptive commit message"
   ```

5. **Push to your fork**
   ```bash
   git push origin feature/your-feature-name
   ```

6. **Create a Pull Request**
   - Provide clear description of changes
   - Reference any related issues (#123)
   - Add screenshots for UI changes
   - Ensure CI/CD checks pass

## Coding Standards

### Python Code Style

Follow PEP 8 style guide:

```python
# Good
def analyze_cluster(cluster_name: str) -> Dict[str, Any]:
    """Analyze cluster cost metrics.

    Args:
        cluster_name: The name of the cluster to analyze

    Returns:
        Dictionary containing analysis results
    """
    logger.info(f"Analyzing cluster: {cluster_name}")
    # Implementation here
    return results

# Bad
def analyze_cluster(name):
    # Analyze cluster
    print(f"Analyzing {name}")
    return {}
```

### Code Comments

Write meaningful comments:

```python
# Good
# Check if pod has resource limits set (security best practice)
if not pod.get('resources', {}).get('limits'):
    recommendations.append('set resource limits')

# Bad
# Check pod resources
if not pod.get('resources', {}).get('limits'):
    recommendations.append('set resource limits')
```

### Type Hints

Always use type hints:

```python
# Good
def calculate_savings(recommendations: List[Dict[str, Any]]) -> float:
    return sum(rec.get('savings', 0) for rec in recommendations)

# Bad
def calculate_savings(recommendations):
    return sum(rec.get('savings', 0) for rec in recommendations)
```

### Logging

Use appropriate logging levels:

```python
import logging

logger = logging.getLogger(__name__)

# Debug information (development)
logger.debug(f"Processing pod: {pod_name}")

# Info (general workflow)
logger.info(f"Analysis started for cluster: {cluster_name}")

# Warning (potential issues)
logger.warning(f"Pod {pod_name} has no resource limits")

# Error (recoverable errors)
logger.error(f"Failed to connect to Prometheus: {error}")

# Critical (fatal errors)
logger.critical(f"Database connection failed, cannot proceed")
```

## Commit Message Guidelines

Write clear, descriptive commit messages:

```
# Format: <type>(<scope>): <subject>

# Types:
# feat:     A new feature
# fix:      A bug fix
# docs:     Documentation changes
# style:    Code style changes (formatting, missing semicolons, etc)
# refactor: Code refactoring without feature changes
# perf:     Performance improvements
# test:     Adding or updating tests
# chore:    Build process, dependencies, tooling

# Examples:
feat(api): Add cost analysis filtering by namespace
fix(prometheus): Fix incorrect scrape interval configuration
docs(installation): Add troubleshooting section
refactor(analyzer): Simplify recommendation logic
test(api): Add unit tests for savings calculation
```

## Pull Request Process

1. **Update documentation** - Keep README and API docs current
2. **Add tests** - Ensure new code has test coverage
3. **Run linting** - Format code and check for issues
4. **Check CI/CD** - Ensure all automated checks pass
5. **Review requirements** - Address all review comments
6. **Merge** - Maintainer will merge once approved

### PR Checklist

- [ ] Code follows style guidelines
- [ ] Comments added for complex logic
- [ ] Documentation updated
- [ ] Tests added/updated
- [ ] All tests passing
- [ ] No breaking changes (or version bump)
- [ ] Commit messages are clear

## Documentation Style

Write clear, concise documentation:

```markdown
# Good

## Installation

1. Clone the repository
2. Create namespace: `kubectl create namespace cost-optimizer`
3. Deploy using Helm: `helm install cost-optimizer ./helm-charts/cost-optimizer`

To verify: `kubectl get pods -n cost-optimizer`

# Bad

To install do this first clone then make a namespace then use helm
```

## Testing Guidelines

### Unit Tests

```python
import pytest

def test_calculate_savings_empty_recommendations():
    """Test savings calculation with no recommendations."""
    result = calculate_savings([])
    assert result == 0

def test_calculate_savings_multiple():
    """Test savings calculation with multiple recommendations."""
    recs = [
        {'savings': 100},
        {'savings': 200},
        {'savings': 150}
    ]
    result = calculate_savings(recs)
    assert result == 450
```

### Integration Tests

```bash
# Test Kubernetes manifests
kubeval k8s-manifests/**/*.yaml

# Test Helm charts
helm lint helm-charts/*

# Test deployment
./scripts/deploy.sh
```

## Performance Considerations

When contributing code:

1. **Avoid N+1 queries** - Batch operations efficiently
2. **Use caching** - Cache expensive operations
3. **Optimize loops** - Minimize iterations
4. **Resource limits** - Respect memory/CPU constraints
5. **Database indexes** - Add indexes for frequently queried fields

## Security Considerations

1. **Input validation** - Always validate user input
2. **SQL injection** - Use parameterized queries
3. **XSS prevention** - Sanitize output
4. **CSRF protection** - Implement CSRF tokens
5. **Secrets management** - Never commit secrets

## Release Process

Versioning follows Semantic Versioning (semver):
- MAJOR: Breaking changes
- MINOR: New features (backward compatible)
- PATCH: Bug fixes

Example: v1.2.3

## Recognition

Contributors will be:
- Listed in README.md
- Mentioned in release notes
- Recognized in CONTRIBUTORS.md

## Getting Help

- **Questions**: Open a discussion on GitHub
- **Issues**: Use GitHub issues for bug reports
- **Chat**: Join our Slack/Discord community (if available)
- **Email**: team@costoptimizer.dev

## Additional Resources

- [Python Style Guide (PEP 8)](https://www.python.org/dev/peps/pep-0008/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Helm Documentation](https://helm.sh/docs/)
- [Git Workflow](https://guides.github.com/introduction/flow/)

## License

By contributing, you agree that your contributions will be licensed under the MIT License.

---

Thank you for contributing to make Kubernetes Cost Optimizer better! 🎉
