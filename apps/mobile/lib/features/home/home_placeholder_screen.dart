import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets/brand.dart';

/// Stand-in for sign-in and the Lists tab until they're built.
class HomePlaceholderScreen extends StatelessWidget {
  const HomePlaceholderScreen({super.key, required this.onShowIntroAgain});

  final VoidCallback onShowIntroAgain;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: PaperBackground()),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // The photo has its own beige backdrop, so fade its
                    // edges into the paper.
                    ExcludeSemantics(
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (rect) => const RadialGradient(
                          radius: 0.6,
                          colors: [
                            Colors.white,
                            Colors.white,
                            Color(0x00FFFFFF),
                          ],
                          stops: [0, 0.55, 1],
                        ).createShader(rect),
                        child: Image.asset(
                          AppImages.giftsStack,
                          width: 240,
                          height: 240,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sign in and Home come next',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: onShowIntroAgain,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.ribbon,
                      ),
                      child: const Text('Show intro again'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
