import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/permission_service.dart';
import '../../utils/app_utils.dart'; // Your custom toast utility

class MediaPreviewController extends GetxController {
  final String source; // URL or Local Path
  final String type; // 'image' or 'video'

  RxDouble downloadProgress = 0.0.obs;
  RxBool isDownloading = false.obs;
  late CancelToken _cancelToken;

  MediaPreviewController({required this.source, required this.type}) {
    _cancelToken = CancelToken();
  }

  /// Downloads media and saves it to the gallery
  Future<void> saveToGallery() async {
    bool hasPermission = await PermissionService.requestStoragePermission();
    if (!hasPermission) return;

    isDownloading.value = true;
    downloadProgress.value = 0.0;
    _cancelToken = CancelToken();

    try {
      // 2. Prepare Path
      final tempDir = await getTemporaryDirectory();
      final fileName = source.split('/').last.contains('.')
          ? source.split('/').last
          : "media_${DateTime.now().millisecondsSinceEpoch}.${type == 'video' ? 'mp4' : 'jpg'}";
      final savePath = "${tempDir.path}/$fileName";

      // 3. Download with Progress
      await Dio().download(
        source,
        savePath,
        cancelToken: _cancelToken,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            downloadProgress.value = received / total;
          }
        },
      );

      // 4. Save to Native Gallery
      if (type == 'video') {
        await Gal.putVideo(savePath);
      } else {
        await Gal.putImage(savePath);
      }

      AppUtils.showToast(msg: "Saved to Gallery ✅");
    } on GalException catch (e) {
      debugPrint('Gal error: ${e.type.name}');
      AppUtils.showToast(msg: "Gallery error: ${e.type.name}");
    } catch (e) {
      if (e is DioException && !CancelToken.isCancel(e)) {
        debugPrint('Download error: $e');
        AppUtils.showToast(msg: "Download failed");
      }
    } finally {
      isDownloading.value = false;
    }
  }

  /// Shares the media file with other apps
  Future<void> shareMedia() async {
    try {
      // If it's a network URL, we must download it to a temp file first to share the actual file
      if (source.startsWith('http')) {
        AppUtils.showToast(msg: "Preparing file to share...");
        final tempDir = await getTemporaryDirectory();
        final path = "${tempDir.path}/share_tmp_${source.split('/').last}";
        await Dio().download(source, path);
        await Share.shareXFiles([XFile(path)]);
      } else {
        // Local file
        await Share.shareXFiles([XFile(source)]);
      }
    } catch (e) {
      debugPrint('Share error: $e');
      AppUtils.showToast(msg: "Could not share media");
    }
  }

  void cancelDownload() {
    _cancelToken.cancel("User cancelled");
    isDownloading.value = false;
  }
}
