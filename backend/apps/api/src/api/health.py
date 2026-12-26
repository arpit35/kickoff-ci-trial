"""Whether the process runs, and whether it can answer."""

import asyncio
from typing import Annotated, Literal

from fastapi import APIRouter, Depends, Response
from pydantic import BaseModel

from api.access import services_of
from api.services import Services

router = APIRouter(tags=["health"])


class Alive(BaseModel):
    """The process answers."""

    status: Literal["alive"]


class Readiness(BaseModel):
    """`degraded` is slower or can do less, and stays in service."""

    status: Literal["ready", "degraded", "unavailable"]


@router.get("/livez", operation_id="health_live")
async def live() -> Alive:
    return Alive(status="alive")


@router.get("/readyz", operation_id="health_ready", responses={503: {"model": Readiness}})
async def ready(
    services: Annotated[Services, Depends(services_of)], response: Response
) -> Readiness:
    has_database, has_cache = await asyncio.gather(services.has_database(), services.has_cache())
    if not has_database:
        response.status_code = 503
        return Readiness(status="unavailable")
    return Readiness(status="ready" if has_cache else "degraded")
