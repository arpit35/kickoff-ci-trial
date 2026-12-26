import asyncio

import pytest
from sqlalchemy.ext.asyncio import create_async_engine

from api.services import Services

NOWHERE = "postgresql+psycopg://nobody@127.0.0.1:1/none"


async def answers(says: bytes, password: str) -> tuple[bool, bytes]:
    """Asks a cache that says `says`. Gives what the API thinks of it, and what it was sent."""
    heard = b""

    async def talk(reader: asyncio.StreamReader, writer: asyncio.StreamWriter) -> None:
        nonlocal heard
        heard = await reader.readuntil(b"PING\r\n")
        writer.write(says)
        await writer.drain()
        writer.close()

    async with await asyncio.start_server(talk, "127.0.0.1", 0) as server:
        port: int = server.sockets[0].getsockname()[1]
        address = f"redis://{password}127.0.0.1:{port}"
        services = Services(create_async_engine(NOWHERE), address, None)
        return await services.has_cache(), heard


@pytest.mark.parametrize(
    ("says", "password", "expected", "sent"),
    [
        (b"+PONG\r\n", "", True, b"PING\r\n"),
        (b"+OK\r\n+PONG\r\n", ":a%2Fb@", True, b"AUTH a/b\r\nPING\r\n"),
        (b"-WRONGPASS\r\n-NOAUTH\r\n", ":wrong@", False, b"AUTH wrong\r\nPING\r\n"),
    ],
    ids=["open", "with a password", "with a wrong password"],
)
def test_the_cache_counts_only_when_it_lets_us_in(
    says: bytes, password: str, expected: bool, sent: bytes
) -> None:
    assert asyncio.run(answers(says, password)) == (expected, sent)


def test_what_nobody_answers_is_away() -> None:
    async def both() -> tuple[bool, bool]:
        services = Services(create_async_engine(NOWHERE), "redis://127.0.0.1:1", "0001")
        return await services.has_database(), await services.has_cache()

    assert asyncio.run(both()) == (False, False)
