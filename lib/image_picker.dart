
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ImageUploader {
  static const String _apiKey = '6024a614181277ec743b1f74ae52af36';

  static Future<String?> uploadImage(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      final url = Uri.parse('https://api.imgbb.com/1/upload?key=$_apiKey');

      final response = await http.post(url, body: {'image': base64Image});

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data']['url']; // The uploaded image URL
      } else {
        print('ImgBB upload failed: ${response.body}');
        return null;
      }
    } catch (e) {
      print('ImgBB upload error: $e');
      return null;
    }
  }
}
