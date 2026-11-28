{
  fetchurl,
  python3Packages,
}:

let
  py = python3Packages;

  # tree-sitter-xonsh (the Python bindings for the same grammar the Zed
  # extension compiles) is not in nixpkgs, so build it from its PyPI sdist.
  # fetchurl (not fetchPypi) because PyPI's file layout no longer matches
  # fetchPypi's URL scheme; the sha256 keeps the pin exact.
  py-tree-sitter-xonsh = py.buildPythonPackage {
    pname = "tree-sitter-xonsh";
    version = "0.2.3";
    pyproject = true;
    nativeBuildInputs = [
      py.setuptools
      py.wheel
      py.tree-sitter # build-system.requires: tree-sitter~=0.21
    ];
    src = fetchurl {
      url = "https://files.pythonhosted.org/packages/b0/a7/1a08999033c4a9e6d6070026938e09eba44493869c71d70d0a71dee32b09/tree_sitter_xonsh-0.2.3.tar.gz";
      sha256 = "3179f642761ac709e4ac641c28b869e69b5e7ef855dd5779dcf135f2b717ec51";
    };
  };
in

py.buildPythonPackage {
  pname = "xonsh-lsp";
  version = "0.2.2";
  pyproject = true;
  nativeBuildInputs = [ py.hatchling ];

  src = fetchurl {
    url = "https://files.pythonhosted.org/packages/30/8e/7cf4603e502fce4391470fc80d09086d01c5233b1d50656de70d727d6132/xonsh_lsp-0.2.2.tar.gz";
    sha256 = "2506e3561721112c093c7c40e7e415d120bb0803ffe00bf09212c5d8bb1dd087";
  };

  pythonImportsPath = "xonsh_lsp";

  # runtime deps + the [jedi] extra (completions)
  dependencies = [
    py.pygls
    py.lsprotocol
    py.tree-sitter
    py.cattrs
    py.jedi
    py-tree-sitter-xonsh
  ];
}
