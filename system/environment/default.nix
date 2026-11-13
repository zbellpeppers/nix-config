{ ... }:
{
  # Global environment variables for the user session.
  #
  # `sessionVariables` are set by PAM early in the login process, so they are
  # available to BOTH login shells (goose, goose-cli) and GUI-session apps
  # (goose-desktop). They are also merged into environment.variables.
  # environment.sessionVariables = {
  #   # Override the main model's context window (token limit) for goose.
  #   # See: goose docs -> Environment Variables -> Model Context Limit Overrides
  #   GOOSE_CONTEXT_LIMIT = "262144";
  # };
}
