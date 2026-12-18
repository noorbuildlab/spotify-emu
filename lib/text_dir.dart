import 'package:flutter/widgets.dart';

final RegExp _rtlScript = RegExp(
  r'[\u0590-\u05FF\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]',
);

/// The paragraph direction a label should use. The app runs RTL, but an
/// English title laid out RTL truncates from the wrong end and puts the
/// ellipsis mid-string, so each label picks its own direction from its text.
TextDirection dirOf(String text) =>
    _rtlScript.hasMatch(text) ? TextDirection.rtl : TextDirection.ltr;
