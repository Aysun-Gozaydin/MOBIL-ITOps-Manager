// Bu dosyayı tool/build_icon_font.sh üretir, elle değiştirilmez.
import 'package:flutter/widgets.dart';

/// Uygulamanın tek ikon seti: Material Symbols Rounded (Google, Apache 2.0).
/// Seçili öğede aynı ikonun dolu hali için `Icon(..., fill: 1)` kullanılır.
abstract final class AppIcons {
  static const String fontFamily = 'MaterialSymbolsRounded';

  static const IconData add = IconData(0xe145, fontFamily: fontFamily);
  static const IconData addCircle = IconData(0xe990, fontFamily: fontFamily);
  static const IconData apartment = IconData(0xea40, fontFamily: fontFamily);
  static const IconData arrowBack = IconData(0xe5c4, fontFamily: fontFamily);
  static const IconData assignmentInd = IconData(
    0xe85e,
    fontFamily: fontFamily,
  );
  static const IconData assignmentLate = IconData(
    0xe85f,
    fontFamily: fontFamily,
  );
  static const IconData assignmentReturn = IconData(
    0xe860,
    fontFamily: fontFamily,
  );
  static const IconData autorenew = IconData(0xe863, fontFamily: fontFamily);
  static const IconData barChart = IconData(0xe26b, fontFamily: fontFamily);
  static const IconData bedtime = IconData(0xf159, fontFamily: fontFamily);
  static const IconData build = IconData(0xf8cd, fontFamily: fontFamily);
  static const IconData calendarToday = IconData(
    0xe935,
    fontFamily: fontFamily,
  );
  static const IconData category = IconData(0xe72c, fontFamily: fontFamily);
  static const IconData chatBubble = IconData(0xe0cb, fontFamily: fontFamily);
  static const IconData check = IconData(0xe668, fontFamily: fontFamily);
  static const IconData checkCircle = IconData(0xf0be, fontFamily: fontFamily);
  static const IconData chevronRight = IconData(0xe5cc, fontFamily: fontFamily);
  static const IconData close = IconData(0xe5cd, fontFamily: fontFamily);
  static const IconData cloud = IconData(0xf15c, fontFamily: fontFamily);
  static const IconData cloudOff = IconData(0xe2c1, fontFamily: fontFamily);
  static const IconData cloudSync = IconData(0xeb5a, fontFamily: fontFamily);
  static const IconData computer = IconData(0xe31e, fontFamily: fontFamily);
  static const IconData confirmationNumber = IconData(
    0xe638,
    fontFamily: fontFamily,
  );
  static const IconData delete = IconData(0xe92e, fontFamily: fontFamily);
  static const IconData devices = IconData(0xe326, fontFamily: fontFamily);
  static const IconData doNotDisturbOn = IconData(
    0xf08f,
    fontFamily: fontFamily,
  );
  static const IconData dragHandle = IconData(0xe25d, fontFamily: fontFamily);
  static const IconData edit = IconData(0xf097, fontFamily: fontFamily);
  static const IconData editLocationAlt = IconData(
    0xe1c5,
    fontFamily: fontFamily,
  );
  static const IconData error = IconData(0xf8b6, fontFamily: fontFamily);
  static const IconData event = IconData(0xe878, fontFamily: fontFamily);
  static const IconData eventBusy = IconData(0xe615, fontFamily: fontFamily);
  static const IconData filterList = IconData(0xe152, fontFamily: fontFamily);
  static const IconData group = IconData(0xea21, fontFamily: fontFamily);
  static const IconData help = IconData(0xe8fd, fontFamily: fontFamily);
  static const IconData history = IconData(0xe8b3, fontFamily: fontFamily);
  static const IconData home = IconData(0xe9b2, fontFamily: fontFamily);
  static const IconData hourglassTop = IconData(0xea5b, fontFamily: fontFamily);
  static const IconData inbox = IconData(0xe156, fontFamily: fontFamily);
  static const IconData info = IconData(0xe88e, fontFamily: fontFamily);
  static const IconData keyboardArrowDown = IconData(
    0xe313,
    fontFamily: fontFamily,
  );
  static const IconData keyboardArrowUp = IconData(
    0xe316,
    fontFamily: fontFamily,
  );
  static const IconData keyboardDoubleArrowUp = IconData(
    0xeacf,
    fontFamily: fontFamily,
  );
  static const IconData locationOn = IconData(0xf1db, fontFamily: fontFamily);
  static const IconData lock = IconData(0xe899, fontFamily: fontFamily);
  static const IconData logout = IconData(0xe9ba, fontFamily: fontFamily);
  static const IconData markEmailRead = IconData(
    0xf18c,
    fontFamily: fontFamily,
  );
  static const IconData menu = IconData(0xe5d2, fontFamily: fontFamily);
  static const IconData monitor = IconData(0xef5b, fontFamily: fontFamily);
  static const IconData moreVert = IconData(0xe5d4, fontFamily: fontFamily);
  static const IconData noPhotography = IconData(
    0xf1a8,
    fontFamily: fontFamily,
  );
  static const IconData notifications = IconData(
    0xe7f5,
    fontFamily: fontFamily,
  );
  static const IconData person = IconData(0xf0d3, fontFamily: fontFamily);
  static const IconData personAdd = IconData(0xea4d, fontFamily: fontFamily);
  static const IconData personSearch = IconData(0xf106, fontFamily: fontFamily);
  static const IconData print = IconData(0xe8ad, fontFamily: fontFamily);
  static const IconData priorityHigh = IconData(0xe645, fontFamily: fontFamily);
  static const IconData qrCodeScanner = IconData(
    0xf206,
    fontFamily: fontFamily,
  );
  static const IconData receiptLong = IconData(0xef6e, fontFamily: fontFamily);
  static const IconData refresh = IconData(0xe5d5, fontFamily: fontFamily);
  static const IconData report = IconData(0xf052, fontFamily: fontFamily);
  static const IconData router = IconData(0xe328, fontFamily: fontFamily);
  static const IconData search = IconData(0xef7a, fontFamily: fontFamily);
  static const IconData searchOff = IconData(0xea76, fontFamily: fontFamily);
  static const IconData send = IconData(0xe163, fontFamily: fontFamily);
  static const IconData settings = IconData(0xe8b8, fontFamily: fontFamily);
  static const IconData swapHoriz = IconData(0xe8d4, fontFamily: fontFamily);
  static const IconData terminal = IconData(0xeb8e, fontFamily: fontFamily);
  static const IconData timelapse = IconData(0xe422, fontFamily: fontFamily);
  static const IconData undo = IconData(0xe166, fontFamily: fontFamily);
  static const IconData verifiedUser = IconData(0xf013, fontFamily: fontFamily);
  static const IconData visibility = IconData(0xe8f4, fontFamily: fontFamily);
  static const IconData visibilityOff = IconData(
    0xe8f5,
    fontFamily: fontFamily,
  );
  static const IconData warning = IconData(0xf083, fontFamily: fontFamily);
}
