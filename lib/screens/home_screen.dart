import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../widgets/feature_card.dart';
import 'icon_maker_screen.dart';
import 'banner_maker_screen.dart';
import 'qr_generator_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 800;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Enchanted Editor',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isDesktop ? 1200 : 600,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '画像編集ツール',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF4A5568),
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'プロフェッショナルな画像編集を、簡単に',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: const Color(0xFF718096),
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),
                  isDesktop
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: FeatureCard(
                                title: 'アイコンメーカー',
                                description: '画像にエフェクトを適用',
                                icon: Icons.image_outlined,
                                gradientColors: const [
                                  Color(0xFF8B9EFF),
                                  Color(0xFFB4C0FF)
                                ],
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const IconMakerScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              child: FeatureCard(
                                title: 'バナーメーカー',
                                description: 'テキスト付きバナー作成',
                                icon: Icons.view_headline_outlined,
                                gradientColors: const [
                                  Color(0xFFB8A4FF),
                                  Color(0xFFD4C4FF)
                                ],
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const BannerMakerScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              child: FeatureCard(
                                title: 'QRコード生成',
                                description: 'カスタムQRコード作成',
                                icon: Icons.qr_code_2_outlined,
                                gradientColors: const [
                                  Color(0xFF9EEAFF),
                                  Color(0xFFC4F0FF)
                                ],
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const QRGeneratorScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            FeatureCard(
                              title: 'アイコンメーカー',
                              description: '画像にエフェクトを適用',
                              icon: Icons.image_outlined,
                              gradientColors: const [
                                Color(0xFF8B9EFF),
                                Color(0xFFB4C0FF)
                              ],
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const IconMakerScreen(),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 24),
                            FeatureCard(
                              title: 'バナーメーカー',
                              description: 'テキスト付きバナー作成',
                              icon: Icons.view_headline_outlined,
                              gradientColors: const [
                                Color(0xFFB8A4FF),
                                Color(0xFFD4C4FF)
                              ],
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const BannerMakerScreen(),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 24),
                            FeatureCard(
                              title: 'QRコード生成',
                              description: 'カスタムQRコード作成',
                              icon: Icons.qr_code_2_outlined,
                              gradientColors: const [
                                Color(0xFF9EEAFF),
                                Color(0xFFC4F0FF)
                              ],
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const QRGeneratorScreen(),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
