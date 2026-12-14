"""GitHub-hosted CI only. Start a loopback API over the disposable service."""
import base64
import hashlib
import hmac
import json
import os
from pathlib import Path
import secrets
import subprocess
import time
from urllib.parse import urlencode
from urllib.request import Request, build_opener, ProxyHandler


def identifier(kind, index):
    return f"{kind}0000000-0000-0000-0000-00000000000{index}"


def encode(value):
    return base64.urlsafe_b64encode(value).rstrip(b"=")


def token(key, user):
    header = encode(b'{"alg":"HS256","typ":"JWT"}')
    claims = encode(json.dumps(dict(role="authenticated", sub=identifier(2, user),
                                    exp=int(time.time()) + 90)).encode())
    data = header + b"." + claims
    return (data + b"." + encode(hmac.digest(key.encode(), data, hashlib.sha256))).decode()


def check():
    if os.getenv("GITHUB_ACTIONS") != "true":
        raise RuntimeError("Use npm test locally")
    port = int(os.environ["LAB_PORT"])
    key = secrets.token_hex(32)
    base = "http://127.0.0.1:3087/"
    config = dict(PGRST_DB_URI=f"postgres://bot_lab_reader:fixture-only@127.0.0.1:{port}/bot_lab",
                  PGRST_DB_SCHEMAS="inventory", PGRST_JWT_SECRET=key,
                  PGRST_SERVER_HOST="127.0.0.1", PGRST_SERVER_PORT="3087",
                  PGRST_DB_CHANNEL_ENABLED="false")
    api = subprocess.Popen([str(Path(os.environ["RUNNER_TEMP"]) / "postgrest")], env=config)
    opener = build_opener(ProxyHandler({}))

    def get(user, table, fields):
        request = Request(base + table + "?" + urlencode(fields), headers={
            "Authorization": "Bearer " + token(key, user), "Accept-Profile": "inventory"})
        with opener.open(request, timeout=4) as response:
            return json.load(response)

    try:
        for _ in range(40):
            if api.poll() is not None:
                raise RuntimeError("PostgREST exited")
            try:
                get(1, "memberships", {"select": "tenant_id"})
                break
            except OSError:
                time.sleep(0.25)
        for user, tenant, expected in [(1, 1, 14), (2, 2, 7), (1, 2, None), (2, 1, None), (3, 1, None)]:
            business = identifier(1, tenant)
            location = identifier(3, tenant)
            records = get(user, "stock_levels", {
                "select": "tenant_id,product_id,on_hand,version,updated_at,products!inner(tenant_id,location_id,id,name,sku,barcode)",
                "tenant_id": "eq." + business, "products.tenant_id": "eq." + business,
                "products.location_id": "eq." + location, "products.barcode": "eq.007", "limit": 2})
            if expected is None:
                assert records == [], "unexpected cross-company result"
            else:
                assert len(records) == 1
                record = records[0]
                product = record["products"]
                assert record["tenant_id"] == product["tenant_id"] == business
                assert record["product_id"] == product["id"] == identifier(4, tenant)
                assert product["location_id"] == location and product["barcode"] == "007"
                assert record["on_hand"] == expected and record["version"] == 1 and record["updated_at"]
            print("PASS", user, tenant, expected)
    finally:
        api.terminate()
        api.wait(timeout=10)


if __name__ == "__main__":
    check()
