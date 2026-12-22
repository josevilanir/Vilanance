const int maxAmountDigits = 11;

int appendAmountDigit(int cents, int digit) {
  RangeError.checkValueInInterval(digit, 0, 9, 'digit');
  final next = cents * 10 + digit;
  return next.toString().length > maxAmountDigits ? cents : next;
}

int backspaceAmountDigit(int cents) => cents ~/ 10;
