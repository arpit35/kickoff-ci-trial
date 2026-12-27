"""What each way into the API says when it is opened, and when something it needs is missing."""

import asyncio
import json
import runpy
import sys

import httpx
import pytest
from alembic import command

from api.app import make_app
from api.schema import config


async def ask(path: str) -> httpx.Response:
    """Asks an app that was made but not started, so nothing it needs is open."""
    transport = httpx.ASGITransport(app=make_app())
    async with httpx.AsyncClient(transport=transport, base_url="http://api.test") as client:
        return await client.get(path)


def test_it_lives_before_anything_it_needs_is_open() -> None:
    answer = asyncio.run(ask("/livez"))
    assert (answer.status_code, answer.json()) == (200, {"status": "alive"})


def test_a_route_that_needs_the_services_names_what_was_forgotten() -> None:
    with pytest.raises(TypeError, match="started without its lifespan"):
        asyncio.run(ask("/readyz"))


def test_the_document_is_printed_as_json(
    capsys: pytest.CaptureFixture[str], monkeypatch: pytest.MonkeyPatch
) -> None:
    # Another test may have imported it, and running a module that is there already warns.
    monkeypatch.delitem(sys.modules, "api.openapi", raising=False)
    runpy.run_module("api.openapi", run_name="__main__")
    assert json.loads(capsys.readouterr().out) == make_app().openapi()


def test_a_migration_without_an_address_says_which_command_knows_it() -> None:
    with pytest.raises(RuntimeError, match="run the command `migrate`"):
        command.current(config())
