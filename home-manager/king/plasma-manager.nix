{ inputs, ... }: {
  imports = [ inputs.plasma-manager.homeModules.plasma-manager ];
  programs.plasma = {
    enable = true;
    shortcuts = {
      ActivityManager.switch-to-activity-ba536fc0-033d-4650-aad9-190e4892e3e4 = [ ];
      "KDE Keyboard Layout Switcher"."Switch keyboard layout to English (US)" = [ ];
      "KDE Keyboard Layout Switcher"."Switch keyboard layout to English (Workman)" = [ ];
      "KDE Keyboard Layout Switcher"."Switch keyboard layout to Soul layout" = [ ];
      "KDE Keyboard Layout Switcher"."Switch keyboard layout to workman" = [ ];
      "KDE Keyboard Layout Switcher"."Switch to Last-Used Keyboard Layout" = "Meta+Alt+L";
      "KDE Keyboard Layout Switcher"."Switch to Next Keyboard Layout" = "Meta+Alt+K";
      kmix.decrease_microphone_volume = "Microphone Volume Down";
      kmix.decrease_volume = "Volume Down";
      kmix.decrease_volume_small = "Shift+Volume Down";
      kmix.increase_microphone_volume = "Microphone Volume Up";
      kmix.increase_volume = "Volume Up";
      kmix.increase_volume_small = "Shift+Volume Up";
      kmix.mic_mute = [
        "Microphone Mute"
        "Meta+Volume Mute"
      ];
      kmix.mute = "Volume Mute";
      kmix.push_to_talk = [ ];
      ksmserver."Halt Without Confirmation" = [ ];
      ksmserver."Lock Session" = [
        "Screensaver"
        "Meta+L"
      ];
      ksmserver."Log Out" = "Ctrl+Alt+Del";
      ksmserver."Log Out Without Confirmation" = [ ];
      ksmserver.LogOut = [ ];
      ksmserver.Reboot = [ ];
      ksmserver."Reboot Without Confirmation" = [ ];
      ksmserver."Shut Down" = [ ];
      kwin."Activate Window Demanding Attention" = "Meta+Ctrl+A";
      kwin."Cycle Overview" = [ ];
      kwin."Cycle Overview Opposite" = [ ];
      kwin."Decrease Opacity" = [ ];
      kwin."Edit Tiles" = "Meta+T";
      kwin.Expose = "Ctrl+F9";
      kwin.ExposeAll = [
        "Launch (C)"
        "Ctrl+F10"
      ];
      kwin.ExposeClass = "Ctrl+F7";
      kwin.ExposeClassCurrentDesktop = [ ];
      kwin."Grid View" = "Meta+G";
      kwin."Increase Opacity" = [ ];
      kwin."Kill Window" = "Meta+Ctrl+Esc";
      kwin."Move Tablet to Next LogicalOutput" = [ ];
      kwin."Move Tablet to Next Output" = [ ];
      kwin.MoveMouseToCenter = "Meta+F6";
      kwin.MoveMouseToFocus = "Meta+F5";
      kwin.MoveZoomDown = [ ];
      kwin.MoveZoomLeft = [ ];
      kwin.MoveZoomRight = [ ];
      kwin.MoveZoomUp = [ ];
      kwin.Overview = "Meta+W";
      kwin."Setup Window Shortcut" = [ ];
      kwin."Show Desktop" = "Meta+D";
      kwin."Switch One Desktop Down" = "Meta+Ctrl+Down";
      kwin."Switch One Desktop Up" = "Meta+Ctrl+Up";
      kwin."Switch One Desktop to the Left" = "Meta+Ctrl+Left";
      kwin."Switch One Desktop to the Right" = "Meta+Ctrl+Right";
      kwin."Switch Window Down" = "Meta+Alt+Down";
      kwin."Switch Window Left" = "Meta+Alt+Left";
      kwin."Switch Window Right" = "Meta+Alt+Right";
      kwin."Switch Window Up" = "Meta+Alt+Up";
      kwin."Switch to Desktop 1" = "Ctrl+F1";
      kwin."Switch to Desktop 10" = [ ];
      kwin."Switch to Desktop 11" = [ ];
      kwin."Switch to Desktop 12" = [ ];
      kwin."Switch to Desktop 13" = [ ];
      kwin."Switch to Desktop 14" = [ ];
      kwin."Switch to Desktop 15" = [ ];
      kwin."Switch to Desktop 16" = [ ];
      kwin."Switch to Desktop 17" = [ ];
      kwin."Switch to Desktop 18" = [ ];
      kwin."Switch to Desktop 19" = [ ];
      kwin."Switch to Desktop 2" = "Ctrl+F2";
      kwin."Switch to Desktop 20" = [ ];
      kwin."Switch to Desktop 21" = [ ];
      kwin."Switch to Desktop 22" = [ ];
      kwin."Switch to Desktop 23" = [ ];
      kwin."Switch to Desktop 24" = [ ];
      kwin."Switch to Desktop 25" = [ ];
      kwin."Switch to Desktop 3" = "Ctrl+F3";
      kwin."Switch to Desktop 4" = "Ctrl+F4";
      kwin."Switch to Desktop 5" = [ ];
      kwin."Switch to Desktop 6" = [ ];
      kwin."Switch to Desktop 7" = [ ];
      kwin."Switch to Desktop 8" = [ ];
      kwin."Switch to Desktop 9" = [ ];
      kwin."Switch to Next Desktop" = [ ];
      kwin."Switch to Next Screen" = [ ];
      kwin."Switch to Previous Desktop" = [ ];
      kwin."Switch to Previous Screen" = [ ];
      kwin."Switch to Screen 0" = [ ];
      kwin."Switch to Screen 1" = [ ];
      kwin."Switch to Screen 2" = [ ];
      kwin."Switch to Screen 3" = [ ];
      kwin."Switch to Screen 4" = [ ];
      kwin."Switch to Screen 5" = [ ];
      kwin."Switch to Screen 6" = [ ];
      kwin."Switch to Screen 7" = [ ];
      kwin."Switch to Screen Above" = [ ];
      kwin."Switch to Screen Below" = [ ];
      kwin."Switch to Screen to the Left" = [ ];
      kwin."Switch to Screen to the Right" = [ ];
      kwin."Toggle Night Color" = [ ];
      kwin."Toggle Show Compositing" = [ ];
      kwin."Toggle Window Raise/Lower" = [ ];
      kwin."Walk Through Windows" = [
        "Alt+Tab"
        "Meta+Tab"
      ];
      kwin."Walk Through Windows (Reverse)" = [
        "Alt+Shift+Tab"
        "Meta+Shift+Tab"
      ];
      kwin."Walk Through Windows Alternative" = [ ];
      kwin."Walk Through Windows Alternative (Reverse)" = [ ];
      kwin."Walk Through Windows of Current Application" = [
        "Alt+`"
        "Meta+`"
      ];
      kwin."Walk Through Windows of Current Application (Reverse)" = [
        "Alt+~"
        "Meta+~"
      ];
      kwin."Walk Through Windows of Current Application Alternative" = [ ];
      kwin."Walk Through Windows of Current Application Alternative (Reverse)" = [ ];
      kwin."Window Above Other Windows" = [ ];
      kwin."Window Below Other Windows" = [ ];
      kwin."Window Close" = "Alt+F4";
      kwin."Window Custom Quick Tile Bottom" = [ ];
      kwin."Window Custom Quick Tile Left" = [ ];
      kwin."Window Custom Quick Tile Right" = [ ];
      kwin."Window Custom Quick Tile Top" = [ ];
      kwin."Window Fullscreen" = [ ];
      kwin."Window Grow Horizontal" = [ ];
      kwin."Window Grow Vertical" = [ ];
      kwin."Window Lower" = [ ];
      kwin."Window Maximize" = "Meta+PgUp";
      kwin."Window Maximize Horizontal" = [ ];
      kwin."Window Maximize Vertical" = [ ];
      kwin."Window Minimize" = "Meta+PgDown";
      kwin."Window Move" = [ ];
      kwin."Window Move Center" = [ ];
      kwin."Window No Border" = [ ];
      kwin."Window On All Desktops" = [ ];
      kwin."Window One Desktop Down" = "Meta+Ctrl+Shift+Down";
      kwin."Window One Desktop Up" = "Meta+Ctrl+Shift+Up";
      kwin."Window One Desktop to the Left" = "Meta+Ctrl+Shift+Left";
      kwin."Window One Desktop to the Right" = "Meta+Ctrl+Shift+Right";
      kwin."Window One Screen Down" = [ ];
      kwin."Window One Screen Up" = [ ];
      kwin."Window One Screen to the Left" = [ ];
      kwin."Window One Screen to the Right" = [ ];
      kwin."Window Operations Menu" = "Alt+F3";
      kwin."Window Pack Down" = [ ];
      kwin."Window Pack Left" = [ ];
      kwin."Window Pack Right" = [ ];
      kwin."Window Pack Up" = [ ];
      kwin."Window Quick Tile Bottom" = "Meta+Down";
      kwin."Window Quick Tile Bottom Left" = [ ];
      kwin."Window Quick Tile Bottom Right" = [ ];
      kwin."Window Quick Tile Left" = "Meta+Left";
      kwin."Window Quick Tile Right" = "Meta+Right";
      kwin."Window Quick Tile Top" = "Meta+Up";
      kwin."Window Quick Tile Top Left" = [ ];
      kwin."Window Quick Tile Top Right" = [ ];
      kwin."Window Raise" = [ ];
      kwin."Window Resize" = [ ];
      kwin."Window Restore" = "Meta+Backspace";
      kwin."Window Shade" = [ ];
      kwin."Window Shrink Horizontal" = [ ];
      kwin."Window Shrink Vertical" = [ ];
      kwin."Window to Desktop 1" = [ ];
      kwin."Window to Desktop 10" = [ ];
      kwin."Window to Desktop 11" = [ ];
      kwin."Window to Desktop 12" = [ ];
      kwin."Window to Desktop 13" = [ ];
      kwin."Window to Desktop 14" = [ ];
      kwin."Window to Desktop 15" = [ ];
      kwin."Window to Desktop 16" = [ ];
      kwin."Window to Desktop 17" = [ ];
      kwin."Window to Desktop 18" = [ ];
      kwin."Window to Desktop 19" = [ ];
      kwin."Window to Desktop 2" = [ ];
      kwin."Window to Desktop 20" = [ ];
      kwin."Window to Desktop 21" = [ ];
      kwin."Window to Desktop 22" = [ ];
      kwin."Window to Desktop 23" = [ ];
      kwin."Window to Desktop 24" = [ ];
      kwin."Window to Desktop 25" = [ ];
      kwin."Window to Desktop 3" = [ ];
      kwin."Window to Desktop 4" = [ ];
      kwin."Window to Desktop 5" = [ ];
      kwin."Window to Desktop 6" = [ ];
      kwin."Window to Desktop 7" = [ ];
      kwin."Window to Desktop 8" = [ ];
      kwin."Window to Desktop 9" = [ ];
      kwin."Window to Next Desktop" = [ ];
      kwin."Window to Next Screen" = "Meta+Shift+Right";
      kwin."Window to Previous Desktop" = [ ];
      kwin."Window to Previous Screen" = "Meta+Shift+Left";
      kwin."Window to Screen 0" = [ ];
      kwin."Window to Screen 1" = [ ];
      kwin."Window to Screen 2" = [ ];
      kwin."Window to Screen 3" = [ ];
      kwin."Window to Screen 4" = [ ];
      kwin."Window to Screen 5" = [ ];
      kwin."Window to Screen 6" = [ ];
      kwin."Window to Screen 7" = [ ];
      kwin.disableInputCapture = "Meta+Shift+Esc";
      kwin.view_actual_size = "Meta+0";
      kwin.view_zoom_in = "Meta++";
      kwin.view_zoom_out = "Meta+-";
      "kwin/$InverseAction"."Cycle Overview Opposite" = "Cycle Overview";
      "kwin/$InverseAction"."Decrease Opacity" = "Increase Opacity";
      "kwin/$InverseAction"."Increase Opacity" = "Decrease Opacity";
      "kwin/$InverseAction".MoveZoomDown = "MoveZoomUp";
      "kwin/$InverseAction".MoveZoomLeft = "MoveZoomRight";
      "kwin/$InverseAction".MoveZoomRight = "MoveZoomLeft";
      "kwin/$InverseAction".MoveZoomUp = "MoveZoomDown";
      "kwin/$InverseAction"."Switch One Desktop Down" = "Switch One Desktop Up";
      "kwin/$InverseAction"."Switch One Desktop to the Left" = "Switch One Desktop to the Right";
      "kwin/$InverseAction"."Switch One Desktop to the Right" = "Switch One Desktop to the Left";
      "kwin/$InverseAction"."Switch Window Down" = "Switch Window Up";
      "kwin/$InverseAction"."Switch Window Left" = "Switch Window Right";
      "kwin/$InverseAction"."Switch Window Right" = "Switch Window Left";
      "kwin/$InverseAction"."Switch Window Up" = "Switch Window Down";
      "kwin/$InverseAction"."Switch to Next Desktop" = "Switch to Previous Desktop";
      "kwin/$InverseAction"."Switch to Next Screen" = "Switch to Previous Screen";
      "kwin/$InverseAction"."Switch to Previous Desktop" = "Switch to Next Desktop";
      "kwin/$InverseAction"."Switch to Previous Screen" = "Switch to Next Screen";
      "kwin/$InverseAction"."Switch to Screen Below" = "Switch to Screen Above";
      "kwin/$InverseAction"."Switch to Screen to the Right" = "Switch to Screen to the Left";
      "kwin/$InverseAction"."Walk Through Windows" = "Walk Through Windows (Reverse)";
      "kwin/$InverseAction"."Walk Through Windows (Reverse)" = "Walk Through Windows";
      "kwin/$InverseAction"."Walk Through Windows Alternative" =
        "Walk Through Windows Alternative (Reverse)";
      "kwin/$InverseAction"."Walk Through Windows Alternative (Reverse)" =
        "Walk Through Windows Alternative";
      "kwin/$InverseAction"."Walk Through Windows of Current Application" =
        "Walk Through Windows of Current Application (Reverse)";
      "kwin/$InverseAction"."Walk Through Windows of Current Application Alternative" =
        "Walk Through Windows of Current Application Alternative (Reverse)";
      "kwin/$InverseAction"."Walk Through Windows of Current Application Alternative (Reverse)" =
        "Walk Through Windows of Current Application Alternative";
      "kwin/$InverseAction"."Window Grow Horizontal" = "Window Shrink Horizontal";
      "kwin/$InverseAction"."Window Grow Vertical" = "Window Shrink Vertical";
      "kwin/$InverseAction"."Window One Desktop Down" = "Window One Desktop Up";
      "kwin/$InverseAction"."Window One Desktop Up" = "Window One Desktop Down";
      "kwin/$InverseAction"."Window One Desktop to the Left" = "Window One Desktop to the Right";
      "kwin/$InverseAction"."Window One Desktop to the Right" = "Window One Desktop to the Left";
      "kwin/$InverseAction"."Window One Screen Down" = "Window One Screen Up";
      "kwin/$InverseAction"."Window One Screen Up" = "Window One Screen Down";
      "kwin/$InverseAction"."Window One Screen to the Left" = "Window One Screen to the Right";
      "kwin/$InverseAction"."Window One Screen to the Right" = "Window One Screen to the Left";
      "kwin/$InverseAction"."Window Pack Down" = "Window Pack Up";
      "kwin/$InverseAction"."Window Pack Right" = "Window Pack Left";
      "kwin/$InverseAction"."Window Pack Up" = "Window Pack Down";
      "kwin/$InverseAction"."Window Raise" = "Window Lower";
      "kwin/$InverseAction"."Window Shrink Horizontal" = "Window Grow Horizontal";
      "kwin/$InverseAction"."Window Shrink Vertical" = "Window Grow Vertical";
      "kwin/$InverseAction"."Window to Next Desktop" = "Window to Previous Desktop";
      "kwin/$InverseAction"."Window to Next Screen" = "Window to Previous Screen";
      "kwin/$InverseAction"."Window to Previous Desktop" = "Window to Next Desktop";
      "kwin/$InverseAction"."Window to Previous Screen" = "Window to Next Screen";
      "kwin/$InverseAction".view_zoom_in = "view_zoom_out";
      "kwin/$InverseAction".view_zoom_out = "view_zoom_in";
      mediacontrol.mediavolumedown = [ ];
      mediacontrol.mediavolumeup = [ ];
      mediacontrol.nextmedia = "Media Next";
      mediacontrol.pausemedia = "Media Pause";
      mediacontrol.playmedia = [ ];
      mediacontrol.playpausemedia = "Media Play";
      mediacontrol.previousmedia = "Media Previous";
      mediacontrol.seekbackwardmedia = "Media Rewind";
      mediacontrol.seekbackwardmedialong = [ ];
      mediacontrol.seekforwardmedia = "Media Fast Forward";
      mediacontrol.seekforwardmedialong = [ ];
      mediacontrol.stopmedia = "Media Stop";
      org_kde_powerdevil."Decrease Keyboard Brightness" = "Keyboard Brightness Down";
      org_kde_powerdevil."Decrease Screen Brightness" = "Monitor Brightness Down";
      org_kde_powerdevil."Decrease Screen Brightness Small" = "Shift+Monitor Brightness Down";
      org_kde_powerdevil.Hibernate = "Hibernate";
      org_kde_powerdevil."Increase Keyboard Brightness" = "Keyboard Brightness Up";
      org_kde_powerdevil."Increase Screen Brightness" = "Monitor Brightness Up";
      org_kde_powerdevil."Increase Screen Brightness Small" = "Shift+Monitor Brightness Up";
      org_kde_powerdevil.PowerDown = "Power Down";
      org_kde_powerdevil.PowerOff = "Power Off";
      org_kde_powerdevil.Sleep = "Sleep";
      org_kde_powerdevil."Toggle Keyboard Backlight" = "Keyboard Light On/Off";
      org_kde_powerdevil."Turn Off Screen" = [ ];
      org_kde_powerdevil.powerProfile = [
        "Battery"
        "Meta+B"
      ];
      plasmashell."Slideshow Wallpaper Next Image" = [ ];
      plasmashell."activate application launcher" = [
        "Meta"
        "Alt+F1"
      ];
      plasmashell."activate next task manager entry" = "Meta+Ctrl+PgDown";
      plasmashell."activate previous task manager entry" = "Meta+Ctrl+PgUp";
      plasmashell."activate task manager entry 1" = "Meta+1";
      plasmashell."activate task manager entry 10" = [ ];
      plasmashell."activate task manager entry 2" = "Meta+2";
      plasmashell."activate task manager entry 3" = "Meta+3";
      plasmashell."activate task manager entry 4" = "Meta+4";
      plasmashell."activate task manager entry 5" = "Meta+5";
      plasmashell."activate task manager entry 6" = "Meta+6";
      plasmashell."activate task manager entry 7" = "Meta+7";
      plasmashell."activate task manager entry 8" = "Meta+8";
      plasmashell."activate task manager entry 9" = "Meta+9";
      plasmashell."clear history" = [ ];
      plasmashell.clear-history = [ ];
      plasmashell.clipboard_action = "Meta+Ctrl+X";
      plasmashell.cycle-panels = "Meta+Alt+P";
      plasmashell.cycleNextAction = [ ];
      plasmashell.cyclePrevAction = [ ];
      plasmashell.edit_clipboard = [ ];
      plasmashell."manage activities" = "Meta+Q";
      plasmashell."move active task to left" = "Meta+Ctrl+Shift+PgUp";
      plasmashell."move active task to right" = "Meta+Ctrl+Shift+PgDown";
      plasmashell."next activity" = [ ];
      plasmashell."previous activity" = [ ];
      plasmashell.repeat_action = [ ];
      plasmashell."show dashboard" = "Ctrl+F12";
      plasmashell.show-barcode = [ ];
      plasmashell.show-on-mouse-pos = "Meta+V";
      plasmashell."stop current activity" = "Meta+S";
      plasmashell."switch to next activity" = [ ];
      plasmashell."switch to previous activity" = [ ];
      plasmashell."toggle do not disturb" = [ ];
      "services/wezterm-gui.desktop"._launch = "Ctrl+Alt+S";
      "services/org.kde.spectacle.desktop"._launch = [
        "Meta+J"
        "Meta+Shift+S"
      ];
    };
    configFile = {
      baloofilerc.General.dbVersion = 2;
      baloofilerc.General."exclude filters" =
        "*~,*.part,*.o,*.la,*.lo,*.loT,*.moc,moc_*.cpp,qrc_*.cpp,ui_*.h,cmake_install.cmake,CMakeCache.txt,CTestTestfile.cmake,libtool,config.status,confdefs.h,autom4te,conftest,confstat,Makefile.am,*.gcode,.ninja_deps,.ninja_log,build.ninja,*.csproj,*.m4,*.rej,*.gmo,*.pc,*.omf,*.aux,*.tmp,*.po,*.vm*,*.nvram,*.rcore,*.swp,*.swap,lzo,litmain.sh,*.orig,.histfile.*,.xsession-errors*,*.map,*.so,*.a,*.db,*.qrc,*.ini,*.init,*.img,*.vdi,*.vbox*,vbox.log,*.qcow2,*.vmdk,*.vhd,*.vhdx,*.sql,*.sql.gz,*.ytdl,*.tfstate*,*.class,*.pyc,*.pyo,*.elc,*.qmlc,*.jsc,*.fastq,*.fq,*.gb,*.fasta,*.fna,*.gbff,*.faa,po,CVS,.svn,.git,_darcs,.bzr,.hg,CMakeFiles,CMakeTmp,CMakeTmpQmake,.moc,.obj,.pch,.uic,.npm,.yarn,.yarn-cache,__pycache__,node_modules,node_packages,nbproject,.terraform,.venv,venv,core-dumps,lost+found";
      baloofilerc.General."exclude filters version" = 9;
      dolphinrc.General.FilterBar = true;
      dolphinrc.General.ViewPropsTimestamp = "2026,2,3,6,0,9.449";
      dolphinrc."KFileDialog Settings"."Places Icons Auto-resize" = false;
      dolphinrc."KFileDialog Settings"."Places Icons Static Size" = 22;
      dolphinrc."Notification Messages".warnAboutRisksBeforeActingAsAdmin = false;
      dolphinrc.PreviewSettings.Plugins = "appimagethumbnail,audiothumbnail,comicbookthumbnail,cursorthumbnail,directorythumbnail,djvuthumbnail,ebookthumbnail,exrthumbnail,imagethumbnail,jpegthumbnail,kraorathumbnail,opendocumentthumbnail,svgthumbnail,windowsexethumbnail,windowsimagethumbnail,fontthumbnail,blenderthumbnail,ffmpegthumbs,gsthumbnail,mobithumbnail,rawthumbnail";
      kactivitymanagerdrc.activities.ba536fc0-033d-4650-aad9-190e4892e3e4 = "Default";
      katerc.General."Days Meta Infos" = 30;
      katerc.General.PinnedDocuments = "";
      katerc.General."Save Meta Infos" = true;
      katerc.General."Show Full Path in Title" = false;
      katerc.General."Show Menu Bar" = true;
      katerc.General."Show Status Bar" = true;
      katerc.General."Show Tab Bar" = true;
      katerc.General."Show Url Nav Bar" = true;
      katerc."KTextEditor Renderer"."Animate Bracket Matching" = false;
      katerc."KTextEditor Renderer"."Auto Color Theme Selection" = true;
      katerc."KTextEditor Renderer"."Color Theme" = "Breeze Dark";
      katerc."KTextEditor Renderer"."Line Height Multiplier" = 1;
      katerc."KTextEditor Renderer"."Show Indentation Lines" = false;
      katerc."KTextEditor Renderer"."Show Whole Bracket Expression" = false;
      katerc."KTextEditor Renderer"."Text Font" = "Roboto Mono,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";
      katerc."KTextEditor Renderer"."Text Font Features" = "";
      katerc."KTextEditor Renderer"."Word Wrap Marker" = false;
      katerc.filetree.editShade = "31,81,106";
      katerc.filetree.listMode = false;
      katerc.filetree.middleClickToClose = false;
      katerc.filetree.shadingEnabled = true;
      katerc.filetree.showCloseButton = false;
      katerc.filetree.showFullPathOnRoots = false;
      katerc.filetree.showToolbar = true;
      katerc.filetree.sortRole = 0;
      katerc.filetree.viewShade = "81,49,95";
      kcminputrc.Keyboard.RepeatDelay = 250;
      kcminputrc.Keyboard.RepeatRate = 35;
      kcminputrc."Libinput/1133/50504/Logitech USB Receiver Mouse".ScrollFactor = 1;
      kcminputrc."Libinput/14000/12290/RDMCTMZT EVO80 2.4G Consumer Control".ScrollFactor = 1.5;
      kcminputrc."Libinput/14000/12290/RDMCTMZT EVO80 2.4G Mouse".PointerAcceleration = "-0.100";
      kcminputrc."Libinput/14000/12290/RDMCTMZT EVO80 2.4G Mouse".PointerAccelerationProfile = 1;
      kcminputrc."Libinput/14000/12290/RDMCTMZT EVO80 2.4G Mouse".ScrollFactor = 1.5;
      kcminputrc."Libinput/5426/185/Razer Razer Basilisk V3 X HyperSpeed".PointerAccelerationProfile = 1;
      kcminputrc.Mouse.cursorTheme = "Breeze_Light";
      kded5rc.Module-device_automounter.autoload = false;
      kdeglobals.General.XftHintStyle = "hintslight";
      kdeglobals.General.XftSubPixel = "none";
      kdeglobals.General.fixed = "Iosevka Nerd Font Mono,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";
      kdeglobals.General.font = "Iosevka Nerd Font,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";
      kdeglobals.General.menuFont = "Iosevka Nerd Font,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";
      kdeglobals.General.smallestReadableFont = "Iosevka Nerd Font,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";
      kdeglobals.General.toolBarFont = "Iosevka Nerd Font,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";
      kdeglobals.Icons.Theme = "Papirus-Dark";
      kdeglobals.KDE.AnimationDurationFactor = 0;
      kdeglobals.KDE.ShowDeleteCommand = false;
      kdeglobals.KDE.contrast = 4;
      kdeglobals.KDE.frameContrast = 0.2;
      kdeglobals."KFileDialog Settings"."Allow Expansion" = false;
      kdeglobals."KFileDialog Settings"."Automatically select filename extension" = true;
      kdeglobals."KFileDialog Settings"."Breadcrumb Navigation" = true;
      kdeglobals."KFileDialog Settings"."Decoration position" = 2;
      kdeglobals."KFileDialog Settings"."Show Full Path" = false;
      kdeglobals."KFileDialog Settings"."Show Inline Previews" = true;
      kdeglobals."KFileDialog Settings"."Show Preview" = false;
      kdeglobals."KFileDialog Settings"."Show Speedbar" = true;
      kdeglobals."KFileDialog Settings"."Show hidden files" = false;
      kdeglobals."KFileDialog Settings"."Sort by" = "Name";
      kdeglobals."KFileDialog Settings"."Sort directories first" = true;
      kdeglobals."KFileDialog Settings"."Sort hidden files last" = false;
      kdeglobals."KFileDialog Settings"."Sort reversed" = false;
      kdeglobals."KFileDialog Settings"."Speedbar Width" = 137;
      kdeglobals."KFileDialog Settings"."View Style" = "DetailTree";
      kdeglobals."KShortcutsDialog Settings"."Dialog Size" = "600,480";
      kdeglobals.PreviewSettings.EnableRemoteFolderThumbnail = false;
      kdeglobals.PreviewSettings.MaximumRemoteSize = 0;
      kdeglobals.WM.activeBackground = "20,26,33,216";
      kdeglobals.WM.activeBlend = "20,26,33";
      kdeglobals.WM.activeFont = "Iosevka Nerd Font,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";
      kdeglobals.WM.activeForeground = "211,218,227";
      kdeglobals.WM.inactiveBackground = "47,52,63";
      kdeglobals.WM.inactiveBlend = "47,52,63";
      kdeglobals.WM.inactiveForeground = "102,106,115,216";
      kiorc.Confirmations.ConfirmDelete = true;
      kiorc.Confirmations.ConfirmEmptyTrash = true;
      kiorc.Confirmations.ConfirmTrash = false;
      kiorc."Executable scripts".behaviourOnLaunch = "alwaysAsk";
      kscreenlockerrc.Daemon.LockGrace = 30;
      kscreenlockerrc.Daemon.Timeout = 15;
      kscreenlockerrc."Greeter/Wallpaper/org.kde.image/General".Image =
        "file:///nix/store/ihggh8jaf3yqx19856cd2ifb3xxyga8h-plasma-workspace-wallpapers-6.5.5/share/wallpapers/Path/";
      kscreenlockerrc."Greeter/Wallpaper/org.kde.image/General".PreviewImage =
        "file:///nix/store/ihggh8jaf3yqx19856cd2ifb3xxyga8h-plasma-workspace-wallpapers-6.5.5/share/wallpapers/Path/";
      kservicemenurc.Show.compressfileitemaction = true;
      kservicemenurc.Show.extractfileitemaction = true;
      kservicemenurc.Show.filelight = true;
      kservicemenurc.Show.forgetfileitemaction = true;
      kservicemenurc.Show.hidefileitemaction = false;
      kservicemenurc.Show.installFont = true;
      kservicemenurc.Show.kactivitymanagerd_fileitem_linking_plugin = true;
      kservicemenurc.Show.kdeconnectfileitemaction = true;
      kservicemenurc.Show.kio-admin = true;
      kservicemenurc.Show.kompare = true;
      kservicemenurc.Show.makefileactions = true;
      kservicemenurc.Show.mountisoaction = true;
      kservicemenurc.Show.movetonewfolderitemaction = true;
      kservicemenurc.Show.runInKonsole = true;
      kservicemenurc.Show.setfoldericonitemaction = true;
      kservicemenurc.Show.slideshowfileitemaction = true;
      kservicemenurc.Show.tagsfileitemaction = true;
      kservicemenurc.Show.wallpaperfileitemaction = true;
      ksplashrc.KSplash.Theme = "a2n.kuro";
      ktrashrc."\\/home\\/zachary\\/.local\\/share\\/Trash".Days = 14;
      ktrashrc."\\/home\\/zachary\\/.local\\/share\\/Trash".LimitReachedAction = 0;
      ktrashrc."\\/home\\/zachary\\/.local\\/share\\/Trash".Percent = 10;
      ktrashrc."\\/home\\/zachary\\/.local\\/share\\/Trash".UseSizeLimit = true;
      ktrashrc."\\/home\\/zachary\\/.local\\/share\\/Trash".UseTimeLimit = true;
      kuriikwsfilterrc.General.EnableWebShortcuts = true;
      kuriikwsfilterrc.General.KeywordDelimiter = ":";
      kuriikwsfilterrc.General.PreferredWebShortcuts = "";
      kuriikwsfilterrc.General.UsePreferredWebShortcutsOnly = false;
      kwalletrc.Wallet."First Use" = false;
      kwinrc.Desktops.Id_1 = "d25b7117-cea6-4134-a15b-6d32f80ee72b";
      kwinrc.Desktops.Number = 1;
      kwinrc.Desktops.Rows = 1;
      kwinrc.NightColor.Active = true;
      kwinrc.NightColor.Mode = "Constant";
      kwinrc.NightColor.NightTemperature = 1800;
      kwinrc."Tiling/6658d5bc-2de5-5706-a3dc-884add4e97b7".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/6bc5a7fa-b895-5b89-bf84-27564dbc5aa7".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/7418b520-0e3e-5a43-8c74-67b2ea22689f".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/92e842d7-5928-5c43-884a-4912e7cc82ed".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/c8ff2fd5-a94f-5fe9-94b7-f971efb89d13"."[Tiling][d25b7117-cea6-4134-a15b-6d32f80ee72b][]" =
        "";
      kwinrc."Tiling/c8ff2fd5-a94f-5fe9-94b7-f971efb89d13".padding = 4;
      kwinrc."Tiling/c8ff2fd5-a94f-5fe9-94b7-f971efb89d13".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":[{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}]}";
      kwinrc."Tiling/c8ff2fd5-a94f-5fe9-94b7-f971efb89d13".x5bTilingx5dx5bd25b7117-cea6-4134-a15b-6d32f80ee72bx5dx5bx5d =
        "";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/097a6db8-c39d-4f4e-a7e8-364b2feeb3d2".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/0f0b04cd-f5c1-43e7-b520-0fbbca1ecfdd".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/10578bb0-fa93-4011-9cbd-5b762869c09e".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/1310af3f-a8ce-42d0-b1e5-1b2e8bfe782d".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/29030351-36e1-4fa9-a952-dbf738c962f2".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/313113fa-87c4-4baa-baba-b99da52a8806".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/389705ab-2ae2-41ae-b63f-7232bc66b8e2".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/3ca1afd6-cd4b-4d5d-bcf8-0eb799973abb".padding =
        4;
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/3ca1afd6-cd4b-4d5d-bcf8-0eb799973abb".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":\x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}\x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/413b1466-d2dc-43db-bbe9-83099bca69f1".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/43f87bd4-3ee9-4b20-8dcd-2462189745d4".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/4ea219c1-167a-414a-b54e-a760f2846ddc".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/6846e5d0-802d-4b18-a38c-698fed7c72e7".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/73d97fd0-50b9-41a7-b451-f9f3ed37ecc4".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/75005aca-ba54-4536-981e-bbc75317f4be".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/78ae8fe8-6d45-40eb-a150-bf4f1957686e".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/a17195a3-8a08-41a8-909e-cb7fbb2d97e2".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/ad4f99d2-5fa1-4f77-a7d4-45f72fda8566".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/cf868cde-6dea-4343-a202-068da40ad281".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/d531c95f-540c-49f6-b942-f38811bc1616".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/e721b97b-cff8-4146-bf04-dbdd6a7975f6".padding =
        4;
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/e721b97b-cff8-4146-bf04-dbdd6a7975f6".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":\x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}\x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/e9b0be32-fb87-4193-afa6-64e92e8ae3e9".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc."Tiling/d25b7117-cea6-4134-a15b-6d32f80ee72b/ece8aa73-345e-41c5-99a8-d16f38222487".tiles =
        "{\"layoutDirection\":\"horizontal\",\"tiles\":x5b{\"width\":0.25},{\"width\":0.5},{\"width\":0.25}x5d}";
      kwinrc.Xwayland.Scale = 1;
      kwinrc.Xwayland.XwaylandEisNoPromptApps = "python";
      kwinrc."org.kde.kdecoration2".theme = "__aurorae__svg__MoeDark";
      kxkbrc.Layout.Model = "pc86";
      kxkbrc.Layout.Options = "caps:capslock";
      kxkbrc.Layout.ResetOldOptions = true;
      plasma-localerc.Formats.LANG = "en_US.UTF-8";
      plasmanotifyrc."Applications/com.github.persepolisdm.persepolis".Seen = true;
      plasmanotifyrc."Applications/com.usebottles.bottles".Seen = true;
      plasmanotifyrc."Applications/com.vivaldi.Vivaldi".Seen = true;
      plasmanotifyrc."Applications/goofcord".Seen = true;
      plasmanotifyrc."Applications/org.qbittorrent.qBittorrent".Seen = true;
      plasmanotifyrc."Applications/proton-mail".Seen = true;
      plasmanotifyrc."Applications/vesktop".Seen = true;
      plasmanotifyrc."Applications/vivaldi-stable".Seen = true;
      plasmanotifyrc."Applications/zen".Seen = true;
      plasmaparc.General.AudioFeedback = false;
      plasmaparc.General.RaiseMaximumVolume = true;
      plasmaparc.General.VolumeStep = 2;
      plasmarc.Theme.name = "Aritim-Dark-Flat-Solid";
      plasmarc.Wallpapers.usersWallpapers = "";
      spectaclerc.General.autoSaveImage = true;
      spectaclerc.General.clipboardGroup = "PostScreenshotCopyImage";
      spectaclerc.General.rememberSelectionRect = "Never";
      spectaclerc.General.useReleaseToCapture = true;
      spectaclerc.GuiConfig.captureMode = 0;
      spectaclerc.ImageSave.imageFilenameTemplate = "<yyyy>-<MM>-<dd>_<hh>:<mm>:<ss><Ap>";
      spectaclerc.ImageSave.lastImageSaveLocation = "file:///home/zachary/Desktop/screenshot.png";
      spectaclerc.ImageSave.translatedScreenshotsFolder = "Screenshots";
      spectaclerc.VideoSave.translatedScreencastsFolder = "Screencasts";
      spectaclerc.VideoSave.videoFilenameTemplate = "<yyyy>-<MM>-<dd>_<hh>:<mm>:<ss><Ap>";
      spectaclerc.ViewerWindow."2 screens: Height" = 548;
      spectaclerc.ViewerWindow."2 screens: Width" = 741;
    };
    dataFile = {
      "kate/anonymous.katesession"."Document 0".URL = "";
      "kate/anonymous.katesession"."Document 1".URL = "file:///home/zachary/docker/vllm-radiance/.env";
      "kate/anonymous.katesession"."Kate Plugins".bookmarksplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".cmaketoolsplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".compilerexplorer = false;
      "kate/anonymous.katesession"."Kate Plugins".eslintplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".externaltoolsplugin = true;
      "kate/anonymous.katesession"."Kate Plugins".formatplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katebacktracebrowserplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katebuildplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katecloseexceptplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katecolorpickerplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katectagsplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katefilebrowserplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katefiletreeplugin = true;
      "kate/anonymous.katesession"."Kate Plugins".kategdbplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".kategitblameplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katekonsoleplugin = true;
      "kate/anonymous.katesession"."Kate Plugins".kateprojectplugin = true;
      "kate/anonymous.katesession"."Kate Plugins".katereplicodeplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katesearchplugin = true;
      "kate/anonymous.katesession"."Kate Plugins".kateshownonprintableplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katesnippetsplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katesqlplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katesymbolviewerplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katexmlcheckplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".katexmltoolsplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".keyboardmacrosplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".ktexteditorpreviewplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".latexcompletionplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".lspclientplugin = true;
      "kate/anonymous.katesession"."Kate Plugins".openlinkplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".rainbowparens = false;
      "kate/anonymous.katesession"."Kate Plugins".rbqlplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".tabswitcherplugin = true;
      "kate/anonymous.katesession"."Kate Plugins".templateplugin = false;
      "kate/anonymous.katesession"."Kate Plugins".textfilterplugin = true;
      "kate/anonymous.katesession".MainWindow0."Active ViewSpace" = 0;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-H-Splitter = "0,769,0";
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-0-Bar-0-TvList =
        "kate_private_plugin_katefiletreeplugin,kateproject,kateprojectgit,lspclient_symbol_outline";
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-0-LastSize = 200;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-0-SectSizes = 0;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-0-Splitter = 601;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-1-Bar-0-TvList = "";
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-1-LastSize = 200;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-1-SectSizes = 0;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-1-Splitter = 601;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-2-Bar-0-TvList = "";
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-2-LastSize = 200;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-2-SectSizes = 0;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-2-Splitter = 769;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-3-Bar-0-TvList =
        "output,diagnostics,kate_plugin_katesearch,kateprojectinfo,kate_private_plugin_katekonsoleplugin";
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-3-LastSize = 200;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-3-SectSizes = 0;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-3-Splitter = 466;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-Style = 2;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-Sidebar-Visible = true;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-diagnostics-Position = 3;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-diagnostics-Show-Button-In-Sidebar =
        true;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-diagnostics-Visible = false;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kate_plugin_katesearch-Position = 3;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kate_plugin_katesearch-Show-Button-In-Sidebar =
        true;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kate_plugin_katesearch-Visible = false;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kate_private_plugin_katefiletreeplugin-Position =
        0;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kate_private_plugin_katefiletreeplugin-Show-Button-In-Sidebar =
        true;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kate_private_plugin_katefiletreeplugin-Visible =
        false;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kate_private_plugin_katekonsoleplugin-Position =
        3;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kate_private_plugin_katekonsoleplugin-Show-Button-In-Sidebar =
        true;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kate_private_plugin_katekonsoleplugin-Visible =
        false;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kateproject-Position = 0;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kateproject-Show-Button-In-Sidebar =
        true;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kateproject-Visible = false;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kateprojectgit-Position = 0;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kateprojectgit-Show-Button-In-Sidebar =
        true;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kateprojectgit-Visible = false;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kateprojectinfo-Position = 3;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kateprojectinfo-Show-Button-In-Sidebar =
        true;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-kateprojectinfo-Visible = false;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-lspclient_symbol_outline-Position = 0;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-lspclient_symbol_outline-Show-Button-In-Sidebar =
        true;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-lspclient_symbol_outline-Visible = false;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-output-Position = 3;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-output-Show-Button-In-Sidebar = true;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-ToolView-output-Visible = false;
      "kate/anonymous.katesession".MainWindow0.Kate-MDI-V-Splitter = "0,601,0";
      "kate/anonymous.katesession"."MainWindow0 Settings".WindowState = 8;
      "kate/anonymous.katesession"."MainWindow0-Splitter 0".Children = "MainWindow0-ViewSpace 0";
      "kate/anonymous.katesession"."MainWindow0-Splitter 0".Orientation = 1;
      "kate/anonymous.katesession"."MainWindow0-Splitter 0".Sizes = 769;
      "kate/anonymous.katesession"."MainWindow0-ViewSpace 0"."Active View" = 1;
      "kate/anonymous.katesession"."MainWindow0-ViewSpace 0".Count = 2;
      "kate/anonymous.katesession"."MainWindow0-ViewSpace 0".Documents = "0,1";
      "kate/anonymous.katesession"."MainWindow0-ViewSpace 0"."View 0" = 0;
      "kate/anonymous.katesession"."MainWindow0-ViewSpace 0"."View 1" = 1;
      "kate/anonymous.katesession"."MainWindow0-ViewSpace 0 0".CursorColumn = 37;
      "kate/anonymous.katesession"."MainWindow0-ViewSpace 0 0".CursorLine = 10;
      "kate/anonymous.katesession"."Open Documents".Count = 2;
      "kate/anonymous.katesession"."Open MainWindows".Count = 1;
      "kate/anonymous.katesession"."Plugin:kateprojectplugin:".projects = "";
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".BinaryFiles = false;
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".CurrentExcludeFilter = "-1";
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".CurrentFilter = "-1";
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".ExcludeFilters = "";
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".ExpandSearchResults = false;
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".Filters = "";
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".FollowSymLink = false;
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".HiddenFiles = false;
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".MatchCase = false;
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".Place = 1;
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".Recursive = true;
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".Replaces = "";
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".Search = "";
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".SearchAsYouTypeAllProjects =
        true;
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".SearchAsYouTypeCurrentFile =
        true;
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".SearchAsYouTypeFolder = true;
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".SearchAsYouTypeOpenFiles = true;
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".SearchAsYouTypeProject = true;
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".SearchDiskFiles = "";
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".SearchDiskFiless = "";
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".SizeLimit = 128;
      "kate/anonymous.katesession"."Plugin:katesearchplugin:MainWindow:0".UseRegExp = false;
    };
  };
}
