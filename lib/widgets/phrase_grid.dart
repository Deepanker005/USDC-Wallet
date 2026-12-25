import 'package:flutter/material.dart';

class PhraseGrid extends StatelessWidget {
  const PhraseGrid({super.key, required this.words});

  final List<String> words;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      childAspectRatio: 2.6,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: [
        for (var i = 0; i < words.length; i++)
          Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('${i + 1}. ${words[i]}',
                key: Key('word$i'), style: theme.textTheme.titleSmall),
          ),
      ],
    );
  }
}
