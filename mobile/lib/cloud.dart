import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api.dart';

/// Photo upload: ask our server for a signature, then POST the file to Cloudinary directly.
Future<String> uploadImage(ApiClient api, String deviceToken, String path) async {
  final sig = await api.signUpload(deviceToken);
  final req = http.MultipartRequest('POST', Uri.parse('https://api.cloudinary.com/v1_1/${sig['cloudName']}/image/upload'))
    ..fields['api_key'] = '${sig['apiKey']}'
    ..fields['timestamp'] = '${sig['timestamp']}'
    ..fields['signature'] = '${sig['signature']}'
    ..fields['folder'] = '${sig['folder']}'
    ..files.add(await http.MultipartFile.fromPath('file', path));
  try {
    final res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 60)));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400) throw ApiException((data['error']?['message'] as String?) ?? 'Upload failed.');
    return data['secure_url'] as String;
  } on ApiException {
    rethrow;
  } catch (_) {
    throw ApiException('Could not upload the photo. Check your connection.');
  }
}
