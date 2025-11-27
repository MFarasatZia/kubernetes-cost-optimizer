# Multi-stage build for Cost Optimizer

# Stage 1: Builder
FROM python:3.9-slim as builder

WORKDIR /app

# Install build dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements and install dependencies
COPY requirements.txt .
RUN pip install --user --no-cache-dir -r requirements.txt

# Stage 2: Runtime
FROM python:3.9-slim

# Create non-root user
RUN useradd -m -u 1000 costopt && \
    mkdir -p /app /data && \
    chown -R costopt:costopt /app /data

WORKDIR /app

# Copy Python dependencies from builder
COPY --from=builder /root/.local /home/costopt/.local

# Copy application code
COPY --chown=costopt:costopt src/ /app/

# Set environment variables
ENV PATH=/home/costopt/.local/bin:$PATH \
    PYTHONUNBUFFERED=1 \
    LOG_LEVEL=INFO \
    METRICS_PORT=8080

# Switch to non-root user
USER costopt

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=10s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8080/health')" || exit 1

# Expose metrics and API port
EXPOSE 8080

# Run the application
CMD ["python", "main.py"]
