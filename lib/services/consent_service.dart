import 'storage_service.dart';

/// Privacy and ad consent abstraction ready for Google UMP SDK.
class ConsentState {
  const ConsentState({
    required this.personalizedAdsAllowed,
    required this.hasAnsweredConsent,
    this.schemaVersion = 1,
  });

  factory ConsentState.fromJson(Map<String, dynamic> json) => ConsentState(
    personalizedAdsAllowed: (json['personalizedAdsAllowed'] as bool?) ?? false,
    hasAnsweredConsent: (json['hasAnsweredConsent'] as bool?) ?? false,
    schemaVersion: (json['schemaVersion'] as int?) ?? 1,
  );

  final bool personalizedAdsAllowed;
  final bool hasAnsweredConsent;
  final int schemaVersion;

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'personalizedAdsAllowed': personalizedAdsAllowed,
    'hasAnsweredConsent': hasAnsweredConsent,
  };
}

abstract interface class ConsentService {
  Future<ConsentState> load();
  Future<void> save(ConsentState state);
}

class LocalConsentService implements ConsentService {
  LocalConsentService(this._storage);

  final StorageService _storage;

  @override
  Future<ConsentState> load() async {
    final json = await _storage.readJson(StorageKeys.consent);
    if (json == null) {
      return const ConsentState(
        personalizedAdsAllowed: false,
        hasAnsweredConsent: false,
      );
    }
    return ConsentState.fromJson(json);
  }

  @override
  Future<void> save(ConsentState state) async {
    await _storage.writeJson(StorageKeys.consent, state.toJson());
  }
}
