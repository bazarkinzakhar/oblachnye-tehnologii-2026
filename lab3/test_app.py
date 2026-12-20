import unittest
from app import app

class AppTest(unittest.TestCase):
    def test_write_and_read(self):
        client = app.test_client()
        response = client.post("/api/items", data={"text": "CI test"})
        self.assertEqual(response.status_code, 200)
        self.assertIn(b"CI test", client.get("/api/items").data)

if __name__ == "__main__":
    unittest.main()
