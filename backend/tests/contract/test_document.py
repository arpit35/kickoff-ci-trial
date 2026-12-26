from api.app import make_app


def test_every_route_has_a_name_of_its_own() -> None:
    document = make_app().openapi()
    operations = [one for path in document["paths"].values() for one in path.values()]
    names = [one["operationId"] for one in operations]
    assert sorted(names) == ["habits_list", "health_live", "health_ready"]
