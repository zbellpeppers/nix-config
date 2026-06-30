{
  pkgs,
  zen-browser,
  ...
}: {
  environment.systemPackages = with pkgs; [
    zen-browser.packages."x86_64-linux".default
    rocmPackages.clr
    llama-cpp-vulkan
  ];
}
