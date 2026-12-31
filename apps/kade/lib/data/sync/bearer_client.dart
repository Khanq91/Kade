// http.Client gắn `Authorization: Bearer <token>` và optional extraHeaders
// (If-Match, If-None-Match…) dùng chung cho Google Drive và Google Calendar.
import 'package:http/http.dart' as http;

/// http.Client gắn header `Authorization: Bearer <token>` vào mọi request.
class BearerClient extends http.BaseClient {
  BearerClient(
    this._inner,
    this._token, {
    this.extraHeaders = const <String, String>{},
  });

  final http.Client _inner;
  final String _token;
  final Map<String, String> extraHeaders;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers['Authorization'] = 'Bearer $_token';
    if (extraHeaders.isNotEmpty) {
      request.headers.addAll(extraHeaders);
    }
    return _inner.send(request);
  }
}
