{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    whichllm
  ];
}
