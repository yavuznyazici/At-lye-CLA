import 'dart:typed_data';

import 'package:image/image.dart' as img;

class RawImageData {
  const RawImageData(this.rgba, this.width, this.height);

  final Uint8List rgba;
  final int width;
  final int height;
}

/// Ham RGBA piksellerini JPG'ye çevirir. Arayüzü dondurmamak için ayrı bir
/// isolate içinde çalıştırılır.
Uint8List encodeJpg(RawImageData data) {
  final image = img.Image.fromBytes(
    width: data.width,
    height: data.height,
    bytes: data.rgba.buffer,
    bytesOffset: data.rgba.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return img.encodeJpg(image, quality: 92);
}
