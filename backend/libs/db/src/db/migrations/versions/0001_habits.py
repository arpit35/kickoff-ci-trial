"""habits

Revision 0001, after nothing. Created 2026-12-26 09:00:00.
"""

from collections.abc import Sequence
from typing import Final

import sqlalchemy as sa
from alembic import op

revision: Final = "0001"
down_revision: Final[str | Sequence[str] | None] = None
branch_labels: Final[str | Sequence[str] | None] = None
depends_on: Final[str | Sequence[str] | None] = None
#: "expand" adds and is safe while the release before it runs; "contract" removes what no running
#: release reads any more. tests/guards/migration_lint.py holds each to its rules.
phase: Final = "expand"


def upgrade() -> None:
    op.create_table(
        "habits",
        sa.Column("id", sa.Integer(), nullable=False),
        sa.Column("title", sa.String(length=120), nullable=False),
        sa.PrimaryKeyConstraint("id", name=op.f("pk_habits")),
    )


def downgrade() -> None:
    op.drop_table("habits")
