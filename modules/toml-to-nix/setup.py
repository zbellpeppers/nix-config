from setuptools import setup

setup(
    name="toml-to-nix",
    version="1.0.0",
    description="Convert TOML settings files to Nix syntax",
    py_modules=["main", "_acquire"],
    entry_points={"console_scripts": ["toml-to-nix = main:main"]},
)
