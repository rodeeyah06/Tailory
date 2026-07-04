import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;

  final List<WelcomeSlide> _slides = [
    WelcomeSlide(
      imagePath: 'assets/images/Slide1.jpg',
      eyebrow: 'Client Measurements',
      titleStart: 'Never lose a ',
      titleAccent: 'measurement',
      titleEnd: ' again',
      subtitle:
      'Store every client\'s details in one place. Male, female, children — all organised.',
      accentColor: const Color(0xFFD4537E),
      bgColor: const Color(0xFFFBEAF0),
    ),
    WelcomeSlide(
      imagePath: 'assets/images/Slide2.jpg',
      eyebrow: 'AI Pricing Engine',
      titleStart: '',
      titleAccent: 'AI',
      titleEnd: ' cost breakdown in Naira',
      subtitle:
      'Upload a dress photo. Get exact fabric costs, staff costs and a suggested selling price.',
      accentColor: const Color(0xFFD4537E),
      bgColor: const Color(0xFFFDF0F5),
    ),
    WelcomeSlide(
      imagePath: 'assets/images/Slide3.png',
      eyebrow: 'Order Management',
      titleStart: 'Track your ',
      titleAccent: 'orders',
      titleEnd: ' effortlessly',
      subtitle:
      'See every order at a glance. Know what\'s due, what\'s done, and what needs attention.',
      accentColor: const Color(0xFFD4537E),
      bgColor: const Color(0xFFFFF0F3),
    ),
    WelcomeSlide(
      imagePath: 'assets/images/Slide4.png',
      eyebrow: 'Professional Receipts',
      titleStart: 'Auto-generate ',
      titleAccent: 'professional',
      titleEnd: ' receipts',
      subtitle:
      'Branded PDF receipts with your logo. Share directly to WhatsApp in one tap.',
      accentColor: const Color(0xFFD4537E),
      bgColor: const Color(0xFFFBEAF0),
    ),
  ];

  @override
  void initState() {
    super.initState();

    // Precache all slide images
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final slide in _slides) {
        precacheImage(AssetImage(slide.imagePath), context);
      }
    });

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOut,
    ));

    _fadeController.forward();
    _slideController.forward();

    // Auto advance every 4 seconds
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 4));
      if (!mounted) return false;
      _nextSlide();
      return true;
    });
  }

  void _nextSlide() {
    if (!mounted) return;
    final next = (_currentIndex + 1) % _slides.length;
    _pageController.animateToPage(
      next,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  void _onPageChanged(int index) {
    setState(() => _currentIndex = index);
    _fadeController.reset();
    _slideController.reset();
    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_currentIndex];
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: slide.bgColor,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        color: slide.bgColor,
        child: SafeArea(
          child: Column(
            children: [
              // Skip button
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12, right: 20),
                  child: GestureDetector(
                    onTap: () => context.go('/signup'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Skip',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Image carousel
              Expanded(
                flex: 5,
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: _onPageChanged,
                  itemCount: _slides.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                      child: Image.asset(
                        _slides[index].imagePath,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          // Placeholder while images aren't added yet
                          return Container(
                            decoration: BoxDecoration(
                              color: AppColors.pinkBlush,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.image_outlined,
                                    size: 48,
                                    color: AppColors.pink.withOpacity(0.4),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Slide ${index + 1}',
                                    style: AppTextStyles.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),

              // Bottom content card
              Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFFDF8F2),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(28, 28, 28, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Eyebrow
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: Text(
                        slide.eyebrow.toUpperCase(),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.pink,
                          letterSpacing: 2.5,
                          fontSize: 11,
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Title with italic accent
                    SlideTransition(
                      position: _slideAnimation,
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1015),
                              height: 1.25,
                            ),
                            children: [
                              TextSpan(text: slide.titleStart),
                              TextSpan(
                                text: slide.titleAccent,
                                style: const TextStyle(
                                  fontFamily: 'PlayfairDisplay',
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                  fontStyle: FontStyle.italic,
                                  color: Color(0xFFD4537E),
                                  height: 1.25,
                                ),
                              ),
                              TextSpan(text: slide.titleEnd),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Subtitle
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: Text(
                        slide.subtitle,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.grey,
                          fontSize: 13,
                          height: 1.6,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Pill dots
                    Row(
                      children: List.generate(
                        _slides.length,
                            (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.only(right: 6),
                          width: i == _currentIndex ? 24 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: i == _currentIndex
                                ? AppColors.pink
                                : AppColors.pinkSoft,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Create Account button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () => context.go('/signup'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.pink,
                          foregroundColor: AppColors.cream,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(100),
                          ),
                        ),
                        child: Text(
                          'Create Account',
                          style: AppTextStyles.buttonText,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Log In button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed: () => context.go('/login'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.pink,
                          side: const BorderSide(
                            color: Color(0xFFD4537E),
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(100),
                          ),
                        ),
                        child: Text(
                          'Log In',
                          style: AppTextStyles.buttonText.copyWith(
                            color: AppColors.pink,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Terms
                    Center(
                      child: Text.rich(
                        TextSpan(
                          style: AppTextStyles.caption.copyWith(fontSize: 11),
                          children: [
                            const TextSpan(text: 'By continuing you agree to our '),
                            TextSpan(
                              text: 'Terms',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.pink,
                                fontSize: 11,
                              ),
                            ),
                            const TextSpan(text: ' & '),
                            TextSpan(
                              text: 'Privacy Policy',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.pink,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Data model for each slide
class WelcomeSlide {
  final String imagePath;
  final String eyebrow;
  final String titleStart;
  final String titleAccent;
  final String titleEnd;
  final String subtitle;
  final Color accentColor;
  final Color bgColor;

  const WelcomeSlide({
    required this.imagePath,
    required this.eyebrow,
    required this.titleStart,
    required this.titleAccent,
    required this.titleEnd,
    required this.subtitle,
    required this.accentColor,
    required this.bgColor,
  });
}