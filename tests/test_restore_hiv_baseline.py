"""Tests for the registry client in images/init/restore-hiv-baseline.py."""

from __future__ import annotations

import importlib.util
import threading
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

import pytest

SCRIPT = Path(__file__).resolve().parents[1] / "images" / "init" / "restore-hiv-baseline.py"
_spec = importlib.util.spec_from_file_location("restore_hiv_baseline", SCRIPT)
baseline = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(baseline)


def _serve(challenge: str | None):
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            if challenge is None:
                self.send_response(200)
            else:
                self.send_response(401)
                self.send_header("WWW-Authenticate", challenge)
            self.send_header("Content-Length", "0")
            self.end_headers()

        def log_message(self, *args):
            pass

    server = HTTPServer(("127.0.0.1", 0), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server, f"http://127.0.0.1:{server.server_port}"


@pytest.mark.parametrize(
    ("challenge", "expected"),
    [
        (
            'Bearer realm="https://auth.docker.io/token",service="registry.docker.io"',
            "https://auth.docker.io/token?service=registry.docker.io",
        ),
        ('Bearer realm="https://ghcr.io/token"', "https://ghcr.io/token"),
        ('Basic realm="registry"', None),
        (None, None),
    ],
)
def test_discover_token_url_reads_bearer_challenge(challenge, expected):
    server, base = _serve(challenge)
    try:
        assert baseline.discover_token_url(base) == expected
    finally:
        server.shutdown()


def test_registry_base_url_maps_docker_hub():
    assert baseline.registry_base_url("docker.io") == "https://registry-1.docker.io"
    assert baseline.registry_base_url("ghcr.io") == "https://ghcr.io"


@pytest.mark.network
@pytest.mark.parametrize(
    "image_ref",
    [
        "docker.io/library/busybox:latest",
        "ghcr.io/pmanko/openclinai-hiv-baseline"
        "@sha256:6d828211831ef5bf1d37955bf024bc422383a63b9af728d1fa40e4c1acbd5394",
    ],
)
def test_fetches_manifest_anonymously(image_ref):
    registry, repo, reference = baseline.parse_image_ref(image_ref)
    registry_base = baseline.registry_base_url(registry)
    token = baseline.fetch_registry_token(baseline.discover_token_url(registry_base) or "", repo)
    assert token, f"no anonymous pull token for {image_ref}"
    manifest = baseline.fetch_oci_manifest(
        registry_base, repo, reference, {"Authorization": f"Bearer {token}"}
    )
    assert manifest.get("layers")
