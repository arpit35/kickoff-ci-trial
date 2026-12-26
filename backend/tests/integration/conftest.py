"""What the tests against a real Postgres share."""

from collections.abc import Iterator

import pytest

from tests.helpers.postgres import postgres


@pytest.fixture(scope="session")
def database() -> Iterator[str]:
    with postgres() as url:
        yield url
