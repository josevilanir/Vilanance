import 'package:finance_core/finance_core.dart';

String unbrokenBrl(int cents, {required bool discreet}) =>
    formatBrl(cents, discreet: discreet).replaceAll(' ', '\u00A0');
