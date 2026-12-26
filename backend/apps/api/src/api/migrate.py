"""The command `migrate`: brings the database to the newest version and ends."""

from alembic import command

from api.schema import config
from api.settings import DatabaseSettings


def main() -> None:
    settings = DatabaseSettings.model_validate({})
    command.upgrade(config(settings.database_url.get_secret_value()), "head")
