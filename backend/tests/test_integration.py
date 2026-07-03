from fastapi.testclient import TestClient
import sys
sys.path.insert(0, '.')
from backend.main import app

def test_health_endpoint():
    print("Testing /health REST endpoint...")
    with TestClient(app) as client:
        response = client.get("/health")
        assert response.status_code == 200
        data = response.json()
        assert data["status"] == "ok"
        assert data["model_loaded"] is True
        assert "Black Veevil" in data["classes"]
    print("Health check integration test passed!")

if __name__ == "__main__":
    test_health_endpoint()
    print("All integration tests passed successfully!")
