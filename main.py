"""
AWS DevOps Project - Flask Microservice
Demonstrates a production-like app with health checks, logging, and metrics
"""

from flask import Flask, jsonify, request, g
from datetime import datetime
import logging
import os
import sys
from prometheus_client import Counter, Histogram, generate_latest
import time

app = Flask(__name__)

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    stream=sys.stdout
)
logger = logging.getLogger(__name__)

# Environment
ENVIRONMENT = os.getenv('ENVIRONMENT', 'dev')
VERSION = os.getenv('APP_VERSION', 'dev-0.1')
SERVICE_NAME = os.getenv('SERVICE_NAME', 'aws-devops-service')

# Prometheus metrics
request_count = Counter(
    'app_requests_total',
    'Total requests',
    ['method', 'endpoint', 'status']
)

request_duration = Histogram(
    'app_request_duration_seconds',
    'Request duration',
    ['method', 'endpoint']
)

# Middleware to track metrics
@app.before_request
def start_timer():
    g.start_time = time.time()

@app.after_request
def log_request(response):
    if hasattr(g, 'start_time'):
        duration = time.time() - g.start_time
        request_duration.labels(
            method=request.method,
            endpoint=request.path
        ).observe(duration)
    
    request_count.labels(
        method=request.method,
        endpoint=request.path,
        status=response.status_code
    ).inc()
    
    logger.info(f"{request.method} {request.path} - {response.status_code}")
    return response

# ==================== Health Checks ====================

@app.route('/health', methods=['GET'])
def health_check():
    """
    ECS container health check endpoint
    Used by load balancer and container orchestrator
    """
    return jsonify({
        'status': 'healthy',
        'timestamp': datetime.utcnow().isoformat(),
        'service': SERVICE_NAME,
        'environment': ENVIRONMENT
    }), 200

@app.route('/ready', methods=['GET'])
def readiness_check():
    """
    Kubernetes-style readiness probe
    Indicates if service can accept traffic
    """
    # Check dependencies (database, cache, etc.)
    # For now, just check if app is initialized
    return jsonify({
        'ready': True,
        'version': VERSION
    }), 200

# ==================== API Endpoints ====================

@app.route('/', methods=['GET'])
def home():
    """Home endpoint"""
    return jsonify({
        'message': f'Welcome to {SERVICE_NAME}',
        'environment': ENVIRONMENT,
        'version': VERSION,
        'timestamp': datetime.utcnow().isoformat()
    }), 200

@app.route('/api/v1/info', methods=['GET'])
def info():
    """Service information endpoint"""
    return jsonify({
        'service_name': SERVICE_NAME,
        'environment': ENVIRONMENT,
        'version': VERSION,
        'python_version': f"{sys.version_info.major}.{sys.version_info.minor}",
        'timestamp': datetime.utcnow().isoformat()
    }), 200

@app.route('/api/v1/status', methods=['GET'])
def status():
    """Detailed status endpoint"""
    logger.info("Status check requested")
    return jsonify({
        'status': 'running',
        'environment': ENVIRONMENT,
        'uptime_seconds': int(time.time()),
        'service': SERVICE_NAME,
        'version': VERSION
    }), 200

@app.route('/api/v1/config', methods=['GET'])
def config():
    """Configuration endpoint (for monitoring)"""
    return jsonify({
        'service': SERVICE_NAME,
        'environment': ENVIRONMENT,
        'version': VERSION,
        'log_level': logging.getLogger().level,
        'timestamp': datetime.utcnow().isoformat()
    }), 200

@app.route('/metrics', methods=['GET'])
def metrics():
    """Prometheus metrics endpoint"""
    return generate_latest(), 200, {'Content-Type': 'text/plain; charset=utf-8'}

# ==================== Error Handlers ====================

@app.errorhandler(404)
def not_found(error):
    logger.warning(f"404 - {request.path}")
    return jsonify({
        'error': 'Not Found',
        'message': f'Endpoint {request.path} does not exist',
        'timestamp': datetime.utcnow().isoformat()
    }), 404

@app.errorhandler(500)
def server_error(error):
    logger.error(f"500 - {error}")
    return jsonify({
        'error': 'Internal Server Error',
        'message': str(error),
        'timestamp': datetime.utcnow().isoformat()
    }), 500

if __name__ == '__main__':
    port = int(os.getenv('PORT', 5000))
    logger.info(f"Starting {SERVICE_NAME} on port {port}")
    logger.info(f"Environment: {ENVIRONMENT}, Version: {VERSION}")
    app.run(host='0.0.0.0', port=port, debug=False)
