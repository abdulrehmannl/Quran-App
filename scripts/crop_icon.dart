// ignore_for_file: avoid_print
import 'dart:io';
import 'package:image/image.dart' as img;

void main() {
  final file = File('assets/images/app_icon.png');
  if (!file.existsSync()) {
    print('File not found!');
    return;
  }
  
  final image = img.decodeImage(file.readAsBytesSync());
  if (image == null) return;
  
  final size = image.width < image.height ? image.width : image.height;
  // Reduce radius by 5% to cut off the outer edge if any
  final radius = (size * 0.95) ~/ 2;
  final cx = image.width ~/ 2;
  final cy = image.height ~/ 2;
  
  for (int y = 0; y < image.height; y++) {
    for (int x = 0; x < image.width; x++) {
      final dx = x - cx;
      final dy = y - cy;
      if ((dx * dx + dy * dy) > (radius * radius)) {
        image.setPixel(x, y, img.ColorRgba8(0, 0, 0, 0));
      }
    }
  }
  
  final cropped = img.copyCrop(image, x: cx - radius, y: cy - radius, width: radius * 2, height: radius * 2);
  
  final outputFile = File('assets/images/app_icon_cropped.png');
  outputFile.writeAsBytesSync(img.encodePng(cropped));
  print('Cropped successfully.');
}
