import 'package:intl/intl.dart';

class Formatters {
  static final NumberFormat steps = NumberFormat.decimalPattern();
  static final DateFormat shortDate = DateFormat('MMM d, yyyy');
  static final DateFormat time = DateFormat('h:mm a');
}
