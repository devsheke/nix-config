{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.programs.rose-pine-shell;
  colors = config.lib.stylix.colors.withHashtag;
  json = pkgs.formats.json { };
  customizedDms =
    inputs.dms.packages.${pkgs.stdenv.hostPlatform.system}.dms-shell.overrideAttrs
      (old: {
        postInstall = old.postInstall + ''
          chmod -R u+w $out/share/quickshell/dms
          ${pkgs.patch}/bin/patch --batch --forward --fuzz=0 -p1 -d $out/share/quickshell/dms < ${./rose-pine-shell/shell.patch}
          cp -r ${./rose-pine-shell/qml}/. $out/share/quickshell/dms/
          substituteInPlace $out/share/quickshell/dms/Modules/ControlCenter/Components/RoseNvidiaMetrics.qml \
            --replace-fail '@nvidiaMetricsPython@' '${pkgs.python3}/bin/python' \
            --replace-fail '@nvidiaMetricsScript@' '${../../../scripts/rose-pine-nvidia-metrics.py}'
          substituteInPlace $out/share/quickshell/dms/Modules/ControlCenter/Components/RoseFanMetrics.qml \
            --replace-fail '@fanMetricsPython@' '${pkgs.python3}/bin/python' \
            --replace-fail '@fanMetricsScript@' '${../../../scripts/rose-pine-fan-metrics.py}'
        '';
      });
  calculatorSource = pkgs.fetchFromGitHub {
    owner = "rochacbruno";
    repo = "DankCalculator";
    rev = "c9fbbe921e9afeb92f4e92390e9fc05f006f0373";
    sha256 = "1bw92awx8wa9vj01hwg0ji3z87i43g1808b1yf5clni0vay578bn";
  };
  calculator = pkgs.runCommand "rose-pine-calculator-0.3.4" { } ''
    mkdir -p $out
    cp -r ${calculatorSource}/. $out/
    chmod -R u+w $out
    cp ${./rose-pine-shell/QalcService.qml} $out/QalcService.qml
    substituteInPlace $out/CalculatorLauncher.qml \
      --replace-fail '["dms", "cl", "copy", text]' '["dms", "cl", "copy", "--", text]' \
      --replace-fail 'action: "copy:" + result,' 'action: result.startsWith("Error:") ? "none" : "copy:" + result,'
  '';
  theme = {
    name = "Rose Pine Glass";
    primary = colors.base0A;
    primaryText = colors.base00;
    primaryContainer = colors.base02;
    secondary = colors.base0D;
    surface = colors.base00;
    surfaceText = colors.base05;
    surfaceVariant = colors.base02;
    surfaceVariantText = colors.base04;
    surfaceTint = colors.base0A;
    background = colors.base00;
    backgroundText = colors.base05;
    outline = colors.base0F;
    surfaceContainerLowest = colors.base00;
    surfaceContainerLow = colors.base01;
    surfaceContainer = colors.base00;
    surfaceContainerHigh = colors.base02;
    surfaceContainerHighest = colors.base02;
    error = colors.base08;
    warning = colors.base09;
    info = colors.base0C;
  };
  themeFile = json.generate "rose-pine-glass.json" {
    dark = theme;
    light = theme;
  };
  sessionDefaults = json.generate "rose-pine-shell-session.json" {
    configVersion = 7; # DMS 2.0 session schema
    isLightMode = false;
    themeModeAutoEnabled = false;
    wallpaperPathDark = toString cfg.wallpaper;
    wallpaperPathLight = toString cfg.wallpaper;
    wallpaperCyclingEnabled = false;
    terminalOverride = "ghostty";
    dockPins.dock = cfg.pinnedApps;
  };
  seedSession = pkgs.writeShellScript "rose-pine-shell-seed-session" ''
    set -eu
    state_root="''${XDG_STATE_HOME:-$HOME/.local/state}"
    ${pkgs.python3}/bin/python ${../../../scripts/migrate-rose-pine-shell-session.py} \
      "$state_root/dms" ${sessionDefaults} --legacy-dir "$state_root/DankMaterialShell"
    ${pkgs.coreutils}/bin/install -d -m 700 \
      "''${XDG_DATA_HOME:-$HOME/.local/share}/khal/calendars/personal"
  '';
in
{
  options.programs.rose-pine-shell = {
    enable = lib.mkEnableOption "the Rose Pine glass desktop shell";
    wallpaper = lib.mkOption {
      type = lib.types.path;
      default = config.stylix.image;
      description = "Wallpaper used to seed the writable DMS session.";
    };
    pinnedApps = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "com.mitchellh.ghostty"
        "org.kde.dolphin"
        "zen"
        "md.obsidian.Obsidian"
        "onlyoffice-desktopeditors"
        "chatgpt"
        "spotify"
        "steam"
      ];
      description = "Desktop-entry IDs used for the initial dock pins.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Stylix's automatic DMS target also makes session.json read-only. Build a
    # palette from Stylix here instead, so wallpaper, DND and pins can persist.
    stylix.targets.dank-material-shell.enable = false;

    programs.dank-material-shell = {
      enable = true;
      package = customizedDms;
      systemd.enable = true;
      systemd.target = "graphical-session.target";
      enableDynamicTheming = false;
      enableAudioWavelength = false;
      enableSystemMonitoring = true;
      enableCalendarEvents = true;
      session = { };
      plugins.calculator = {
        src = calculator;
        settings = {
          trigger = "=";
          noTrigger = false;
          calcEngine = "qalc";
          qalcCommand = ''${pkgs.libqalculate}/bin/qalc --defaults -t --set "decimal comma off" --set "update exchange rates 1"'';
          persistHistoryOnFile = false;
        };
      };
      clipboardSettings = {
        disabled = true;
        disableHistory = true;
        disablePersist = true;
      };

      # Native DMS 2.0 settings (schema 42); widget options belong to instances.
      settings = {
        acLockTimeout = 0;
        acMonitorTimeout = 0;
        acSuspendTimeout = 0;
        audioVisualizerEnabled = false;
        barConfigs = [
          {
            attachToScreenEdge = true;
            autoHide = false;
            barInsetPadding = 0;
            barLengthPadding = 0;
            borderEnabled = false;
            bottomGap = 0;
            centerWidgets = [ "clock" ];
            enabled = true;
            fontScale = 1.1;
            hoverPopouts = false;
            iconScale = 1;
            id = "default";
            innerPadding = 0;
            leftWidgets = [
              "powerMenuButton"
              {
                id = "workspaceSwitcher";
                enabled = true;
                showWorkspaceIndex = false;
                showWorkspaceApps = false;
                groupWorkspaceApps = true;
                groupActiveWorkspaceApps = true;
              }
              {
                id = "focusedWindow";
                enabled = true;
                focusedWindowSize = 0;
              }
            ];
            name = "Rose Pine Menu Bar";
            popupGapsAuto = false;
            popupGapsManual = 8;
            position = 0;
            rightWidgets = [
              "music"
              "wifiButton"
              "bluetoothButton"
              "volumeButton"
              "systemMetricsButton"
              {
                id = "battery";
                enabled = true;
                showBatteryPercent = true;
                batteryStyle = "icon";
              }
              "notificationButton"
              {
                id = "controlCenterButton";
                enabled = true;
                showNetworkIcon = false;
                showVpnIcon = false;
                showBluetoothIcon = false;
                showAudioIcon = false;
                showAudioPercent = false;
                showBrightnessIcon = false;
                showBatteryIcon = false;
                showPrinterIcon = false;
                showScreenSharingIcon = false;
                showIdleInhibitorIcon = false;
                showDoNotDisturbIcon = false;
                controlCenterGroupOrder = [ ];
              }
              {
                id = "systemTray";
                enabled = true;
                trayMaxVisibleItems = 4;
                trayIconSpacing = 4;
              }
            ];
            screenPreferences = [ "all" ];
            scrollEnabled = true;
            scrollYBehavior = "workspace";
            shadowIntensity = 0;
            showOnLastDisplay = true;
            spacing = 4;
            squareCorners = true;
            transparency = 0.85;
            useOverlayLayer = false;
            visible = true;
            widgetOutlineEnabled = false;
            widgetPadding = 6;
            widgetTransparency = 0;
            followInterfaceStyle = false;
            widgetFollowInterfaceStyle = false;
          }
        ];
        barElevationEnabled = false;
        batteryLockTimeout = 0;
        batteryMonitorTimeout = 0;
        batterySuspendTimeout = 0;
        blurBorderColor = "outline";
        blurBorderEnabled = true;
        blurBorderOpacity = 0.35;
        blurEnabled = true;
        blurForegroundLayers = true;
        calendarBackend = "khal";
        clockDateFormat = "ddd MMM dd HH:mm yyyy";
        clockFormat = "24h";
        configVersion = 42;
        controlCenterWidgets = [
          {
            id = "user";
            enabled = true;
            w = 5;
            h = 1;
          }
          {
            id = "settings";
            enabled = true;
            w = 1;
            h = 1;
            small = true;
          }
          {
            id = "lock";
            enabled = true;
            w = 1;
            h = 1;
            small = true;
          }
          {
            id = "power";
            enabled = true;
            w = 1;
            h = 1;
            small = true;
          }
          {
            enabled = true;
            id = "volumeSlider";
            w = 4;
            h = 1;
          }
          {
            enabled = true;
            id = "brightnessSlider";
            w = 4;
            h = 1;
          }
          {
            enabled = true;
            id = "wifi";
            w = 4;
            h = 1;
          }
          {
            enabled = true;
            id = "bluetooth";
            w = 4;
            h = 1;
          }
          {
            enabled = true;
            id = "audioOutput";
            w = 4;
            h = 1;
          }
          {
            enabled = true;
            id = "audioInput";
            w = 4;
            h = 1;
          }
          {
            enabled = true;
            id = "battery";
            w = 4;
            h = 1;
          }
          {
            enabled = true;
            id = "doNotDisturb";
            w = 4;
            h = 1;
          }
          {
            id = "edit";
            enabled = true;
            w = 1;
            h = 1;
            small = true;
          }
          {
            id = "runningApps";
            enabled = true;
            w = 4;
            h = 1;
            small = true;
            col = 0;
            row = 6;
          }
        ];
        currentThemeName = "custom";
        customPowerActionLock = "${pkgs.hyprlock}/bin/hyprlock";
        customThemeFile = toString themeFile;
        dankLauncherV2Size = "compact";
        dashTabs = [
          {
            enabled = true;
            id = "overview";
          }
          {
            enabled = true;
            id = "media";
          }
          {
            enabled = true;
            id = "wallpaper";
          }
          {
            enabled = false;
            id = "weather";
          }
          {
            enabled = true;
            id = "settings";
          }
        ];
        defaultTaskCalendarId = "personal";
        enableRippleEffects = false;
        fontFamily = config.stylix.fonts.monospace.name;
        fontScale = 1;
        foregroundLayerTransparency = 0.9;
        frameEnabled = false;
        iconThemeDark = config.gtk.iconTheme.name;
        iconThemeLight = config.gtk.iconTheme.name;
        launcherStyle = "spotlight";
        launcherUseOverlayLayer = true;
        lockAtStartup = false;
        lockBeforeSuspend = false;
        loginctlLockIntegration = false;
        m3ElevationIntensity = 6;
        m3ElevationOpacity = 25;
        monoFontFamily = config.stylix.fonts.monospace.name;
        notificationDndAllowCritical = true;
        notificationHistoryEnabled = true;
        notificationHistoryMaxCount = 100;
        notificationPopupPosition = 0;
        osdAlwaysShowValue = true;
        osdBrightnessEnabled = true;
        osdMicMuteEnabled = true;
        osdVolumeEnabled = true;
        popupTransparency = 0.9;
        powerMenuActions = [
          "lock"
          "suspend"
          "logout"
          "reboot"
          "poweroff"
        ];
        rememberLastQuery = false;
        runDmsMatugenTemplates = false;
        runUserMatugenTemplates = false;
        screenPreferences = { };
        showSeconds = false;
        soundsEnabled = false;
        springBounce = 0;
        syncModeWithPortal = false;
        updaterCheckOnStart = false;
        useAutoLocation = false;
        weatherEnabled = false;
        widgetBackgroundColor = "sc";
        radiusStrength = 50;
        dockConfigs = [
          {
            id = "dock";
            name = "Dock";
            enabled = true;
            screenPreferences = [ "all" ];
            showOnLastDisplay = true;
            position = 1;
            mode = "compact";
            taskbarAlign = "center";
            widgetExpansion = "popout";
            iconSize = 44;
            spacing = 8;
            itemSpacing = 4;
            margin = 0;
            bottomGap = 12;
            transparency = 0.8;
            followInterfaceStyle = false;
            autoHide = true;
            smartAutoHide = false;
            useOverlayLayer = false;
            editOnRightClick = false;
            showOnFullscreen = false;
            openOnOverview = false;
            groupByApp = true;
            separatePinnedAndRunningApps = false;
            restoreSpecialWorkspaceOnClick = true;
            isolateDisplays = false;
            indicatorStyle = "circle";
            borderEnabled = true;
            borderColor = "outline";
            borderOpacity = 0.35;
            borderThickness = 1;
            launcherEnabled = false;
            launcherLogoMode = "apps";
            launcherLogoCustomPath = "";
            launcherLogoColorOverride = "";
            launcherLogoSizeOffset = 0;
            launcherLogoBrightness = 0.5;
            launcherLogoContrast = 1;
            maxVisibleApps = 0;
            maxVisibleRunningApps = 0;
            showOverflowBadge = true;
            showTrash = false;
            trashFileManager = "default";
            trashCustomCommand = "";
            magnification = false;
            magnificationScale = 130;
            magnificationProfile = "parabolic";
            magnificationExpand = false;
            order = [ ];
            widgets = [
              {
                id = "dock_launcher";
                widgetId = "dockLauncher";
                enabled = true;
              }
              {
                id = "dock_apps";
                widgetId = "appsDock";
                enabled = true;
              }
              {
                id = "dock_trash";
                widgetId = "dockTrash";
                enabled = true;
              }
            ];
          }
        ];
        animationDuration = 180;
        notificationAnimationDuration = 180;
        blurBorderSeeded = true;
        popoutAnimationDuration = 180;
        modalAnimationDuration = 180;
        modalDarkenBackground = false;
        spotlightSectionViewModes = {
          apps = "list";
        };
      };
    };

    home.packages = [ pkgs.libqalculate ];

    systemd.user.services.dms.Service = {
      ExecStartPre = [ (toString seedSession) ];
      Environment = [
        "DMS_DISABLE_POLKIT=1"
        "DMS_DISABLE_MATUGEN=1"
        "TERMINAL=ghostty"
      ];
    };

    # BlueZ/NetworkManager remain enabled; DMS supplies their tray controls.
    xdg.configFile."autostart/blueman.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Blueman Applet
      Hidden=true
    '';
    xdg.configFile."autostart/nm-applet.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=NetworkManager Applet
      Hidden=true
    '';

    xdg.configFile."khal/config".text = ''
      [calendars]
      [[personal]]
      path = ${config.xdg.dataHome}/khal/calendars/personal
      type = calendar

      [locale]
      timeformat = %H:%M
      dateformat = %Y-%m-%d
      longdateformat = %Y-%m-%d
      datetimeformat = %Y-%m-%d %H:%M
      longdatetimeformat = %Y-%m-%d %H:%M
      default_timezone = Asia/Kolkata
      local_timezone = Asia/Kolkata

      [default]
      default_calendar = personal
    '';
  };
}
