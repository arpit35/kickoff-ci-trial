"""A Postgres for the tests that need one: the image of the local stack, in a container of its own.

An address in `DATABASE_URL` wins, so that somebody can use a server that runs already.
"""

import os
import re
import subprocess
import time
from collections.abc import Generator
from contextlib import contextmanager
from pathlib import Path
from typing import Final

import psycopg

COMPOSE: Final = Path(__file__).resolve().parents[3] / "compose.yaml"
#: A first start writes a whole database, which takes a while on a slow disk.
SECONDS: Final = 120


def image() -> str:
    """The tag and digest that Compose uses, so that the tests never run on another version."""
    found = re.search(r"\$\{POSTGRES_IMAGE:-([^}]+)\}", COMPOSE.read_text(encoding="utf-8"))
    assert found, f"{COMPOSE.name} names no default for POSTGRES_IMAGE"
    return found[1]


def docker(*words: str) -> str:
    done = subprocess.run(
        ["docker", *words], check=True, stdout=subprocess.PIPE, text=True, timeout=600
    )
    return done.stdout.strip()


def wait_for(url: str) -> None:
    end = time.monotonic() + SECONDS
    while True:
        try:
            psycopg.connect(url, connect_timeout=2).close()
        except psycopg.OperationalError:
            if time.monotonic() > end:
                raise
            time.sleep(0.2)
        else:
            return


@contextmanager
def postgres() -> Generator[str]:
    given = os.environ.get("DATABASE_URL")
    if given:
        yield given
        return
    limits = ["--memory", "512m", "--memory-swap", "512m"]
    settings = ["--env", "POSTGRES_PASSWORD=try", "--publish", "127.0.0.1::5432"]
    container = docker("run", "--detach", *limits, *settings, image())
    try:
        port = docker("port", container, "5432/tcp").rsplit(":", 1)[1]
        url = f"postgresql://postgres:try@127.0.0.1:{port}/postgres"
        wait_for(url)
        yield url
    finally:
        docker("rm", "--force", "--volumes", container)
