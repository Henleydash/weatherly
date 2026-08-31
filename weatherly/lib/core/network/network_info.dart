import 'package:connectivity_plus/connectivity_plus.dart';

/// Abstraction testable de la vérification réseau.
/// Permet aux repositories de décider "réseau -> API" vs "hors-ligne -> cache".
abstract class NetworkInfo {
  Future<bool> get isConnected;
}

class NetworkInfoImpl implements NetworkInfo {
  final Connectivity connectivity;
  NetworkInfoImpl(this.connectivity);

  @override
  Future<bool> get isConnected async {
    final result = await connectivity.checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }
}
