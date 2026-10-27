import 'package:flutter/material.dart';

import '../models/reader_models.dart';
import '../reader_config.dart';
import 'page_text.dart';

/// One page: the text, with the footer strip underneath.
class ReaderPageContent extends StatelessWidget {
  final ReaderPage page;
  final Widget footer;

  const ReaderPageContent({
    super.key,
    required this.page,
    required this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ReaderConfig.hPad,
        ReaderConfig.topPad,
        ReaderConfig.hPad,
        0,
      ),
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                return ClipRect(
                  // if a page is ever too tall, shrink it a little
                  // instead of cutting text off
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: box.maxWidth,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (int i = 0; i < page.items.length; i++)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: i == page.items.length - 1
                                    ? 0
                                    : (page.items[i].heading
                                        ? ReaderConfig.headingGap
                                        : ReaderConfig.paraGap),
                              ),
                              child: PageText(
                                text: page.items[i].text,
                                style: page.items[i].heading
                                    ? ReaderConfig.headingStyle
                                    : ReaderConfig.bodyStyle,
                                align: (page.items[i].heading ||
                                        page.items[i].center)
                                    ? TextAlign.center
                                    : TextAlign.justify,
                                justifyAllLines: page.items[i].continues,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          footer,
        ],
      ),
    );
  }
}