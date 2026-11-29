import unittest

from app.main import app


class ApiChecks(unittest.TestCase):
    def setUp(self):
        self.client = app.test_client()

    def test_health_endpoints(self):
        for path, status in (("/health/live", "alive"), ("/health/ready", "ready")):
            response = self.client.get(path)
            self.assertEqual(response.status_code, 200)
            self.assertEqual(response.json["status"], status)

    def test_index_contains_version(self):
        response = self.client.get("/")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json["name"], "kubernetes-deployment-platform")
        self.assertIn("version", response.json)

    def test_metrics_endpoint(self):
        self.client.get("/")
        response = self.client.get("/metrics")
        self.assertEqual(response.status_code, 200)
        self.assertIn(b"platform_http_requests_total", response.data)


if __name__ == "__main__":
    unittest.main()
