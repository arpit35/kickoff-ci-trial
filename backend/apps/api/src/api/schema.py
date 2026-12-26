"""Alembic's settings, and the version of the database that this release was written for."""

from pathlib import Path

import db
from alembic.config import Config
from alembic.script import ScriptDirectory

from db.address import with_driver


def config(url: str | None = None) -> Config:
    """Alembic's settings. The address goes to `env.py`, which says why it goes this way."""
    made = Config()
    made.set_main_option("script_location", str(Path(db.__file__).with_name("migrations")))
    made.set_main_option("path_separator", "os")
    if url is not None:
        made.attributes["url"] = with_driver(url)
    return made


def newest() -> str | None:
    """The last revision of this release."""
    return ScriptDirectory.from_config(config()).get_current_head()
