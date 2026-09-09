import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../storage/token_storage.dart';

class ApiClient {
  final TokenStorage tokenStorage;

  late final Dio dio;

  ApiClient({
    required this.tokenStorage,
  }) {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await tokenStorage.getAccessToken();

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          handler.next(options);
        },

        onError: (error, handler) async {
          // On ne tente le refresh que pour une erreur 401
          if (error.response?.statusCode != 401) {
            handler.next(error);
            return;
          }

          // Évite une boucle infinie si la requête rejouée retourne encore 401
          if (error.requestOptions.extra['retried'] == true) {
            await tokenStorage.clearTokens();
            handler.next(error);
            return;
          }

          final refreshToken = await tokenStorage.getRefreshToken();

          if (refreshToken == null || refreshToken.isEmpty) {
            await tokenStorage.clearTokens();
            handler.next(error);
            return;
          }

          try {
            // Dio séparé pour le refresh afin que cette requête
            // ne repasse pas dans le même interceptor.
            final refreshDio = Dio(
              BaseOptions(
                baseUrl: ApiConfig.baseUrl,
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 10),
                headers: {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            );

            final response = await refreshDio.post(
              ApiConfig.refresh,
              data: {
                'refreshToken': refreshToken,
              },
            );

            final newAccessToken = response.data['accessToken'];
            final newRefreshToken = response.data['refreshToken'];

            if (newAccessToken == null || newRefreshToken == null) {
              throw Exception('Invalid refresh response');
            }

            // IMPORTANT :
            // ton backend fait une rotation du refresh token,
            // donc on sauvegarde les DEUX nouveaux tokens.
            await tokenStorage.saveTokens(
              accessToken: newAccessToken.toString(),
              refreshToken: newRefreshToken.toString(),
            );

            // Rejouer la requête originale avec le nouveau token
            final requestOptions = error.requestOptions;

            requestOptions.headers['Authorization'] =
                'Bearer $newAccessToken';

            requestOptions.extra['retried'] = true;

            final retryResponse = await dio.fetch(requestOptions);

            handler.resolve(retryResponse);
          } on DioException catch (refreshError) {
            // Le refresh token est invalide/expiré
            await tokenStorage.clearTokens();

            handler.next(refreshError);
          } catch (_) {
            await tokenStorage.clearTokens();
            handler.next(error);
          }
        },
      ),
    );
  }
}