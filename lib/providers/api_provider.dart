import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/reading_repository.dart';
import '../services/api_endpoints.dart';


// API service
final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService();
});

// Repository
final readingsRepositoryProvider = Provider<ReadingsRepository>((ref) {
  return ReadingsRepository(ref.read(apiServiceProvider));
});
