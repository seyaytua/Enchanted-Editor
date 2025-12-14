import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:html' as html;
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';

class QRGeneratorScreen extends StatefulWidget {
  const QRGeneratorScreen({super.key});

  @override
  State<QRGeneratorScreen> createState() => _QRGeneratorScreenState();
}

class _QRGeneratorScreenState extends State<QRGeneratorScreen> {
  String _qrData = '';
  Uint8List? _logoImage;
  String _overlayText = '';
  Color _qrColor = Colors.black;
  Color _backgroundColor = Colors.white;
  int _errorCorrectionLevel = 3; // 0=Low, 1=Medium, 2=Quartile, 3=High
  String _dotStyle = 'square';
  String _eyeStyle = 'square';
  final GlobalKey _qrKey = GlobalKey();
  final TextEditingController _dataController = TextEditingController();
  final TextEditingController _textController = TextEditingController();

  final Map<String, String> _dotStyles = {
    'square': '四角',
    'circle': '円形',
  };

  final Map<String, String> _eyeStyles = {
    'square': '四角',
    'circle': '円形',
  };

  final Map<int, String> _errorLevels = {
    0: '低 (7%)',
    1: '中 (15%)',
    2: '高 (25%)',
    3: '最高 (30%) - 推奨',
  };

  Future<void> _pickLogo() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);

      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() => _logoImage = bytes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('画像の読み込みに失敗しました: $e')),
        );
      }
    }
  }

  Future<void> _downloadQRCode() async {
    if (_qrData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('QRコードのデータを入力してください')),
      );
      return;
    }

    try {
      // QRコード部分のみをキャプチャ（余白なし、背景透明）
      final boundary =
          _qrKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 4.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();

      final blob = html.Blob([bytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute('download', 'qrcode_transparent.png')
        ..click();
      html.Url.revokeObjectUrl(url);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('QRコードをダウンロードしました（透明背景）')),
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

  void _showColorPicker(bool isQRColor) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isQRColor ? 'QRコードの色' : '背景色'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildColorOption('黒', Colors.black, isQRColor),
              _buildColorOption('白', Colors.white, isQRColor),
              _buildColorOption('赤', Colors.red, isQRColor),
              _buildColorOption('青', Colors.blue, isQRColor),
              _buildColorOption('緑', Colors.green, isQRColor),
              _buildColorOption('紫', Colors.purple, isQRColor),
              _buildColorOption('オレンジ', Colors.orange, isQRColor),
              _buildColorOption('ピンク', Colors.pink, isQRColor),
              _buildColorOption('シアン', Colors.cyan, isQRColor),
            ],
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

  Widget _buildColorOption(String name, Color color, bool isQRColor) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      title: Text(name),
      onTap: () {
        setState(() {
          if (isQRColor) {
            _qrColor = color;
          } else {
            _backgroundColor = color;
          }
        });
        Navigator.of(context).pop();
      },
    );
  }

  QrEyeShape _getEyeShape(String style) {
    return style == 'circle' ? QrEyeShape.circle : QrEyeShape.square;
  }

  QrDataModuleShape _getDataModuleShape(String style) {
    return style == 'circle' ? QrDataModuleShape.circle : QrDataModuleShape.square;
  }

  int _getErrorCorrectionLevel(int level) {
    switch (level) {
      case 0:
        return QrErrorCorrectLevel.L;
      case 1:
        return QrErrorCorrectLevel.M;
      case 2:
        return QrErrorCorrectLevel.Q;
      case 3:
        return QrErrorCorrectLevel.H;
      default:
        return QrErrorCorrectLevel.H;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 800;

    return Scaffold(
      appBar: AppBar(
        title: const Text('QRコード生成'),
        actions: [
          if (_qrData.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.download),
              onPressed: _downloadQRCode,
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
                // QR Code preview
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Container(
                      color: Colors.grey[100],
                      padding: const EdgeInsets.all(16),
                      child: Center(
                        child: _qrData.isNotEmpty
                            ? RepaintBoundary(
                                key: _qrKey,
                                child: Container(
                                  color: Colors.transparent,
                                  child: QrImageView(
                                    data: _qrData,
                                    version: QrVersions.auto,
                                    size: 300,
                                    backgroundColor: Colors.transparent,
                                    errorCorrectionLevel: _getErrorCorrectionLevel(_errorCorrectionLevel),
                                    padding: const EdgeInsets.all(10),
                                      eyeStyle: QrEyeStyle(
                                        eyeShape: _getEyeShape(_eyeStyle),
                                        color: _qrColor,
                                      ),
                                      dataModuleStyle: QrDataModuleStyle(
                                        dataModuleShape: _getDataModuleShape(_dotStyle),
                                        color: _qrColor,
                                      ),
                                    embeddedImage: _logoImage != null
                                        ? MemoryImage(_logoImage!)
                                        : null,
                                    embeddedImageStyle: _logoImage != null
                                        ? const QrEmbeddedImageStyle(
                                            size: Size(50, 50),
                                          )
                                        : null,
                                  ),
                                ),
                              )
                            : Container(
                                width: 300,
                                height: 300,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.grey[300]!,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.qr_code_2_outlined,
                                      size: 64,
                                      color: Colors.grey[400],
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'データを入力してください',
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Controls
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'QRコード設定',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 24),

                        // QR Data input
                        TextField(
                          controller: _dataController,
                          decoration: const InputDecoration(
                            labelText: 'QRコードデータ',
                            hintText: 'URL、テキストなどを入力',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.link),
                          ),
                          onChanged: (value) {
                            setState(() => _qrData = value);
                          },
                        ),
                        const SizedBox(height: 24),

                        // Error Correction Level
                        const Text(
                          'エラー訂正レベル',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '※ 画像やテキストを埋め込む場合は「最高」を推奨',
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                        const SizedBox(height: 8),
                        DropdownButton<int>(
                          value: _errorCorrectionLevel,
                          isExpanded: true,
                          items: _errorLevels.entries.map((entry) {
                            return DropdownMenuItem(
                              value: entry.key,
                              child: Text(entry.value),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _errorCorrectionLevel = value);
                            }
                          },
                        ),
                        const SizedBox(height: 24),

                        // Style customization
                        const Text(
                          'スタイルカスタマイズ',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),

                        // Dot style
                        Row(
                          children: [
                            const Expanded(child: Text('ドット形状:')),
                            Expanded(
                              flex: 2,
                              child: DropdownButton<String>(
                                value: _dotStyle,
                                isExpanded: true,
                                items: _dotStyles.entries.map((entry) {
                                  return DropdownMenuItem(
                                    value: entry.key,
                                    child: Text(entry.value),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _dotStyle = value);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Eye style
                        Row(
                          children: [
                            const Expanded(child: Text('コーナー形状:')),
                            Expanded(
                              flex: 2,
                              child: DropdownButton<String>(
                                value: _eyeStyle,
                                isExpanded: true,
                                items: _eyeStyles.entries.map((entry) {
                                  return DropdownMenuItem(
                                    value: entry.key,
                                    child: Text(entry.value),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _eyeStyle = value);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Logo upload
                        ListTile(
                          leading: const Icon(Icons.image),
                          title: const Text('ロゴ画像（任意）'),
                          subtitle: _logoImage != null
                              ? const Text('画像がアップロード済み ※ エラー訂正レベルを「最高」に設定してください')
                              : const Text('QRコード中央に配置'),
                          trailing: _logoImage != null
                              ? IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    setState(() => _logoImage = null);
                                  },
                                )
                              : null,
                          onTap: _pickLogo,
                        ),
                        const Divider(),

                        // Color options
                        ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _qrColor,
                              border: Border.all(color: Colors.grey),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          title: const Text('QRコードの色'),
                          onTap: () => _showColorPicker(true),
                        ),
                        ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _backgroundColor,
                              border: Border.all(color: Colors.grey),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          title: const Text('背景色'),
                          onTap: () => _showColorPicker(false),
                        ),

                        const SizedBox(height: 24),

                        // Quick data buttons
                        const Text(
                          'クイック入力',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () {
                                _dataController.text =
                                    'https://www.example.com';
                                setState(() => _qrData = _dataController.text);
                              },
                              icon: const Icon(Icons.language, size: 18),
                              label: const Text('サンプルURL'),
                            ),
                            ElevatedButton.icon(
                              onPressed: () {
                                _dataController.text =
                                    'mailto:info@example.com';
                                setState(() => _qrData = _dataController.text);
                              },
                              icon: const Icon(Icons.email, size: 18),
                              label: const Text('メール'),
                            ),
                            ElevatedButton.icon(
                              onPressed: () {
                                _dataController.text = 'tel:+81-90-1234-5678';
                                setState(() => _qrData = _dataController.text);
                              },
                              icon: const Icon(Icons.phone, size: 18),
                              label: const Text('電話'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _dataController.dispose();
    _textController.dispose();
    super.dispose();
  }
}
