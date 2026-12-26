"""The address of the database, with the driver that this project uses."""


def with_driver(url: str) -> str:
    """The same address for SQLAlchemy: `postgresql://…` alone would ask for another driver."""
    return url.replace("postgresql://", "postgresql+psycopg://", 1)
