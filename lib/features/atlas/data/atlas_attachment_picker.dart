import 'dart:typed_data';

import 'package:file_selector/file_selector.dart' as files;
import 'package:image_picker/image_picker.dart';

import 'models/attachment.dart';

enum AtlasAttachmentSource { gallery, camera, pdf }

enum AtlasFileProblem implements Exception { tooLarge, unsupported, unreadable }

Future<AtlasDraftAttachment?> pickAtlasAttachment(
  AtlasAttachmentSource source,
) async {
  final file = source == AtlasAttachmentSource.pdf
      ? await files.openFile(
          acceptedTypeGroups: const [
            files.XTypeGroup(
              label: 'PDF',
              extensions: ['pdf'],
              mimeTypes: ['application/pdf'],
              uniformTypeIdentifiers: ['com.adobe.pdf'],
            ),
          ],
        )
      : await ImagePicker().pickImage(
          source: source == AtlasAttachmentSource.camera
              ? ImageSource.camera
              : ImageSource.gallery,
          maxWidth: 2560,
          maxHeight: 2560,
          imageQuality: 92,
          requestFullMetadata: false,
        );
  if (file == null) return null;
  final length = await file.length();
  if (length > AtlasDraftAttachment.maxBytes) throw AtlasFileProblem.tooLarge;
  if (length == 0) throw AtlasFileProblem.unreadable;
  final bytes = await file.readAsBytes();
  if (bytes.length > AtlasDraftAttachment.maxBytes) {
    throw AtlasFileProblem.tooLarge;
  }
  final mediaType = atlasMediaType(bytes);
  if (mediaType == null ||
      (mediaType == 'application/pdf') !=
          (source == AtlasAttachmentSource.pdf)) {
    throw AtlasFileProblem.unsupported;
  }
  return AtlasDraftAttachment(
    AtlasAttachment(
      name: file.name,
      mediaType: mediaType,
      sizeBytes: bytes.length,
    ),
    bytes,
  );
}

String? atlasMediaType(Uint8List bytes) {
  bool matches(List<int> signature, [int offset = 0]) {
    if (bytes.length < signature.length + offset) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[i + offset] != signature[i]) return false;
    }
    return true;
  }

  if (matches([0xff, 0xd8, 0xff])) return 'image/jpeg';
  if (matches([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) {
    return 'image/png';
  }
  if (matches('RIFF'.codeUnits) && matches('WEBPVP'.codeUnits, 8)) {
    return 'image/webp';
  }
  if (matches('%PDF-'.codeUnits)) return 'application/pdf';
  return null;
}
