"""The app: its routes, and what is open while it runs."""

from collections.abc import AsyncGenerator
from contextlib import asynccontextmanager

from fastapi import FastAPI

from api.habits import router as habits
from api.health import router as health
from api.schema import newest
from api.services import opened
from api.settings import Settings


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator[None]:
    async with opened(Settings.model_validate({}), newest()) as services:
        app.state.services = services
        yield


def make_app() -> FastAPI:
    app = FastAPI(title="Tidepool", version="0.1.0", lifespan=lifespan)
    app.include_router(health)
    app.include_router(habits)
    return app
