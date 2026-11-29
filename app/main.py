import os
import socket
from datetime import datetime, timezone

from flask import Flask, Response, g, jsonify, request
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest

app = Flask(__name__)
APP_VERSION = os.getenv("APP_VERSION", "0.1.0")
HTTP_REQUESTS = Counter(
    "platform_http_requests_total",
    "Number of HTTP requests handled by the API.",
    ("method", "endpoint", "status"),
)
HTTP_REQUEST_DURATION = Histogram(
    "platform_http_request_duration_seconds",
    "HTTP request duration in seconds.",
    ("endpoint",),
)


@app.before_request
def start_timer():
    g.request_started = datetime.now(timezone.utc)


@app.after_request
def record_request(response):
    if getattr(g, "request_started", None) and request.endpoint != "metrics":
        elapsed = (datetime.now(timezone.utc) - g.request_started).total_seconds()
        endpoint = request.endpoint or "unknown"
        HTTP_REQUESTS.labels(request.method, endpoint, str(response.status_code)).inc()
        HTTP_REQUEST_DURATION.labels(endpoint).observe(elapsed)
    return response


@app.get("/")
def index():
    return jsonify(
        name="kubernetes-deployment-platform",
        version=APP_VERSION,
        message="The platform is running.",
        hostname=socket.gethostname(),
        timestamp=datetime.now(timezone.utc).isoformat(),
    )


@app.get("/health/live")
def liveness():
    return jsonify(status="alive"), 200


@app.get("/health/ready")
def readiness():
    return jsonify(status="ready"), 200


@app.get("/metrics")
def metrics():
    return Response(generate_latest(), mimetype=CONTENT_TYPE_LATEST)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.getenv("PORT", "8080")))
