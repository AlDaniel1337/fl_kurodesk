// ignore_for_file: deprecated_member_use

import 'package:window_manager/window_manager.dart';
import 'package:material_ui/material_ui.dart';



class WindowManagerPlugin {

  static bool _isAlwaysOnTop = true;
  static bool get isPinned => _isAlwaysOnTop;
  
  static const Size _normalSize = Size(230, 275);
  static const Size _mediumSize = Size(170, 140);
  static const Size _selectorSize = Size(400, 460);
  static const Size _miniSize = Size(150, 46);
  

  //: Initialization
  /// Initializes the window manager and sets up the main window.
  static Future<void> init() async {

    await windowManager.ensureInitialized();
    await windowManager.setMaximizable(false);

    const windowOptions = WindowOptions(
      title: 'Kurodesk',
      size: Size(230, 275),
      minimumSize: _miniSize,
      maximumSize: _selectorSize,
      center: true,
      backgroundColor: Colors.transparent,
      alwaysOnTop: true,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.hidden,
    );

    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.setMaximizable(false);
      await windowManager.setAsFrameless();
      await windowManager.setResizable(false);
      await windowManager.show();
      await windowManager.focus();
    });
  }


  //: Always-On-Top
  /// Toggles the always-on-top state of the current window.
  static void toggleAlwaysOnTop() {
    _isAlwaysOnTop = !_isAlwaysOnTop;
    windowManager.setAlwaysOnTop(_isAlwaysOnTop);
  }


  //: Window Controls
  /// Minimizes the current window.
  static void minimize() {
    windowManager.minimize();
  }
  
  /// Closes the current window.
  static void close() {
    windowManager.close();
  }


  //: Change Window Size
  /// Sets the size of the current window.
  static void setSize(Size size, {bool animate = false}) {
    windowManager.setSize(size, animate: animate);
  }

  
  /// Sets the window to mini mode based on the group name.
  static Future<void> setMiniMode(String groupName) async {
    await windowManager.setOpacity(0.80);
    
    double width = 40 + (groupName.length * 18.0);
    await windowManager.setSize(Size(width, _miniSize.height), animate: true);
  }



  /// Sets the window to selector mode.
  static Future<void> setSelectorMode() async {
    await windowManager.setOpacity(1.0);
    await windowManager.setSize(_selectorSize, animate: true);
  }


  /// Sets the window size based on the number of groups.
  static Future<void> setSizeBasedOnGroupCount(int currentGroupCount, {bool isMediumMode = false}) async {
    double height = isMediumMode ? _mediumSize.height : _normalSize.height;
    double width  = isMediumMode ? _mediumSize.width  : _normalSize.width;
    double multiplier = isMediumMode ? 1   : 40;
    double opacity    = isMediumMode ? 0.9 : 1.0;
    int maxGroups     = isMediumMode ? 3   : 5;

    // Tamaño de la ventana normal
    if (currentGroupCount > 1 && currentGroupCount <= maxGroups){
      height = height + (currentGroupCount * multiplier);
    }
    else if (currentGroupCount > maxGroups) {
      height = height + (maxGroups * multiplier);
    }
    
    // Tamaño de la ventana mediana
    if ( isMediumMode ) {
      if( currentGroupCount >= maxGroups ){
        height = height + 25;
      }else {
        height = 40 + (currentGroupCount * 45);
      }
    }

    Size extraSize = Size(width, height);
    await windowManager.setSize(extraSize, animate: true);
    await windowManager.setOpacity(opacity);
  }

}