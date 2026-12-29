import 'package:flutter/material.dart';

import 'carousel_dots.dart';

class InvestmentsCarousel extends StatefulWidget {
  const InvestmentsCarousel({required this.pages, super.key});

  final List<(String, Widget)> pages;

  @override
  State<InvestmentsCarousel> createState() => _InvestmentsCarouselState();
}

class _InvestmentsCarouselState extends State<InvestmentsCarousel> {
  static const _duration = Duration(milliseconds: 300);

  final _controller = PageController();
  int _current = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _show(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(page);
      return;
    }
    _controller.animateToPage(
      page,
      duration: _duration,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: PageView(
          controller: _controller,
          onPageChanged: (page) => setState(() => _current = page),
          children: [
            for (final (_, page) in widget.pages) _KeptPage(child: page),
          ],
        ),
      ),
      SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: CarouselDots(
          names: [for (final (name, _) in widget.pages) name],
          current: _current,
          onSelected: _show,
        ),
      ),
    ],
  );
}

class _KeptPage extends StatefulWidget {
  const _KeptPage({required this.child});

  final Widget child;

  @override
  State<_KeptPage> createState() => _KeptPageState();
}

class _KeptPageState extends State<_KeptPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: widget.child,
    );
  }
}
