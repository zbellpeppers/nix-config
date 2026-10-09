{ ... }: {
  xdg.configFile."persepolis_download_manager/persepolis.conf".text = ''
        [General]
    ui_direction=ltr

    [AddLinkWindow]
    position=@Point(0 0)
    size=@Size(652 480)

    [MainWindow]
    column0=169
    column1=100
    column10=0
    column11=0
    column12=0
    column2=200
    column3=200
    column4=0
    column5=0
    column6=119
    column7=109
    maximized=no
    position=@Point(0 0)
    size=@Size(930 564)

    [PreferencesWindow]
    position=@Point(0 0)
    size=@Size(578 660)

    [ProgressWindow]
    position=@Point(300 300)
    size=@Size(617 304)

    [add_link_initialization]
    download_user=
    ip=
    port=0
    proxy_user=

    [settings]
    after-dialog=no
    awake=yes
    browser-persepolis=yes
    check-clipboard=yes
    chunk-size=100
    color-scheme=System
    column0=yes
    column1=yes
    column10=no
    column11=no
    column12=no
    column2=yes
    column3=yes
    column4=no
    column5=no
    column6=yes
    column7=yes
    connections=64
    custom-font=yes
    dont-check-certificate=no
    dont-show-addlinkwindow=yes
    download_path=/home/zachary/Downloads
    font=Iosevka Nerd Font
    font-size=10
    hide-window=yes
    icons=Papirus
    locale=en_US
    max-tries=5
    notification=QT notification
    retry-wait=5
    settings\awake=yes
    shortcuts\add_new_download_shortcut=Ctrl+N
    shortcuts\delete_shortcut=Ctrl+D
    shortcuts\hide_window_shortcut=Ctrl+W
    shortcuts\import_text_shortcut=Ctrl+O
    shortcuts\move_down_selection_shortcut=Ctrl+Down
    shortcuts\move_up_selection_shortcut=Ctrl+Up
    shortcuts\quit_shortcut=Ctrl+Q
    shortcuts\remove_shortcut=Ctrl+R
    shortcuts\video_finder_shortcut=Ctrl+V
    show-menubar=no
    show-progress=no
    show-sidepanel=yes
    sound=yes
    sound-volume=30
    startup=no
    style=System
    subfolder=no
    timeout=10
    toolbar_icon_size=32
    tray-icon=yes
    video_finder\max_links=5
    wait-queue=0, 00

    [version]
    version=5.2
  '';
}
