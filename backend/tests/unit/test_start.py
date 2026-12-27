import json

import pytest
import uvicorn
from fastapi import FastAPI
from pydantic import ValidationError

from api import main, openapi
from api.settings import Settings


def test_the_server_listens_where_compose_expects_it(monkeypatch: pytest.MonkeyPatch) -> None:
    started: list[tuple[FastAPI, dict[str, object]]] = []

    def run(app: FastAPI, **options: object) -> None:
        started.append((app, options))

    monkeypatch.setattr(uvicorn, "run", run)
    main.main()
    [(app, options)] = started
    assert (app.title, options["port"]) == ("Tidepool", 8000)
    # Longer than a client (5 s) or a load balancer (60 s) keeps one, or a request sent as it closes is lost.
    assert options["timeout_keep_alive"] == 75


def test_settings_that_are_missing_are_named(monkeypatch: pytest.MonkeyPatch) -> None:
    for name in ("DATABASE_URL", "VALKEY_URL"):
        monkeypatch.delenv(name, raising=False)
    with pytest.raises(ValidationError, match=r"database_url[\s\S]*valkey_url"):
        Settings.model_validate({})


def test_the_document_is_printed_as_json(capsys: pytest.CaptureFixture[str]) -> None:
    openapi.main()
    assert json.loads(capsys.readouterr().out)["info"]["title"] == "Tidepool"
