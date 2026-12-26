"""The command `api`: starts the server."""

import uvicorn

from api.app import make_app


def main() -> None:
    uvicorn.run(
        make_app(),
        host="0.0.0.0",  # noqa: S104 -- inside its container; Compose publishes it on 127.0.0.1
        port=8000,
        timeout_graceful_shutdown=20,
        server_header=False,
    )
