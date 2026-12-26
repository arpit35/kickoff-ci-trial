import asyncio

import httpx
import psycopg
import pytest
from alembic import command

from api.app import make_app
from api.migrate import main
from api.schema import config


def ask(path: str) -> httpx.Response:
    """Starts the app as the server does, asks once, and stops it."""

    async def once() -> httpx.Response:
        app = make_app()
        async with (
            app.router.lifespan_context(app),
            httpx.AsyncClient(
                transport=httpx.ASGITransport(app=app), base_url="http://api.test"
            ) as client,
        ):
            return await client.get(path)

    return asyncio.run(once())


@pytest.fixture(autouse=True)
def environment(database: str, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("DATABASE_URL", database)
    # Nobody listens there: a cache that is away.
    monkeypatch.setenv("VALKEY_URL", "redis://127.0.0.1:1/0")
    main()


def test_without_the_cache_it_stays_in_service_and_says_so() -> None:
    answer = ask("/readyz")
    assert (answer.status_code, answer.json()) == (200, {"status": "degraded"})


def test_a_database_that_is_older_than_this_release_is_not_ready(database: str) -> None:
    command.downgrade(config(database), "base")
    answer = ask("/readyz")
    assert (answer.status_code, answer.json()) == (503, {"status": "unavailable"})


def test_the_habits_come_in_the_order_in_which_they_were_added(database: str) -> None:
    with psycopg.connect(database) as connection:
        connection.execute("TRUNCATE habits RESTART IDENTITY")
        connection.execute("INSERT INTO habits (title) VALUES ('Read'), ('Walk')")
    assert ask("/v1/habits").json() == {
        "items": [{"id": 1, "title": "Read"}, {"id": 2, "title": "Walk"}]
    }
