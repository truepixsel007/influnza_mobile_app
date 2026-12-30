/// Field validators. Each returns an error message, or null when valid.
abstract final class Validators {
  static final _mobile = RegExp(r'^[6-9]\d{9}$');
  static final _pan = RegExp(r'^[A-Z]{5}\d{4}[A-Z]$');
  static final _ifsc = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
  static final _gstin = RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z][A-Z\d]Z[A-Z\d]$');
  static final _account = RegExp(r'^\d{9,18}$');

  /// Reduces any common way of typing an Indian mobile number to 10 digits.
  static String normalizeMobile(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    return digits;
  }

  static String? mobile(String? value) =>
      _mobile.hasMatch(normalizeMobile(value ?? ''))
      ? null
      : 'Enter a valid 10-digit mobile number.';

  static String? pan(String? value) =>
      _pan.hasMatch((value ?? '').trim().toUpperCase())
      ? null
      : 'Enter a valid PAN, like ABCDE1234F.';

  static String? account(String? value) =>
      _account.hasMatch((value ?? '').trim())
      ? null
      : 'Enter an account number of 9 to 18 digits.';

  static String? ifsc(String? value) =>
      _ifsc.hasMatch((value ?? '').trim().toUpperCase())
      ? null
      : 'Enter a valid 11-character IFSC code.';

  /// GSTIN is optional for buyers, so an empty value passes.
  static String? optionalGstin(String? value) {
    final text = (value ?? '').trim().toUpperCase();
    return text.isEmpty || _gstin.hasMatch(text)
        ? null
        : 'Enter a valid 15-character GSTIN, or leave it empty.';
  }

  static String? name(String? value) {
    final text = (value ?? '').trim();
    if (text.length < 2) return 'Enter your name.';
    return text.length > 80 ? 'Use 80 characters or fewer.' : null;
  }

  static String? email(String? value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((value ?? '').trim())
      ? null
      : 'Enter a valid email address.';

  /// The creator bio must be 50 characters or more to submit the profile.
  static String? bio(String? value) {
    final length = (value ?? '').trim().length;
    return length < 50 ? 'Write at least 50 characters ($length so far).' : null;
  }

  static String? instagramHandle(String? value) {
    final text = (value ?? '').trim().replaceFirst('@', '');
    return RegExp(r'^[A-Za-z0-9._]{1,30}$').hasMatch(text)
        ? null
        : 'Enter your Instagram handle, like @your.handle.';
  }

  static String? count(String? value) {
    final amount = int.tryParse((value ?? '').trim());
    return amount == null || amount < 1 ? 'Enter a number.' : null;
  }

  /// A link of any kind starting with https://, or nothing.
  static String? optionalLink(String? value) {
    final text = (value ?? '').trim();
    return text.isEmpty ? null : postLink(text);
  }

  static String? required(String? value) =>
      (value ?? '').trim().isEmpty ? 'This field is required.' : null;

  static String? price(String? value) {
    final amount = int.tryParse((value ?? '').trim());
    return amount == null || amount < 1 ? 'Enter a price in rupees.' : null;
  }

  /// Prices are between ₹100 and ₹10,00,000 on the platform.
  static String? servicePrice(String? value) {
    final amount = int.tryParse((value ?? '').trim());
    if (amount == null) return 'Enter a price in rupees.';
    if (amount < 100) return 'The lowest price is ₹100.';
    return amount > 1000000 ? 'The highest price is ₹10,00,000.' : null;
  }

  static String? postLink(String? value) {
    final uri = Uri.tryParse((value ?? '').trim());
    return uri != null && uri.scheme == 'https' && uri.host.contains('.')
        ? null
        : 'Enter a full link starting with https://';
  }

  static final _contact = RegExp(
    r'(\d[\s-]?){10}|@\w|https?://|www\.',
    caseSensitive: false,
  );

  /// A creator's contacts stay hidden until the buyer pays, so a proposal cannot carry a
  /// phone number, handle, email address or link.
  static String? proposal(String? value) {
    final text = (value ?? '').trim();
    if (text.length < 20) return 'Write 20 characters or more.';
    return _contact.hasMatch(text)
        ? 'Leave out phone numbers, handles and links. They’re shared after '
              'payment.'
        : null;
  }

  /// Delivery time in days, no later than the campaign deadline.
  static String? deliveryDays(String? value, {required int daysLeft}) {
    final days = int.tryParse((value ?? '').trim());
    if (days == null || days < 1) return 'Enter the number of days you need.';
    final limit = daysLeft < 1 ? 1 : daysLeft;
    if (days > limit) {
      return 'The deadline allows ${limit == 1 ? '1 day' : '$limit days'}.';
    }
    return null;
  }
}
