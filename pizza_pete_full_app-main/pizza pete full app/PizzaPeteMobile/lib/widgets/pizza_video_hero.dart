import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../pizza_pete_theme.dart';
import '../utils/app_locale.dart';

class PizzaVideoHero extends StatefulWidget {
  const PizzaVideoHero({
    super.key,
    this.onMenu,
    this.onCreate,
    this.fullBleed = false,
  });
  final VoidCallback? onMenu;
  final VoidCallback? onCreate;
  final bool fullBleed;
  @override
  State<PizzaVideoHero> createState() => _PizzaVideoHeroState();
}

class _PizzaVideoHeroState extends State<PizzaVideoHero> {
  late final VideoPlayerController _controller;
  bool _ready = false;
  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset('assets/videos/hero-pizza.mp4');
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();
      await _controller.setLooping(true);
      await _controller.setVolume(0);
      await _controller.play();
      if (mounted) setState(() => _ready = true);
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final height = widget.fullBleed
          ? (width < 700
                ? (MediaQuery.sizeOf(context).height * .78)
                      .clamp(440.0, 620.0)
                      .toDouble()
                : 760.0)
          : width < 420
          ? 250.0
          : width < 760
          ? 300.0
          : 380.0;
      return SizedBox(
        height: height,
        width: double.infinity,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.fullBleed ? 0 : 24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_ready)
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _controller.value.size.width,
                    height: _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                )
              else
                Image.asset(
                  'assets/images/pizza_hero_poster.png',
                  fit: BoxFit.cover,
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color(0xE617110E),
                      Color(0xAA17110E),
                      Color(0x3317110E),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  widget.fullBleed
                      ? (width < 700 ? 26 : width * .08)
                      : (width < 420 ? 16 : 20),
                  widget.fullBleed
                      ? (width < 700 ? 32 : 110)
                      : (width < 420 ? 16 : 20),
                  widget.fullBleed ? 26 : (width < 420 ? 16 : 20),
                  widget.fullBleed
                      ? (width < 700 ? 32 : 58)
                      : (width < 420 ? 16 : 20),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            PizzaPeteLocale.text('—  THE ART OF REAL PIZZA'),
                            style: TextStyle(
                              color: PizzaPeteTheme.basil,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            PizzaPeteLocale.text('NOT JUST\nPIZZA.\nPASSION.'),
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontSize: widget.fullBleed
                                      ? (width < 700
                                            ? (width * .15)
                                                  .clamp(42.0, 62.0)
                                                  .toDouble()
                                            : 104)
                                      : (width < 420 ? 27 : 34),
                                  fontWeight: FontWeight.w800,
                                  height: 1.0,
                                  fontFamily: 'Georgia',
                                ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            PizzaPeteLocale.text('Des ingrédients frais. Une pâte artisanale.\nUne expérience qui se déguste avec les yeux.'),
                            style: TextStyle(
                              color: Color(0xFFEADCCD),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Wrap(
                            spacing: 12,
                            runSpacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              FilledButton(
                                onPressed: widget.onMenu,
                                child: Text(PizzaPeteLocale.text(width < 420 ? 'DÉCOUVRIR  ↗' : 'DÉCOUVRIR LE MENU  ↗')),
                              ),
                              if (widget.fullBleed)
                                OutlinedButton(
                                  onPressed: widget.onCreate,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: const BorderSide(
                                      color: Color(0x88FFFFFF),
                                    ),
                                  ),
                                  child: Text(PizzaPeteLocale.text('CRÉER MA PIZZA  ✦')),
                                ),
                              if (widget.fullBleed && width > 700)
                                Text(
                                  PizzaPeteLocale.text('FRESHLY MADE · EVERY DAY'),
                                  style: TextStyle(
                                    color: Color(0xFFD0C8C0),
                                    fontSize: 10,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (width >= 420 && !widget.fullBleed)
                      Icon(
                        Icons.local_pizza,
                        size: 56,
                        color: PizzaPeteTheme.basil,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
