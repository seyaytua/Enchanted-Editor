import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'dart:html' as html;
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';

class BannerMakerScreen extends StatefulWidget {
  const BannerMakerScreen({super.key});

  @override
  State<BannerMakerScreen> createState() => _BannerMakerScreenState();
}

class _BannerMakerScreenState extends State<BannerMakerScreen> {
  Uint8List? _backgroundImage;
  String _topText = '';
  String _middleText = '';
  String _bottomText = '';
  double _topFontSize = 24;
  double _middleFontSize = 32;
  double _bottomFontSize = 20;
  Color _topBgColor = Colors.black.withValues(alpha: 0.5);
  Color _middleBgColor = Colors.black.withValues(alpha: 0.5);
  Color _bottomBgColor = Colors.black.withValues(alpha: 0.5);
  Color _topTextColor = Colors.white;
  Color _middleTextColor = Colors.white;
  Color _bottomTextColor = Colors.white;
  String _selectedSize = '1200x628';
  final GlobalKey _bannerKey = GlobalKey();

  final Map<String, Size> _bannerSizes = {
    '1200x628': const Size(1200, 628), // Facebook/Twitter
    '1920x1080': const Size(1920, 1080), // Full HD
    '728x90': const Size(728, 90), // Leaderboard
    '300x250': const Size(300, 250), // Medium Rectangle
    '1024x512': const Size(1024, 512), // YouTube
    '1080x1080': const Size(1080, 1080), // Instagram Square
  };

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);

      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() => _backgroundImage = bytes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('画像の読み込みに失敗しました: $e')),
        );
      }
    }
  }

  void _showColorPicker(
    String position,
    Color currentColor,
    bool isBackground,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$positionの${isBackground ? '背景色' : 'テキスト色'}選択'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: currentColor,
            onColorChanged: (color) {
              setState(() {
                if (position == '上部') {
                  if (isBackground) {
                    _topBgColor = color;
                  } else {
                    _topTextColor = color;
                  }
                } else if (position == '中央') {
                  if (isBackground) {
                    _middleBgColor = color;
                  } else {
                    _middleTextColor = color;
                  }
                } else {
                  if (isBackground) {
                    _bottomBgColor = color;
                  } else {
                    _bottomTextColor = color;
                  }
                }
              });
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadBanner() async {
    try {
      final boundary =
          _bannerKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();

      final blob = html.Blob([bytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute('download', 'banner_$_selectedSize.png')
        ..click();
      html.Url.revokeObjectUrl(url);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('バナーをダウンロードしました')),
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

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 800;
    final selectedSize = _bannerSizes[_selectedSize]!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('バナーメーカー'),
        actions: [
          if (_backgroundImage != null)
            IconButton(
              icon: const Icon(Icons.download),
              onPressed: _downloadBanner,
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
                // Size selector
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'バナーサイズ',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButton<String>(
                          value: _selectedSize,
                          isExpanded: true,
                          items: _bannerSizes.keys.map((size) {
                            return DropdownMenuItem(
                              value: size,
                              child: Text(size),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedSize = value);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Banner preview - 編集しやすいサイズに制限
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: isDesktop ? 500 : 300, // プレビュー高さを制限
                    ),
                    child: AspectRatio(
                      aspectRatio: selectedSize.width / selectedSize.height,
                      child: RepaintBoundary(
                        key: _bannerKey,
                        child: _buildBannerPreview(selectedSize),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '※ 実際のダウンロードサイズ: $_selectedSize',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                // Upload button
                if (_backgroundImage == null)
                  ElevatedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.upload),
                    label: const Text('背景画像をアップロード'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(20),
                      textStyle: const TextStyle(fontSize: 18),
                    ),
                  ),

                // Text controls
                if (_backgroundImage != null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'テキスト設定',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 24),

                          // Top text
                          _buildTextControl(
                            '上部テキスト',
                            _topText,
                            _topFontSize,
                            _topBgColor,
                            _topTextColor,
                            (value) => setState(() => _topText = value),
                            (value) => setState(() => _topFontSize = value),
                            '上部',
                          ),
                          const Divider(height: 32),

                          // Middle text
                          _buildTextControl(
                            '中央テキスト',
                            _middleText,
                            _middleFontSize,
                            _middleBgColor,
                            _middleTextColor,
                            (value) => setState(() => _middleText = value),
                            (value) => setState(() => _middleFontSize = value),
                            '中央',
                          ),
                          const Divider(height: 32),

                          // Bottom text
                          _buildTextControl(
                            '下部テキスト',
                            _bottomText,
                            _bottomFontSize,
                            _bottomBgColor,
                            _bottomTextColor,
                            (value) => setState(() => _bottomText = value),
                            (value) => setState(() => _bottomFontSize = value),
                            '下部',
                          ),

                          const SizedBox(height: 24),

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

  Widget _buildBannerPreview(Size size) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background
          if (_backgroundImage != null)
            Image.memory(
              _backgroundImage!,
              fit: BoxFit.cover,
            )
          else
            Container(
              color: Colors.grey[300],
              child: const Center(
                child: Icon(Icons.image, size: 64, color: Colors.grey),
              ),
            ),

          // Text overlays
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Top text
              if (_topText.isNotEmpty)
                Container(
                  width: double.infinity,
                  color: _topBgColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Text(
                    _topText,
                    style: TextStyle(
                      color: _topTextColor,
                      fontSize: _topFontSize,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

              // Middle text
              if (_middleText.isNotEmpty)
                Container(
                  width: double.infinity,
                  color: _middleBgColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Text(
                    _middleText,
                    style: TextStyle(
                      color: _middleTextColor,
                      fontSize: _middleFontSize,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

              // Bottom text
              if (_bottomText.isNotEmpty)
                Container(
                  width: double.infinity,
                  color: _bottomBgColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Text(
                    _bottomText,
                    style: TextStyle(
                      color: _bottomTextColor,
                      fontSize: _bottomFontSize,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTextControl(
    String label,
    String value,
    double fontSize,
    Color bgColor,
    Color textColor,
    ValueChanged<String> onChanged,
    ValueChanged<double> onFontSizeChanged,
    String position,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: InputDecoration(
            hintText: 'テキストを入力',
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.grey[100],
          ),
          onChanged: onChanged,
        ),
        const SizedBox(height: 12),
        
        // Font size slider
        Row(
          children: [
            const Text('フォントサイズ: ', style: TextStyle(fontSize: 14)),
            Text(
              fontSize.toInt().toString(),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        Slider(
          value: fontSize,
          min: 12,
          max: 72,
          divisions: 60,
          onChanged: onFontSizeChanged,
        ),
        const SizedBox(height: 12),
        
        Row(
          children: [
            Expanded(
              child: ListTile(
                title: const Text('背景色'),
                trailing: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: bgColor,
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onTap: () => _showColorPicker(position, bgColor, true),
              ),
            ),
            Expanded(
              child: ListTile(
                title: const Text('文字色'),
                trailing: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: textColor,
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onTap: () => _showColorPicker(position, textColor, false),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
