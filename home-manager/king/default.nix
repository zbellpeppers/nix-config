{
  desktop,
  lib,
  ...
}: {
  imports =
    [
      ../common
      ./git
      ./pi
      ./pi-web
    ]
    ++ lib.optionals (desktop == "plasma") [
      ./plasma
    ];
  home.stateVersion = "27.05";
}
