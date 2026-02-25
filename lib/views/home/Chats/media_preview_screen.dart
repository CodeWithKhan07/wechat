import 'dart:io';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:photo_view/photo_view.dart';
import 'package:video_player/video_player.dart';

import '../../../controller/media/media_view_controller.dart'; // Adjust path

class GenericMediaPreview extends StatefulWidget {
  final String source; // Can be a URL or a local file path
  final String type; // 'image' or 'video'

  const GenericMediaPreview({
    super.key,
    required this.source,
    required this.type,
  });

  @override
  State<GenericMediaPreview> createState() => _GenericMediaPreviewState();
}

class _GenericMediaPreviewState extends State<GenericMediaPreview> {
  late MediaPreviewController _controller;
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;
  bool _isLocal = false;

  @override
  void initState() {
    super.initState();
    // Initialize the GetX controller for download/share logic
    _controller = Get.put(
      MediaPreviewController(source: widget.source, type: widget.type),
    );

    _isLocal = !widget.source.startsWith('http');

    if (widget.type == 'video') {
      _initializeVideo();
    }
  }

  Future<void> _initializeVideo() async {
    _videoPlayerController = _isLocal
        ? VideoPlayerController.file(File(widget.source))
        : VideoPlayerController.networkUrl(Uri.parse(widget.source));

    await _videoPlayerController!.initialize();

    _chewieController = ChewieController(
      videoPlayerController: _videoPlayerController!,
      autoPlay: true,
      looping: false,
      aspectRatio: _videoPlayerController!.value.aspectRatio,
      allowFullScreen: true,
      materialProgressColors: ChewieProgressColors(
        playedColor: const Color(0xFF377DFF),
        handleColor: const Color(0xFF377DFF),
      ),
    );
    setState(() {});
  }

  @override
  void dispose() {
    _videoPlayerController?.dispose();
    _chewieController?.dispose();
    Get.delete<MediaPreviewController>(); // Cleanup controller
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // Share Button
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () => _controller.shareMedia(),
          ),
          // Download/Save Button with Progress Indicator
          Obx(
            () => _controller.isDownloading.value
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          value: _controller.downloadProgress.value,
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  )
                : IconButton(
                    icon: const Icon(Icons.download_for_offline_outlined),
                    onPressed: () => _controller.saveToGallery(),
                  ),
          ),
        ],
      ),
      body: Center(
        child: widget.type == 'image'
            ? _buildImagePreview()
            : _buildVideoPreview(),
      ),
    );
  }

  Widget _buildImagePreview() {
    return PhotoView(
      imageProvider: _isLocal
          ? FileImage(File(widget.source)) as ImageProvider
          : NetworkImage(widget.source),
      loadingBuilder: (context, event) =>
          const Center(child: CircularProgressIndicator(color: Colors.white)),
      minScale: PhotoViewComputedScale.contained,
      maxScale: PhotoViewComputedScale.covered * 2,
      heroAttributes: PhotoViewHeroAttributes(tag: widget.source),
    );
  }

  Widget _buildVideoPreview() {
    if (_chewieController != null &&
        _chewieController!.videoPlayerController.value.isInitialized) {
      return AspectRatio(
        aspectRatio: _videoPlayerController!.value.aspectRatio,
        child: Chewie(controller: _chewieController!),
      );
    }
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircularProgressIndicator(color: Colors.white),
        SizedBox(height: 10),
        Text("Loading video...", style: TextStyle(color: Colors.white)),
      ],
    );
  }
}
