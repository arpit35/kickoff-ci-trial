"""Prints the API's document: `python -m api.openapi`."""

import json
import sys

from api.app import make_app


def main() -> None:
    sys.stdout.write(json.dumps(make_app().openapi(), indent=2) + "\n")


if __name__ == "__main__":
    main()
