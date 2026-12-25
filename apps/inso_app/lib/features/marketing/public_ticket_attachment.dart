import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';

const _maximumBytes = 5 * 1024 * 1024;
const _images = XTypeGroup(
  label: 'PNG / JPEG / WebP',
  extensions: ['png', 'jpg', 'jpeg', 'webp'],
  mimeTypes: ['image/png', 'image/jpeg', 'image/webp'],
  uniformTypeIdentifiers: ['public.png', 'public.jpeg', 'org.webmproject.webp'],
);

enum AttachmentError implements Exception { tooLarge, unsupported }

class TicketAttachment {
  const TicketAttachment(this.name, this.bytes, this.format);
  final String name, format;
  final Uint8List bytes;

  static Future<TicketAttachment?> pick() async {
    final file = await openFile(acceptedTypeGroups: const [_images]);
    if (file == null) return null;
    if (await file.length() >= _maximumBytes) throw AttachmentError.tooLarge;
    final bytes = await file.readAsBytes();
    if (bytes.length >= _maximumBytes) throw AttachmentError.tooLarge;
    final format = _format(bytes);
    if (format == null) throw AttachmentError.unsupported;
    return TicketAttachment(file.name, bytes, format);
  }

  MultipartFile toMultipart() => MultipartFile.fromBytes(
    bytes,
    filename: 'screenshot.$format',
    contentType: DioMediaType.parse('image/$format'),
  );

  static String? _format(Uint8List bytes) {
    bool matches(List<int> header, [int offset = 0]) {
      if (bytes.length < header.length + offset) return false;
      for (var i = 0; i < header.length; i++) {
        if (bytes[i + offset] != header[i]) return false;
      }
      return true;
    }

    if (matches(const [137, 80, 78, 71, 13, 10, 26, 10])) return 'png';
    if (matches(const [255, 216, 255])) return 'jpeg';
    if (matches(const [82, 73, 70, 70]) && matches(const [87, 69, 66, 80], 8)) {
      return 'webp';
    }
    return null;
  }
}
