import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class CloudinaryService {
  String get _cloudName => dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '';
  String get _uploadPreset => dotenv.env['CLOUDINARY_UPLOAD_PRESET'] ?? '';

  /// Uploads a photo to Cloudinary and returns the public URL.
  Future<String?> uploadPhoto(File imageFile) async {
    if (_cloudName.isEmpty || _cloudName == 'your_cloud_name' || _uploadPreset.isEmpty || _uploadPreset == 'your_upload_preset') {
      debugPrint('Cloudinary credentials missing or default in .env. Using mock photo URL.');
      return 'https://ui-avatars.com/api/?name=Hustlr&background=random';
    }

    final url = Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/image/upload');

    var request = http.MultipartRequest('POST', url)
      ..fields['upload_preset'] = _uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

    try {
      var response = await request.send();
      if (response.statusCode == 200) {
        var responseData = await response.stream.bytesToString();
        var jsonResponse = jsonDecode(responseData);
        return jsonResponse['secure_url']; // Using secure_url for HTTPS
      } else {
        debugPrint('Cloudinary Upload Failed: ${response.statusCode}');
        var responseData = await response.stream.bytesToString();
        debugPrint('Response: $responseData');
        return 'https://ui-avatars.com/api/?name=Hustlr&background=random'; // fallback
      }
    } catch (e) {
      debugPrint('Cloudinary Upload Error: $e');
      return 'https://ui-avatars.com/api/?name=Hustlr&background=random'; // fallback
    }
  }
}
