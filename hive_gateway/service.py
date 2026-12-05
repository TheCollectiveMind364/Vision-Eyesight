"""Health-only Render staging entrypoint.

This deliberately exposes no node enrollment, message, queue, admin, or
business-data endpoints. It is a deployment smoke-test shell, not a live Hive
network service.
"""
from fastapi import FastAPI

app = FastAPI(
    title="The Collective Hive Staging",
    docs_url=None,
    redoc_url=None,
    openapi_url=None,
)


@app.get("/healthz", include_in_schema=False)
def healthz() -> dict[str, str]:
    """Minimal liveness/readiness response; contains no secrets or node data."""
    return {"status": "ok", "service": "collective-hive-staging"}
