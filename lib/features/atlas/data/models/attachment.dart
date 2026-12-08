import 'dart:convert';
import 'dart:typed_data';

class AtlasAttachment {
  const AtlasAttachment({
    required this.name,
    required this.mediaType,
    required this.sizeBytes,
  });

  factory AtlasAttachment.fromJson(Map<String, dynamic> json) =>
      AtlasAttachment(
        name: json['name'] as String? ?? '',
        mediaType: json['mediaType'] as String? ?? '',
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      );

  final String name, mediaType;
  final int sizeBytes;
  bool get isPdf => mediaType == 'application/pdf';
}

class AtlasDraftAttachment {
  const AtlasDraftAttachment(this.info, this.bytes);

  static const maxBytes = 6 * 1024 * 1024;
  final AtlasAttachment info;
  final Uint8List bytes;

  Map<String, Object> toJson() => {
    'name': info.name,
    'data': base64Encode(bytes),
  };
}
