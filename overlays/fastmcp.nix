# fastmcp 3.4.7: one upstream test asserts a storage dict without the
# `issuer` key the code now writes (test_storage_data_structure; 5787
# other tests pass). Disable it until nixpkgs/upstream updates the test.
final: prev: {
  python3Packages = prev.python3Packages.overrideScope (
    final: prev: {
      fastmcp = prev.fastmcp.overrideAttrs (old: {
        # pytest -k keyword match: bare function name (unique in suite);
        # a `Class::test` form matches nothing.
        disabledTests =
          (old.disabledTests or [])
          ++ [
            "test_storage_data_structure"
          ];
      });
    }
  );
}
