"""The command `api`: starts the server."""

import uvicorn

from api.app import make_app
from api.settings import ServerSettings


def main() -> None:
    uvicorn.run(
        make_app(),
        host="0.0.0.0",  # noqa: S104 -- inside its container; Compose publishes it on 127.0.0.1
        port=8000,
        timeout_graceful_shutdown=20,
        timeout_keep_alive=ServerSettings().idle_connection_seconds,
        server_header=False,
    )
