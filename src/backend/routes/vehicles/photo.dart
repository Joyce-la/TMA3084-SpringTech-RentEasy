import 'dart:convert';
import 'dart:io';

import 'package:backend/core/config.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:http/http.dart' as http;

const _maxPhotoBytes = 5 * 1024 * 1024;
final _httpClient = http.Client();

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return Response.json(
      statusCode: HttpStatus.methodNotAllowed,
      headers: {'Allow': 'POST'},
      body: {'success': false, 'message': 'Method not allowed.'},
    );
  }

  final Object? body;
  try {
    body = await context.request.json();
  } on FormatException {
    return _badRequest();
  }
  if (body is! Map<String, dynamic>) return _badRequest();

  final filename = body['filename'];
  final encodedPhoto = body['image_base64'];
  if (filename is! String || encodedPhoto is! String) return _badRequest();
  final extension = filename.split('.').last.toLowerCase();
  if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
    return _badRequest();
  }

  final List<int> photoBytes;
  try {
    photoBytes = base64Decode(encodedPhoto);
  } on FormatException {
    return _badRequest();
  }
  if (photoBytes.isEmpty || photoBytes.length > _maxPhotoBytes) {
    return Response.json(
      statusCode: 413,
      body: {
        'success': false,
        'message': 'Photo must be smaller than 5 MB.',
      },
    );
  }

  final cloudName = AppConfig.cloudinaryCloudName;
  final apiKey = AppConfig.cloudinaryApiKey;
  final apiSecret = AppConfig.cloudinaryApiSecret;
  if (cloudName.isEmpty || apiKey.isEmpty || apiSecret.isEmpty) {
    return Response.json(
      statusCode: HttpStatus.serviceUnavailable,
      body: {
        'success': false,
        'message': 'Cloudinary is not configured on the backend.',
      },
    );
  }

  try {
    final request =
        http.MultipartRequest(
            'POST',
            Uri.https(
              'api.cloudinary.com',
              '/v1_1/$cloudName/image/upload',
            ),
          )
          ..headers['Authorization'] =
              'Basic ${base64Encode(utf8.encode('$apiKey:$apiSecret'))}'
          ..fields['folder'] = 'renteasy/vehicles'
          ..files.add(
            http.MultipartFile.fromBytes(
              'file',
              photoBytes,
              filename: filename,
            ),
          );

    final streamedResponse = await _httpClient
        .send(request)
        .timeout(
          const Duration(seconds: 45),
        );
    final response = await http.Response.fromStream(streamedResponse);
    final responseBody = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      stderr.writeln('Cloudinary upload failed (${response.statusCode}).');
      return _uploadError();
    }
    if (responseBody is! Map<String, dynamic> ||
        responseBody['secure_url'] is! String) {
      return _uploadError();
    }

    return Response.json(
      statusCode: HttpStatus.created,
      body: {
        'success': true,
        'data': {'photo_url': responseBody['secure_url']},
      },
    );
  } on Object catch (error, stackTrace) {
    stderr.writeln('POST /vehicles/photo failed: $error\n$stackTrace');
    return _uploadError();
  }
}

Response _badRequest() => Response.json(
  statusCode: HttpStatus.badRequest,
  body: {
    'success': false,
    'message': 'Provide a supported image file smaller than 5 MB.',
  },
);

Response _uploadError() => Response.json(
  statusCode: HttpStatus.badGateway,
  body: {'success': false, 'message': 'Unable to upload vehicle photo.'},
);
