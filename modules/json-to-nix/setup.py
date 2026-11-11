from setuptools import setup

setup(
    name="json-to-nix",
    version="1.0.0",
    description="Convert JSON settings files (e.g. Zed's settings.json) to Nix syntax",
    py_modules=["main", "_acquire"],
    entry_points={"console_scripts": ["json-to-nix = main:main"]},
)
