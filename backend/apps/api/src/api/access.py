"""How a route gets at the services of its process."""

from fastapi import Request

from api.services import Services


def services_of(request: Request) -> Services:
    found: object = request.app.state.services
    if not isinstance(found, Services):
        msg = "the services are not open: the app was started without its lifespan"
        raise TypeError(msg)
    return found
