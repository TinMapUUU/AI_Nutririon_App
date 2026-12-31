import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/dio_client.dart';
import '../domain/scan_models.dart';

const Set<String> _kAllowedScanMimeTypes = <String>{
  'image/jpeg',
  'image/png',
  'image/webp',
  'image/heic',
};

/// Upper bound for captured/selected scan image dimensions (px).
/// Balances OpenAI Vision food recognition detail with fast mobile upload.
const double kScanImageMaxDimension = 1280;

/// JPEG compression quality (`0–100`) applied by `image_picker` before upload.
const int kScanImageQuality = 80;

abstract interface class ScanImagePickerAdapter {
  Future<ScanImageDraft?> pickFromCamera();

  Future<List<ScanImageDraft>> pickFromGallery({required int limit});
}

class FlutterImagePickerAdapter implements ScanImagePickerAdapter {
  FlutterImagePickerAdapter({ImagePicker? picker, Uuid? uuid})
    : _picker = picker ?? ImagePicker(),
      _uuid = uuid ?? const Uuid();

  final ImagePicker _picker;
  final Uuid _uuid;

  @override
  Future<ScanImageDraft?> pickFromCamera() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: kScanImageQuality,
        maxWidth: kScanImageMaxDimension,
        maxHeight: kScanImageMaxDimension,
      );
      if (file == null) return null;
      return await _toDraft(file);
    } on PlatformException catch (error) {
      throw _mapPlatformError(error);
    } on ScanPickerException {
      rethrow;
    } catch (_) {
      throw const ScanPickerException(ScanPickerErrorKind.unknown);
    }
  }

  @override
  Future<List<ScanImageDraft>> pickFromGallery({required int limit}) async {
    if (limit <= 0) return const <ScanImageDraft>[];
    try {
      final files = await _picker.pickMultiImage(
        limit: limit,
        imageQuality: kScanImageQuality,
        maxWidth: kScanImageMaxDimension,
        maxHeight: kScanImageMaxDimension,
      );
      final drafts = <ScanImageDraft>[];
      for (final file in files.take(limit)) {
        drafts.add(await _toDraft(file));
      }
      return drafts;
    } on PlatformException catch (error) {
      throw _mapPlatformError(error);
    } on ScanPickerException {
      rethrow;
    } catch (_) {
      throw const ScanPickerException(ScanPickerErrorKind.unknown);
    }
  }

  Future<ScanImageDraft> _toDraft(XFile file) async {
    final filename = file.name.trim().isNotEmpty
        ? file.name.trim()
        : 'meal.jpg';
    final mimeType = _resolveSafeMime(file.mimeType, filename);
    if (!_kAllowedScanMimeTypes.contains(mimeType)) {
      throw const ScanPickerException(ScanPickerErrorKind.unsupportedFormat);
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const ScanPickerException(ScanPickerErrorKind.unsupportedFormat);
    }
    if (bytes.length > kMaxScanImageBytes) {
      throw const ScanPickerException(ScanPickerErrorKind.fileTooLarge);
    }
    return ScanImageDraft(
      id: _uuid.v4(),
      bytes: bytes,
      filename: filename,
      mimeType: mimeType,
    );
  }

  String _resolveSafeMime(String? reportedMime, String filename) {
    final normalized = reportedMime?.trim().toLowerCase() ?? '';
    if (normalized == 'image/jpg') return 'image/jpeg';
    if (_kAllowedScanMimeTypes.contains(normalized)) return normalized;
    return resolveImageMimeType(filename);
  }

  ScanPickerException _mapPlatformError(PlatformException error) {
    final code = error.code.toLowerCase();
    final msg = (error.message ?? '').toLowerCase();
    if (code.contains('permission') ||
        code.contains('denied') ||
        msg.contains('permission') ||
        msg.contains('denied')) {
      return const ScanPickerException(ScanPickerErrorKind.permissionDenied);
    }
    return const ScanPickerException(ScanPickerErrorKind.unknown);
  }
}
