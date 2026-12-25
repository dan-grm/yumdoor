import 'dart:async';

import 'package:flutter/material.dart';

/// How long loading takes before it shows.
const loadingIndicatorDelay = Duration(milliseconds: 300);

/// A spinner in the middle of what is loading. It only shows if that takes
/// longer than [loadingIndicatorDelay], so short waits don't flicker; its
/// place is kept from the start.
class LoadingIndicator extends StatefulWidget {
  const LoadingIndicator({super.key});

  @override
  State<LoadingIndicator> createState() => _LoadingIndicatorState();
}

class _LoadingIndicatorState extends State<LoadingIndicator> {
  late final Timer _delay;
  var _shown = false;

  @override
  void initState() {
    super.initState();
    _delay = Timer(loadingIndicatorDelay, () => setState(() => _shown = true));
  }

  @override
  void dispose() {
    _delay.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: Visibility(
      visible: _shown,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: CircularProgressIndicator(value: _shown ? null : 0),
    ),
  );
}
