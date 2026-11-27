enum ConnectionStatus { requested, connected, declined }

extension ConnectionStatusX on ConnectionStatus {
  String get label => switch (this) {
        ConnectionStatus.requested => 'Request sent',
        ConnectionStatus.connected => 'Connected',
        ConnectionStatus.declined => 'Declined',
      };
}
