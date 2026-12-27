import 'package:flutter/material.dart';

/// Bottom sheet riutilizzabile per mostrare statistiche, grafici e informazioni.
/// Completamente integrato con il tema FitAllIn.
void showStatsBottomSheet({
  required BuildContext context,
  required String title,
  required Widget child,
  List<Widget>? info,
  List<Widget>? legend,
  List<Widget>? actions,
}) {
  final theme = Theme.of(context);

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withOpacity(0.6),
    builder: (context) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        snap: true, // 🪄 scorrimento "a scatti" naturale
        builder: (context, scrollController) {
          return AnimatedPadding(
            duration: const Duration(milliseconds: 250),
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: _FitAllInBottomSheetContent(
              scrollController: scrollController,
              title: title,
              child: child,
              info: info,
              legend: legend,
              actions: actions,
              theme: theme,
            ),
          );
        },
      );
    },
  );
}

class _FitAllInBottomSheetContent extends StatefulWidget {
  final ScrollController scrollController;
  final String title;
  final Widget child;
  final List<Widget>? info;
  final List<Widget>? legend;
  final List<Widget>? actions;
  final ThemeData theme;

  const _FitAllInBottomSheetContent({
    required this.scrollController,
    required this.title,
    required this.child,
    required this.theme,
    this.info,
    this.legend,
    this.actions,
  });

  @override
  State<_FitAllInBottomSheetContent> createState() =>
      _FitAllInBottomSheetContentState();
}

class _FitAllInBottomSheetContentState
    extends State<_FitAllInBottomSheetContent>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color get surfaceColor =>
      widget.theme.cardTheme.color ?? Colors.grey.shade900;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;

    // 🔹 Definisco le azioni da mostrare (default "Chiudi" se non ci sono altre actions)
    final actionsToShow = (widget.actions != null && widget.actions!.isNotEmpty)
        ? widget.actions!
        : [
      ElevatedButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Chiudi'),
      ),
    ];

    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 15,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            child: NotificationListener<OverscrollIndicatorNotification>(
              onNotification: (overScroll) {
                // ❗️Disabilita glow blu Android e usa effetto "bounce"
                overScroll.disallowIndicator();
                return true;
              },
              child: ScrollConfiguration(
                behavior: const _ElasticScrollBehavior(),
                child: SingleChildScrollView(
                  controller: widget.scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 🔸 Maniglia
                      Center(
                        child: Container(
                          height: 5,
                          width: 50,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade700,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      // 🔸 Titolo
                      Text(
                        widget.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 18),

                      // 🔸 Info (opzionali)
                      if (widget.info != null && widget.info!.isNotEmpty) ...[
                        ...widget.info!,
                        const SizedBox(height: 18),
                      ],

                      // 🔸 Contenuto principale
                      widget.child,
                      const SizedBox(height: 18),

                      // 🔸 Legenda / note (opzionali)
                      if (widget.legend != null && widget.legend!.isNotEmpty) ...[
                        ...widget.legend!,
                        const SizedBox(height: 18),
                      ],

                      // 🔸 Azioni (default "Chiudi" se nessuna action passata)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: actionsToShow,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Comportamento scroll elastico
class _ElasticScrollBehavior extends ScrollBehavior {
  const _ElasticScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
      BuildContext context, Widget child, ScrollableDetails details) =>
      child; // niente glow blu
}
