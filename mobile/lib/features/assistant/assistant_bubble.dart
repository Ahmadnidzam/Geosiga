import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/device_session.dart';
import '../../core/geosiga_api.dart';
import 'assistant_page.dart';

/// Round assistant button over the main tabs (UI-04). Tapping grows it into
/// a chat panel that covers part of the screen; the chat is kept until the
/// app closes.
class AssistantBubble extends StatefulWidget {
  const AssistantBubble({
    super.key,
    required this.api,
    required this.session,
    this.lift = 0,
  });

  final GeosigaApi api;
  final DeviceSession session;

  /// Extra distance from the bottom, to clear a tab's own bottom controls.
  final double lift;

  @override
  State<AssistantBubble> createState() => _AssistantBubbleState();
}

class _AssistantBubbleState extends State<AssistantBubble> {
  bool _open = false;

  /// The panel (speech, TTS, data load) is built on first open, then kept.
  bool _built = false;

  void _set(bool open) => setState(() {
    _open = open;
    _built |= open;
  });

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return PopScope(
      // Back closes the panel before it leaves the app.
      canPop: !_open,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _set(false);
      },
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            if (_built)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                height: math.min(
                  box.maxHeight - 24,
                  math.max(360, box.maxHeight * 0.75),
                ),
                child: IgnorePointer(
                  ignoring: !_open,
                  child: ExcludeSemantics(
                    excluding: !_open,
                    child: AnimatedScale(
                      scale: _open ? 1 : 0,
                      alignment: Alignment.bottomRight,
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      child: AssistantPanel(
                        api: widget.api,
                        session: widget.session,
                        onClose: () => _set(false),
                      ),
                    ),
                  ),
                ),
              ),
            if (!_open)
              Positioned(
                right: 16,
                bottom: 16 + widget.lift,
                child: FloatingActionButton(
                  heroTag: 'assistant',
                  tooltip: 'Asisten AI',
                  shape: const CircleBorder(),
                  onPressed: () => _set(true),
                  child: const Icon(Icons.smart_toy_outlined, size: 30),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
