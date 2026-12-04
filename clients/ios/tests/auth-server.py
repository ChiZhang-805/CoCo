"""Loopback HTTP fixture for native XCTest only. Never packaged with the app."""
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

USERS = {"owner@example.test": "11111111-1111-4111-8111-111111111111", "second@example.test": "22222222-2222-4222-8222-222222222222", "nomodel@example.test": "33333333-3333-4333-8333-333333333333"}
class Handler(BaseHTTPRequestHandler):
    def log_message(self, *_): pass
    def respond(self, status, value):
        print(self.command, self.path.split("?")[0], status, flush=True)
        body = json.dumps(value).encode()
        self.send_response(status); self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
    def tokens(self, email):
        return {"access_token": email, "refresh_token": email, "expires_in": 3600, "user": {"id": USERS[email], "email": email}}
    def do_GET(self):
        email = self.headers.get("Authorization", "").removeprefix("Bearer ")
        if email not in USERS: return self.respond(401, {"error_code": "bad_jwt"})
        if self.path == "/auth/v1/user": return self.respond(200, self.tokens(email)["user"])
        if self.path.endswith("/models"):
            return self.respond(200, {"data": {"models": [] if email.startswith("nomodel") else [{"provider": "fixture", "model": "network", "display_name": "Test server", "enabled": True, "assistant_enabled": True}]}})
        self.respond(404, {})
    def do_POST(self):
        value = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))) or "{}")
        if self.path.startswith("/auth/v1/token"):
            email = value.get("email", value.get("refresh_token"))
            if email not in USERS or ("password" in value and value["password"] != "Test-password-123"):
                return self.respond(400, {"code": 400, "error_code": "invalid_credentials", "msg": "Invalid login credentials"})
            return self.respond(200, self.tokens(email))
        if self.path == "/auth/v1/signup": return self.respond(200, {"id": USERS["owner@example.test"], "email": value.get("email")})
        if self.path == "/auth/v1/otp": return self.respond(200, {})
        if self.path == "/auth/v1/verify":
            if value.get("token") != "123456" or value.get("email") not in USERS: return self.respond(403, {"error_code": "otp_expired"})
            return self.respond(200, self.tokens(value["email"]))
        if self.path.startswith("/auth/v1/logout"): return self.respond(200, {})
        if self.path.endswith("/grants"):
            return self.respond(200, {"data": {"grant": "fixture-grant", "managed_model": "network", "gateway_base_url": "http://127.0.0.1:8766/functions/v1/model-gateway"}})
        if self.path.endswith("/chat/completions"):
            if self.headers.get("Authorization") != "Bearer fixture-grant" or not any(m.get("role") == "user" for m in value.get("messages", [])): return self.respond(400, {})
            return self.respond(200, {"choices": [{"message": {"content": "Response from test server."}}]})
        self.respond(404, {})
if __name__ == "__main__": ThreadingHTTPServer(("127.0.0.1", 8766), Handler).serve_forever()
