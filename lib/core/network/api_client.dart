import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../storage/token_storage.dart';

class ApiClient {
  static const skipAuthRefresh = 'skipAuthRefresh';

  final TokenStorage tokenStorage;

  late final Dio dio;

  ApiClient({required this.tokenStorage}) {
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
          if (error.response?.statusCode != 401 ||
              error.requestOptions.extra[skipAuthRefresh] == true) {
            handler.next(error);
            return;
          }

          final refreshToken = await tokenStorage.getRefreshToken();

          if (refreshToken == null || refreshToken.isEmpty) {
            await tokenStorage.clearTokens();
            handler.next(error);
            return;
          }

          // La relance doit aussi rester hors de la file des erreurs de Dio.
          final recoveryDio = Dio(dio.options)
            ..httpClientAdapter = dio.httpClientAdapter;
          final String newAccessToken;
          try {
            final response = await recoveryDio.post(
              ApiConfig.refresh,
              data: {'refreshToken': refreshToken},
            );

            final accessToken = response.data['accessToken'];
            final newRefreshToken = response.data['refreshToken'];

            if (accessToken is! String ||
                accessToken.isEmpty ||
                newRefreshToken is! String ||
                newRefreshToken.isEmpty) {
              throw Exception('Invalid refresh response');
            }
            newAccessToken = accessToken;

            // IMPORTANT :
            // ton backend fait une rotation du refresh token,
            // donc on sauvegarde les DEUX nouveaux tokens.
            await tokenStorage.saveTokens(
              accessToken: newAccessToken,
              refreshToken: newRefreshToken,
            );
          } on DioException catch (refreshError) {
            // Le refresh token est invalide/expiré
            await tokenStorage.clearTokens();

            handler.next(refreshError);
            return;
          } catch (_) {
            await tokenStorage.clearTokens();
            handler.next(error);
            return;
          }

          final requestOptions = error.requestOptions;
          requestOptions.headers['Authorization'] = 'Bearer $newAccessToken';
          try {
            handler.resolve(await recoveryDio.fetch(requestOptions));
          } on DioException catch (retryError) {
            if (retryError.response?.statusCode == 401) {
              await tokenStorage.clearTokens();
            }
            handler.next(retryError);
          }
        },
      ),
    );
  }
}
