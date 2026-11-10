{ zen-browser, ... }:
{
  environment.systemPackages = [
    zen-browser.packages."x86_64-linux".default
  ];
}
