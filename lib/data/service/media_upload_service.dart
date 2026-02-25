import 'package:cloudinary_public/cloudinary_public.dart';

import '../../utils/app_exceptions.dart';

class MediaUploadService {
  final cloudinary = CloudinaryPublic(
    'dxinzrm2p',
    'profile_pics_preset',
    cache: true,
  );

  Future<List<String>> uploadBatch({
    required List<String> paths,
    bool isVideo = false,
  }) async {
    try {
      // Map each path to an upload future
      final uploadFutures = paths.map(
        (path) => uploadMedia(path: path, isVideo: isVideo),
      );

      // Fire all uploads in parallel
      final List<String> urls = await Future.wait(uploadFutures);
      return urls;
    } catch (e) {
      throw Exception("Batch upload failed: ${e.toString()}");
    }
  }

  // --- SINGLE UPLOAD LOGIC ---
  Future<String> uploadMedia({
    required String path,
    bool isVideo = false,
  }) async {
    try {
      CloudinaryResponse response = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          path,
          resourceType: isVideo
              ? CloudinaryResourceType.Video
              : CloudinaryResourceType.Image,
        ),
      );
      return response.secureUrl;
    } on CloudinaryException catch (e) {
      throw UploadException("Upload failed: ${e.message}");
    } catch (e) {
      throw Exception("Unexpected error: ${e.toString()}");
    }
  }

  Future<String> uploadProfile({required String path}) async {
    try {
      CloudinaryResponse response = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          path,
          resourceType: CloudinaryResourceType.Auto,
        ),
      );

      if (response.secureUrl.isEmpty) {
        throw UploadException("Failed to retrieve image URL.");
      }

      return response.secureUrl;
    } on CloudinaryException catch (e) {
      // Map Cloudinary specific errors to your app exceptions
      throw UploadException("Cloudinary Error: ${e.message}");
    } catch (e) {
      // Handle network or file errors
      throw UploadException("Unexpected upload error: ${e.toString()}");
    }
  }
}
