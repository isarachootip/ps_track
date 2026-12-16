import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/domain/logic/link_parser.dart';
import 'package:url_launcher/url_launcher.dart';

typedef LinkLaunchHandler = Future<void> Function(Uri uri);

Future<void> _defaultLaunchWebLink(Uri uri) async {
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

class LinkifiedText extends StatefulWidget {
  const LinkifiedText({
    super.key,
    required this.text,
    this.style,
    this.maxLines,
    this.overflow,
    this.onOpenLink,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final LinkLaunchHandler? onOpenLink;

  @override
  State<LinkifiedText> createState() => _LinkifiedTextState();
}

class _LinkifiedTextState extends State<LinkifiedText> {
  final List<TapGestureRecognizer> _recognizers = [];
  late List<TextLinkSegment> _segments;

  @override
  void initState() {
    super.initState();
    _rebuildSegments();
  }

  @override
  void didUpdateWidget(covariant LinkifiedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.onOpenLink != widget.onOpenLink) {
      _rebuildSegments();
    }
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  void _rebuildSegments() {
    _disposeRecognizers();
    _segments = LinkParser.parse(widget.text);
    final launcher = widget.onOpenLink ?? _defaultLaunchWebLink;
    for (final segment in _segments) {
      final uri = segment.uri;
      if (uri != null) {
        final recognizer = TapGestureRecognizer()
          ..onTap = () {
            launcher(uri);
          };
        _recognizers.add(recognizer);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseStyle = widget.style ?? theme.textTheme.bodyMedium;
    final linkStyle = (baseStyle ?? const TextStyle()).copyWith(
      color: theme.colorScheme.primary,
      decoration: TextDecoration.underline,
      decorationColor: theme.colorScheme.primary,
      fontWeight: FontWeight.w500,
    );

    var recognizerIndex = 0;
    final spans = <InlineSpan>[
      for (final segment in _segments)
        if (segment.isLink)
          TextSpan(
            text: segment.text,
            style: linkStyle,
            recognizer: _recognizers[recognizerIndex++],
          )
        else
          TextSpan(text: segment.text),
    ];

    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
      maxLines: widget.maxLines,
      overflow: widget.overflow ?? TextOverflow.clip,
    );
  }
}

class DetectedLinksWrap extends StatelessWidget {
  const DetectedLinksWrap({
    super.key,
    required this.controller,
    this.onOpenLink,
  });

  final TextEditingController controller;
  final LinkLaunchHandler? onOpenLink;

  @override
  Widget build(BuildContext context) {
    final launcher = onOpenLink ?? _defaultLaunchWebLink;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final links = LinkParser.extractUniqueLinks(value.text);
        if (links.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final link in links)
                ActionChip(
                  avatar: const Icon(Icons.open_in_new, size: 16),
                  label: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: Text(
                      link.text,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                  onPressed: () => launcher(link.uri),
                ),
            ],
          ),
        );
      },
    );
  }
}
