# Use Ubuntu 22.04 LTS as base image
FROM ubuntu:22.04

# Set environment variables
ENV DEBIAN_FRONTEND=interactive
ENV PYTHONUNBUFFERED=True
ENV PORT=8080
ENV PYTHONDONTWRITEBYTECODE=1

# Install system dependencies including Python 3.10
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    python3.10 \
    python3.10-dev \
    python3.10-venv \
    python3-pip \
    python3-setuptools \
    ca-certificates \
    curl \
    build-essential \
    git \
    software-properties-common && \
    # Remove potentially conflicting system packages
    apt-get remove -y python3-blinker python3-markupsafe || true && \
    apt-get autoremove -y && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Create symlinks for python and pip
RUN ln -sf /usr/bin/python3.10 /usr/bin/python && \
    ln -sf /usr/bin/python3.10 /usr/bin/python3

# Upgrade pip and install basic tools
RUN python -m pip install --upgrade --no-cache-dir pip setuptools wheel

# Set working directory
WORKDIR /app

# Copy requirements first for better Docker layer caching
COPY requirements.txt .

# Install Python dependencies with conflict resolution
RUN python -m pip install --no-cache-dir --upgrade pip setuptools wheel && \
    python -m pip install --no-cache-dir --force-reinstall blinker && \
    python -m pip install --no-cache-dir -r requirements.txt

# Install additional packages needed for Streamlit
RUN python -m pip install --no-cache-dir streamlit

# Copy the rest of the application code
COPY . .

# Create a non-root user for security
RUN useradd --create-home --shell /bin/bash mptuser && \
    chown -R mptuser:mptuser /app
USER mptuser

# Expose the port for Streamlit
EXPOSE 8080

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:8080/_stcore/health || exit 1

# Start the app with specified options
ENTRYPOINT ["streamlit", "run", "sample.py", "--server.port=8080", "--server.address=0.0.0.0", "--server.enableCORS=false", "--server.enableXsrfProtection=false"]