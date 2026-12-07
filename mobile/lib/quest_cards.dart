import 'package:flutter/material.dart';

/// Live quest and achievement row; values and actions are supplied by the game.
class QuestCard extends StatelessWidget {
  const QuestCard({super.key, required this.icon, required this.title, required this.detail,
    required this.progress, required this.progressLabel, required this.status, this.onClaim, this.claimable = false});
  final IconData icon;
  final String title, detail, progressLabel, status;
  final double progress;
  final bool claimable;
  final VoidCallback? onClaim;

  @override Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Container(
      constraints: const BoxConstraints(minHeight: 78),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xff4f3280), Color(0xff27194e)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xff9b76d8)),
        boxShadow: const [BoxShadow(color: Color(0x990a061f), blurRadius: 6, offset: Offset(0, 3))],
      ),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), child: Row(children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle,
          gradient: const RadialGradient(colors: [Color(0xff9e73dc), Color(0xff4a2878)]),
          border: Border.all(color: const Color(0xfff2c879), width: 2),
          boxShadow: const [BoxShadow(color: Color(0x77bc83ff), blurRadius: 8)]),
          child: Icon(icon, color: const Color(0xffffdf99), size: 27)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white)),
          const SizedBox(height: 2),
          Text(detail, style: const TextStyle(fontSize: 11, color: Color(0xffdecdf5))),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0).toDouble(), minHeight: 5,
              backgroundColor: const Color(0xff21153b),
              valueColor: AlwaysStoppedAnimation<Color>(claimable ? const Color(0xffffcd78) : const Color(0xffbc91ff))))),
            const SizedBox(width: 7), Text(progressLabel, style: const TextStyle(fontSize: 10, color: Color(0xffe9d9ff))),
          ]),
        ])),
        const SizedBox(width: 9),
        ConstrainedBox(constraints: const BoxConstraints(maxWidth: 112), child: onClaim != null
          ? FilledButton(onPressed: claimable ? onClaim : null,
              style: FilledButton.styleFrom(backgroundColor: const Color(0xffffc472), foregroundColor: const Color(0xff4a2555),
                disabledBackgroundColor: const Color(0xff5c4584), disabledForegroundColor: const Color(0xffdfd0f0),
                padding: const EdgeInsets.symmetric(horizontal: 10), minimumSize: const Size(76, 38),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),side: const BorderSide(color: Color(0xffe8c49c)))),
              child: const FittedBox(fit: BoxFit.scaleDown, child: Text('Забрать')))
          : Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
              decoration: BoxDecoration(color: const Color(0x88562e71),borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xffb49ac7))),
              child: Text(status, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: Color(0xffefd9ae), fontWeight: FontWeight.bold))),
        ),
      ])),
    ),
  );
}
