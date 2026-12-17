{
  desktop,
  lib,
  ...
}: {
  imports =
    [
      ../common
      ./git
      ./openclaw
      ./pi
      ./pi-web
    ]
    ++ lib.optionals (desktop == "plasma") [
      ./plasma
    ];
  home.stateVersion = "27.05";
}
