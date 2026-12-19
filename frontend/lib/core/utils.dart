import 'constants.dart';

String formatAddress(String? address) {
  if (address == null || address.isEmpty) return "Unknown";
  List<String> parts = address.split(', ');
  if (parts.length > 2) {
    return "${parts[0]}, ${parts[1]}";
  }
  return address;
}

String formatPkr(num? amount, {int decimalPlaces = 0}) {
  if (amount == null) return '$kPkrCurrencySymbol 0';

  final value = amount.toDouble();
  final fixed = value.toStringAsFixed(decimalPlaces);
  final parts = fixed.split('.');
  final integer = parts.first;
  final decimals = parts.length > 1 ? parts[1] : '';
  final sign = integer.startsWith('-') ? '-' : '';
  final digits = integer.replaceFirst(RegExp(r'^-'), '');
  final grouped = digits.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );
  final formattedInteger = '$sign$grouped';
  final formatted = decimalPlaces > 0
      ? '$formattedInteger.$decimals'
      : formattedInteger;
  return '$kPkrCurrencySymbol $formatted';
}
