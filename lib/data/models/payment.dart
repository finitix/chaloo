enum PaymentMethod { upi, card, netbanking, cash }

extension PaymentMethodX on PaymentMethod {
  String get label => switch (this) {
        PaymentMethod.upi => 'UPI',
        PaymentMethod.card => 'Card',
        PaymentMethod.netbanking => 'NetBanking',
        PaymentMethod.cash => 'Cash',
      };

  String get description => switch (this) {
        PaymentMethod.upi => 'Preference only — no payments are processed',
        PaymentMethod.card => 'Preference only — card details are never stored',
        PaymentMethod.netbanking =>
          'Preference only — banking credentials are never stored',
        PaymentMethod.cash => 'Pay the other traveller directly in person',
      };

  static PaymentMethod fromName(String? value) => PaymentMethod.values.firstWhere(
        (m) => m.name == value,
        orElse: () => PaymentMethod.upi,
      );
}
