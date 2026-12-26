import pytest
from alembic import command

from api.migrate import main
from api.schema import config


def test_up_down_and_up_again_leaves_what_the_models_say(
    database: str, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setenv("DATABASE_URL", database)
    main()
    command.downgrade(config(database), "base")
    main()
    command.check(config(database))
