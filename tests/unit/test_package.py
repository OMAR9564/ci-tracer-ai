import ci_tracer


def test_package_has_version() -> None:
    assert isinstance(ci_tracer.__version__, str)
    assert ci_tracer.__version__.count(".") == 2
