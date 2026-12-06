import 'package:flutter/material.dart';
import 'loading_indicator.dart';

/// Blocks user interaction and shows a centered progress indicator.
class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({super.key, required this.isLoading, required this.child});

  final bool isLoading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          const ColoredBox(
            color: Colors.black26,
            child: AppLoadingIndicator(size: 80),
          ),
      ],
    );
  }
}
