# Hindsight long-term memory — system fragment (NOT a home-manager module).
#
# Lives next to the hermes home module for co-location, but is imported from
# hosts/king/services: system services like services.postgresql and
# systemd.services.* can't be declared inside a home-manager module (they'd
# be prefixed to home-manager.users.zachary.* and fail to evaluate).
#
# Layout:
#   - PostgreSQL (nixpkgs default, 18 LTS) + pgvector: the vector DB (bank storage).
#   - hindsight-pg-password: oneshot running each boot — CREATE EXTENSION
#     vector + importing the role password from the postgres_vector_password
#     age secret (owned by postgres, 0400). The password is never written in
#     Nix; it must match the one embedded in HINDSIGHT_API_DATABASE_URL in the
#     hindsight_api_env secret — rotate both together.
#   - The hindsight-api service itself is a USER service, declared in the
#     hermes home module (default.nix) next to the gateway it serves.
{ pkgs, ... }:
{
  services.postgresql = {
    enable = true;
    # nixpkgs default (PostgreSQL 18, LTS). Keeping it on the unsuffixed attr
    # means the major version follows the nixpkgs pin instead of drifting.
    package = pkgs.postgresql;

    ensureDatabases = [ "hindsight" ];

    ensureUsers = [ {
      name = "hindsight";
      ensureDBOwnership = true;
      # password intentionally absent — set by the oneshot unit below.
    } ];

    # Makes the vector extension files available in the cluster:
    extensions = [ pkgs.postgresqlPackages.pgvector ];
    # The vector extension itself is created per-database in
    # hindsight-pg-password below — not in an initialScript, because
    # initialScript runs on first startup, before ensureDatabases has
    # created the hindsight database.
  };

  # Import the role password from the age secret. Runs as the postgres user
  # (the secret is owned by postgres, mode 0400). Re-runs at every boot —
  # the ALTER is idempotent; after a secret rotation,
  # `systemctl restart hindsight-pg-password` applies it immediately.
  systemd.services.hindsight-pg-password = {
    wantedBy = [ "multi-user.target" ];
    # postgresql-setup creates the hindsight database and the hindsight
    # role, so it must run first.
    wants = [ "postgresql-setup.service" ];
    after = [ "postgresql-setup.service" ];
    # The postgresql-setup unit sets this via the postgresql module; the same
    # mechanism is needed here to put psql on PATH.
    path = [ pkgs.postgresql ];
    serviceConfig = {
      Type = "oneshot";
      User = "postgres";
      RemainAfterExit = true;
    };
    script = ''
      psql -v ON_ERROR_STOP=1 -d hindsight \
        -c "CREATE EXTENSION IF NOT EXISTS vector;"
      psql -v ON_ERROR_STOP=1 -d postgres \
        -c "ALTER ROLE hindsight PASSWORD '$(cat /run/agenix/postgres_vector_password)';"
    '';
  };
}
