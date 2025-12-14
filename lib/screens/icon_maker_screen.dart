import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'dart:html' as html;
import 'package:flutter/rendering.dart';

class IconMakerScreen extends StatefulWidget {
  const IconMakerScreen({super.key});

  @override
  State<IconMakerScreen> createState() => _IconMakerScreenState();
}

class _IconMakerScreenState extends State<IconMakerScreen> {
  Uint8List? _originalImage;
  Uint8List? _processedImage;
  double _cornerRadius = 0;
  double _brightness = 1.0;
  double _saturation = 1.0;
  double _contrast = 1.0;
  double _blur = 0;
  double _shadowIntensity = 0;
  double _borderWidth = 0;
  Color _tintColor = Colors.transparent;
  Color _borderColor = Colors.black;
  bool _isProcessing = false;
  String _selectedFilter = 'なし';

  final List<String> _filters = [
    'なし',
    'グレースケール',
    'セピア',
    'ビンテージ',
    'クール',
    'ウォーム',
  ];

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);

      if (image != null) {
        final bytes = await image.readAsBytes();
        
        // 画像サイズを制限（最大1024x1024）
        img.Image? decoded = img.decodeImage(bytes);
        if (decoded != null) {
          if (decoded.width > 1024 || decoded.height > 1024) {
            decoded = img.copyResize(decoded, 
              width: decoded.width > decoded.height ? 1024 : null,
              height: decoded.height >= decoded.width ? 1024 : null,
            );
          }
          final resized = Uint8List.fromList(img.encodePng(decoded));
          setState(() {
            _originalImage = resized;
            _processedImage = resized;
          });
        } else {
          setState(() {
            _originalImage = bytes;
            _processedImage = bytes;
          });
        }
        await _applyEffects();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('画像の読み込みに失敗しました: $e')),
        );
      }
    }
  }

  Future<void> _applyEffects() async {
    if (_originalImage == null || _isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      await Future.delayed(const Duration(milliseconds: 50));
      
      img.Image? image = img.decodeImage(_originalImage!);
      if (image == null) {
        setState(() => _isProcessing = false);
        return;
      }

      // Apply filter first
      image = _applyFilter(image, _selectedFilter);

      // Apply brightness
      if (_brightness != 1.0) {
        final brightnessValue = (_brightness - 1.0) * 100;
        image = img.adjustColor(image, brightness: brightnessValue);
      }

      // Apply saturation
      if (_saturation != 1.0) {
        final saturationValue = (_saturation - 1.0) * 100;
        image = img.adjustColor(image, saturation: saturationValue);
      }

      // Apply contrast
      if (_contrast != 1.0) {
        final contrastValue = (_contrast - 1.0) * 100;
        image = img.adjustColor(image, contrast: contrastValue);
      }

      // Apply blur
      if (_blur > 0) {
        image = img.gaussianBlur(image, radius: _blur.toInt());
      }

      // Apply tint color
      if (_tintColor != Colors.transparent && _tintColor.a > 0) {
        final tintLayer = img.Image(
          width: image.width,
          height: image.height,
        );
        img.fill(tintLayer,
            color: img.ColorRgba8(
              (_tintColor.r * 255.0).round() & 0xff,
              (_tintColor.g * 255.0).round() & 0xff,
              (_tintColor.b * 255.0).round() & 0xff,
              ((_tintColor.a * 255.0).round() * 0.5).toInt() & 0xff,
            ));
        image = img.compositeImage(image, tintLayer);
      }

      // Apply corner radius
      if (_cornerRadius > 0) {
        image = _applyCornerRadius(image, _cornerRadius);
      }

      // Apply border
      if (_borderWidth > 0) {
        image = _applyBorder(image, _borderWidth, _borderColor);
      }

      final processed = Uint8List.fromList(img.encodePng(image));

      if (mounted) {
        setState(() {
          _processedImage = processed;
          _isProcessing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('エフェクトの適用に失敗しました: $e')),
        );
      }
    }
  }

  img.Image _applyFilter(img.Image image, String filter) {
    switch (filter) {
      case 'グレースケール':
        return img.grayscale(image);
      case 'セピア':
        return img.sepia(image);
      case 'ビンテージ':
        image = img.adjustColor(image, contrast: 10, saturation: -20);
        return img.vignette(image);
      case 'クール':
        // Cool tone filter
        for (int y = 0; y < image.height; y++) {
          for (int x = 0; x < image.width; x++) {
            final pixel = image.getPixel(x, y);
            final r = (pixel.r * 0.9).clamp(0, 1);
            final g = pixel.g;
            final b = (pixel.b * 1.1).clamp(0, 1);
            image.setPixel(x, y, img.ColorRgb8((r * 255).toInt(), (g * 255).toInt(), (b * 255).toInt()));
          }
        }
        return image;
      case 'ウォーム':
        // Warm tone filter
        for (int y = 0; y < image.height; y++) {
          for (int x = 0; x < image.width; x++) {
            final pixel = image.getPixel(x, y);
            final r = (pixel.r * 1.1).clamp(0, 1);
            final g = pixel.g;
            final b = (pixel.b * 0.9).clamp(0, 1);
            image.setPixel(x, y, img.ColorRgb8((r * 255).toInt(), (g * 255).toInt(), (b * 255).toInt()));
          }
        }
        return image;
      default:
        return image;
    }
  }

  img.Image _applyCornerRadius(img.Image image, double radius) {
    final result = img.Image(width: image.width, height: image.height);
    img.fill(result, color: img.ColorRgba8(0, 0, 0, 0));

    final radiusPixels = (radius * image.width / 100).toInt();

    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        bool isInCorner = false;
        int centerX = 0, centerY = 0;

        if (x < radiusPixels && y < radiusPixels) {
          centerX = radiusPixels;
          centerY = radiusPixels;
          isInCorner = true;
        } else if (x >= image.width - radiusPixels && y < radiusPixels) {
          centerX = image.width - radiusPixels;
          centerY = radiusPixels;
          isInCorner = true;
        } else if (x < radiusPixels && y >= image.height - radiusPixels) {
          centerX = radiusPixels;
          centerY = image.height - radiusPixels;
          isInCorner = true;
        } else if (x >= image.width - radiusPixels &&
            y >= image.height - radiusPixels) {
          centerX = image.width - radiusPixels;
          centerY = image.height - radiusPixels;
          isInCorner = true;
        }

        if (isInCorner) {
          final dx = x - centerX;
          final dy = y - centerY;
          final distance = (dx * dx + dy * dy);
          if (distance <= radiusPixels * radiusPixels) {
            result.setPixel(x, y, image.getPixel(x, y));
          }
        } else {
          result.setPixel(x, y, image.getPixel(x, y));
        }
      }
    }

    return result;
  }

  img.Image _applyBorder(img.Image image, double width, Color color) {
    final borderPixels = (width * 10).toInt();
    final newWidth = image.width + borderPixels * 2;
    final newHeight = image.height + borderPixels * 2;
    
    final bordered = img.Image(width: newWidth, height: newHeight);
    img.fill(bordered, color: img.ColorRgba8(
      (color.r * 255.0).round() & 0xff,
      (color.g * 255.0).round() & 0xff,
      (color.b * 255.0).round() & 0xff,
      (color.a * 255.0).round() & 0xff,
    ));
    
    img.compositeImage(bordered, image, dstX: borderPixels, dstY: borderPixels);
    return bordered;
  }

  Future<void> _downloadImage() async {
    if (_processedImage == null) return;

    // ダウンロード形式選択ダイアログ
    final format = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ダウンロード形式を選択'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image),
              title: const Text('PNG形式'),
              subtitle: const Text('Mac/Windows/iOS/Android 全対応（推奨）'),
              onTap: () => Navigator.pop(context, 'png'),
            ),
            ListTile(
              leading: const Icon(Icons.laptop_mac),
              title: const Text('ICNS形式'),
              subtitle: const Text('Mac専用アイコン形式'),
              onTap: () => Navigator.pop(context, 'icns'),
            ),
            ListTile(
              leading: const Icon(Icons.laptop_windows),
              title: const Text('ICO形式'),
              subtitle: const Text('Windows専用アイコン形式'),
              onTap: () => Navigator.pop(context, 'ico'),
            ),
          ],
        ),
      ),
    );

    if (format == null) return;

    try {
      String filename;
      Uint8List bytes;

      if (format == 'png') {
        filename = 'edited_icon.png';
        bytes = _processedImage!;
      } else if (format == 'icns') {
        // ICNSはPNGのメタデータを追加（簡易版）
        filename = 'edited_icon.icns';
        bytes = _processedImage!;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('注意: 完全なICNS形式ではありません。Mac用アイコン作成ツールでの変換を推奨します。'),
              duration: Duration(seconds: 5),
            ),
          );
        }
      } else {
        // ICOはPNGのメタデータを追加（簡易版）
        filename = 'edited_icon.ico';
        bytes = _processedImage!;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('注意: 完全なICO形式ではありません。Windows用アイコン作成ツールでの変換を推奨します。'),
              duration: Duration(seconds: 5),
            ),
          );
        }
      }

      final blob = html.Blob([bytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute('download', filename)
        ..click();
      html.Url.revokeObjectUrl(url);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$filename をダウンロードしました')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ダウンロードに失敗しました: $e')),
        );
      }
    }
  }

  void _showColorPicker(bool isBorder) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isBorder ? '枠線色選択' : 'カラーティント選択'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: isBorder ? _borderColor : _tintColor,
            onColorChanged: (color) {
              setState(() {
                if (isBorder) {
                  _borderColor = color;
                } else {
                  _tintColor = color;
                }
              });
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _applyEffects();
            },
            child: const Text('適用'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 800;

    return Scaffold(
      appBar: AppBar(
        title: const Text('アイコンメーカー'),
        actions: [
          if (_processedImage != null)
            IconButton(
              icon: const Icon(Icons.download),
              onPressed: _downloadImage,
              tooltip: 'ダウンロード',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isDesktop ? 1200 : 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Image preview
                Container(
                  height: 400,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Stack(
                    children: [
                      if (_processedImage != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.memory(
                            _processedImage!,
                            fit: BoxFit.contain,
                            width: double.infinity,
                            height: double.infinity,
                          ),
                        )
                      else
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.image_outlined,
                                  size: 64, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              Text(
                                '画像をアップロードしてください',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (_isProcessing)
                        Container(
                          color: Colors.black.withValues(alpha: 0.5),
                          child: const Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Upload button
                if (_originalImage == null)
                  ElevatedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.upload),
                    label: const Text('画像をアップロード（最大1024x1024に自動調整）'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(20),
                      textStyle: const TextStyle(fontSize: 18),
                    ),
                  ),

                // Controls
                if (_originalImage != null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'エフェクト',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 24),

                          // Filter selection
                          const Text('フィルター', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          DropdownButton<String>(
                            value: _selectedFilter,
                            isExpanded: true,
                            items: _filters.map((filter) {
                              return DropdownMenuItem(
                                value: filter,
                                child: Text(filter),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedFilter = value);
                                _applyEffects();
                              }
                            },
                          ),
                          const SizedBox(height: 24),

                          // Corner Radius
                          _buildSlider(
                            '角丸',
                            _cornerRadius,
                            0,
                            50,
                            (value) {
                              setState(() => _cornerRadius = value);
                              _applyEffects();
                            },
                            suffix: '%',
                          ),

                          // Border Width
                          _buildSlider(
                            '枠線の太さ',
                            _borderWidth,
                            0,
                            10,
                            (value) {
                              setState(() => _borderWidth = value);
                              _applyEffects();
                            },
                          ),

                          // Border Color
                          if (_borderWidth > 0)
                            ListTile(
                              title: const Text('枠線の色'),
                              trailing: Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: _borderColor,
                                  border: Border.all(color: Colors.grey),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onTap: () => _showColorPicker(true),
                            ),

                          const SizedBox(height: 16),

                          // Brightness
                          _buildSlider(
                            '明るさ',
                            _brightness,
                            0.5,
                            1.5,
                            (value) {
                              setState(() => _brightness = value);
                              _applyEffects();
                            },
                          ),

                          // Saturation
                          _buildSlider(
                            '彩度',
                            _saturation,
                            0,
                            2,
                            (value) {
                              setState(() => _saturation = value);
                              _applyEffects();
                            },
                          ),

                          // Contrast
                          _buildSlider(
                            'コントラスト',
                            _contrast,
                            0.5,
                            1.5,
                            (value) {
                              setState(() => _contrast = value);
                              _applyEffects();
                            },
                          ),

                          // Blur
                          _buildSlider(
                            'ぼかし',
                            _blur,
                            0,
                            10,
                            (value) {
                              setState(() => _blur = value);
                              _applyEffects();
                            },
                          ),

                          // Color Tint
                          ListTile(
                            title: const Text('カラーティント'),
                            trailing: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: _tintColor,
                                border: Border.all(color: Colors.grey),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onTap: () => _showColorPicker(false),
                          ),

                          const SizedBox(height: 24),

                          // Reset button
                          OutlinedButton.icon(
                            onPressed: () {
                              setState(() {
                                _cornerRadius = 0;
                                _brightness = 1.0;
                                _saturation = 1.0;
                                _contrast = 1.0;
                                _blur = 0;
                                _shadowIntensity = 0;
                                _borderWidth = 0;
                                _tintColor = Colors.transparent;
                                _borderColor = Colors.black;
                                _selectedFilter = 'なし';
                                _processedImage = _originalImage;
                              });
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('リセット'),
                          ),

                          const SizedBox(height: 8),

                          // Change image button
                          OutlinedButton.icon(
                            onPressed: _pickImage,
                            icon: const Icon(Icons.swap_horiz),
                            label: const Text('別の画像を選択'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged, {
    String suffix = '',
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 16)),
            Text(
              '${value.toStringAsFixed(2)}$suffix',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          onChanged: onChanged,
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
