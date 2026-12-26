"""What the API stands on: the database, without which it cannot answer, and the cache."""

import asyncio
from collections.abc import AsyncGenerator
from contextlib import asynccontextmanager
from dataclasses import dataclass
from typing import Final
from urllib.parse import unquote, urlsplit

from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.ext.asyncio import AsyncEngine, create_async_engine

from api.settings import Settings
from db.address import with_driver

#: Whoever asks whether the API is ready waits three seconds at most.
SECONDS: Final = 1.5


@dataclass(frozen=True, slots=True)
class Services:
    """The connections of one process."""

    engine: AsyncEngine
    cache_url: str
    revision: str | None

    async def has_database(self) -> bool:
        """The database answers, and has the version that this release was written for."""
        try:
            async with asyncio.timeout(SECONDS), self.engine.connect() as connection:
                found = await connection.scalar(text("SELECT version_num FROM alembic_version"))
        except SQLAlchemyError, OSError:
            return False
        return found == self.revision

    async def has_cache(self) -> bool:
        """The cache takes our password and answers."""
        address = urlsplit(self.cache_url)
        password = unquote(address.password or "")
        try:
            async with asyncio.timeout(SECONDS):
                reader, writer = await asyncio.open_connection(
                    address.hostname, address.port or 6379
                )
                try:
                    asked = f"AUTH {password}\r\nPING\r\n" if password else "PING\r\n"
                    writer.write(asked.encode())
                    await writer.drain()
                    await reader.readuntil(b"+PONG\r\n")
                    return True
                finally:
                    writer.close()
        except OSError, asyncio.IncompleteReadError:
            return False


@asynccontextmanager
async def opened(settings: Settings, revision: str | None) -> AsyncGenerator[Services]:
    """The services, for as long as the process runs."""
    engine = create_async_engine(
        with_driver(settings.database_url.get_secret_value()),
        pool_pre_ping=True,
        hide_parameters=True,
        connect_args={"connect_timeout": 2},
    )
    try:
        yield Services(engine, settings.valkey_url.get_secret_value(), revision)
    finally:
        await engine.dispose()
