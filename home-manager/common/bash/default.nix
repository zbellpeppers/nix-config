{
  ...
}:
{
  # Bash Configuration
  programs.bash = {
    enable = true;
    enableCompletion = true;
    bashrcExtra = ''eval "$(zellij setup --generate-auto-start bash)"'';
  };
}
