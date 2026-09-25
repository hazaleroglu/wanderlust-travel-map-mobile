import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wanderlust_mobile/app/theme/app_theme.dart';
import 'package:wanderlust_mobile/app/widgets/app_widgets.dart';
import 'package:wanderlust_mobile/features/content/domain/app_content.dart';
import 'package:wanderlust_mobile/features/content/presentation/content_controller.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({
    required this.onCreateAccount,
    required this.onLogin,
    super.key,
  });

  final VoidCallback onCreateAccount;
  final VoidCallback onLogin;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  var _page = 0;

  static const _images = [
    'assets/onboarding/onboarding-coast-v1.jpg',
    'assets/onboarding/auth-ephesus-v1.jpg',
    'assets/onboarding/auth-cappadocia-v1.jpg',
  ];

  List<_OnboardingPageData> _pages(AppContent content) => [
        _OnboardingPageData(
          image: 'assets/onboarding/onboarding-coast-v1.jpg',
          title: content.text('onboarding.page1.title'),
          subtitle: content.text('onboarding.page1.subtitle'),
          alignment: Alignment.center,
        ),
        _OnboardingPageData(
          image: 'assets/onboarding/auth-ephesus-v1.jpg',
          title: content.text('onboarding.page2.title'),
          subtitle: content.text('onboarding.page2.subtitle'),
          alignment: Alignment.topCenter,
        ),
        _OnboardingPageData(
          image: 'assets/onboarding/auth-cappadocia-v1.jpg',
          title: content.text('onboarding.page3.title'),
          subtitle: content.text('onboarding.page3.subtitle'),
          alignment: Alignment.topCenter,
        ),
      ];

  var _imagesPrepared = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_imagesPrepared) return;
    _imagesPrepared = true;
    for (final image in _images) {
      precacheImage(AssetImage(image), context);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(appContentProvider).valueOrFallback;
    final pages = _pages(content);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: pages.length,
            onPageChanged: (value) => setState(() => _page = value),
            itemBuilder: (context, index) => _OnboardingPage(
              data: pages[index],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
              child: Column(
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      WanderlustMark(size: 68),
                      SizedBox(width: 12),
                      WanderlustWordmark(height: 50),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    pages[_page].title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 31,
                      height: 1.08,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.7,
                      shadows: [
                        Shadow(color: Colors.black54, blurRadius: 12),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    pages[_page].subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFE2E8F0),
                      fontSize: 15,
                      height: 1.35,
                      shadows: [Shadow(color: Colors.black87, blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      pages.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: index == _page ? 24 : 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color:
                              index == _page ? AppColors.cyan : Colors.white38,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _next,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                      shape: const StadiumBorder(),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _page == pages.length - 1
                              ? content.text('onboarding.start')
                              : content.text('onboarding.continue'),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: widget.onLogin,
                    child: Text(
                      content.text('onboarding.login'),
                      style: const TextStyle(color: AppColors.secondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _next() {
    if (_page == _images.length - 1) {
      widget.onCreateAccount();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(data.image, fit: BoxFit.cover, alignment: data.alignment),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66061525),
                  Colors.transparent,
                  Color(0x22061525),
                  Color(0xF2061525),
                ],
                stops: [0, .32, .55, 1],
              ),
            ),
          ),
        ],
      );
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.image,
    required this.title,
    required this.subtitle,
    required this.alignment,
  });

  final String image;
  final String title;
  final String subtitle;
  final Alignment alignment;
}
