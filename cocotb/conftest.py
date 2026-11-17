# Pytest config
import json

def pytest_addoption(parser):
    parser.addoption("--test", action="append", default=[], help="Add Caravel test to run")

def pytest_generate_tests(metafunc):
    if ("test" in metafunc.fixturenames) and metafunc.config.getoption("test"):
        tests = metafunc.config.getoption("test")
    else:
        tests = ["all"]

    if "all" in tests:
        test_dict = json.load(open("test_list.json"))
        tests = [t for t, a in test_dict.items() if not a.get("manual")]
    
    metafunc.parametrize("test", tests)
