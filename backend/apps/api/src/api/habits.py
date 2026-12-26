"""The habits of a group."""

from typing import Annotated, Final

from fastapi import APIRouter, Depends
from pydantic import BaseModel
from sqlalchemy import select

from api.access import services_of
from api.services import Services
from db.models import Habit

router = APIRouter(prefix="/v1", tags=["habits"])

#: A small group has a handful.
MOST: Final = 100


class HabitView(BaseModel):
    """A habit as everybody in the group sees it."""

    id: int
    title: str


class HabitList(BaseModel):
    """The first hundred, the oldest first."""

    items: list[HabitView]


@router.get("/habits", operation_id="habits_list")
async def habits_list(services: Annotated[Services, Depends(services_of)]) -> HabitList:
    async with services.engine.connect() as connection:
        rows = await connection.execute(
            select(Habit.id, Habit.title).order_by(Habit.id).limit(MOST)
        )
        return HabitList(items=[HabitView(id=key, title=title) for key, title in rows])
