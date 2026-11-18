from setuptools import setup

setup(
    name="conf-to-nix",
    version="1.0.0",
    description="Convert JSON or TOML settings files to Nix syntax",
    py_modules=["main", "_acquire"],
    entry_points={"console_scripts": ["conf-to-nix = main:main"]},
)
