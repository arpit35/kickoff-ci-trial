"""What the environment says. Nothing else in this app reads it."""

from pydantic import SecretStr
from pydantic_settings import BaseSettings


class ServerSettings(BaseSettings):
    """How the server listens.

    It keeps an idle connection longer than its callers do, so that none closes under a request.
    """

    idle_connection_seconds: int = 75


class DatabaseSettings(BaseSettings):
    """All that the command `migrate` needs."""

    database_url: SecretStr


class Settings(DatabaseSettings):
    """What the server needs. The address of the cache holds a password too."""

    valkey_url: SecretStr
