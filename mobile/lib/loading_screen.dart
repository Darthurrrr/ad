import 'dart:async';
import 'package:flutter/material.dart';
import 'parallax_background.dart';
import 'effects.dart';

/// A short startup scene that also waits for the home artwork to be decoded.
/// The indicator is deliberately indeterminate, not a fabricated percentage.
class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key, required this.onReady, required this.particles, this.backgroundMotion=true, this.minimumDuration=const Duration(seconds:4), this.prepareAssets});
  final VoidCallback onReady;
  final bool particles, backgroundMotion;
  final Duration minimumDuration;
  final Future<void> Function(BuildContext)? prepareAssets;
  @override State<LoadingScreen> createState()=>_LoadingScreenState();
}
class _LoadingScreenState extends State<LoadingScreen> {
  Timer? _minimumTimer;
  Completer<void>? _minimumComplete;
  @override void dispose() {
    _minimumTimer?.cancel();
    if (_minimumComplete case final pending? when !pending.isCompleted) pending.complete();
    super.dispose();
  }
  @override void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) { if(mounted) _prepare(); });
  }
  Future<void> _prepare() async {
    final minimum = Completer<void>();
    _minimumComplete = minimum;
    if (widget.minimumDuration <= Duration.zero) {
      minimum.complete();
    } else {
      _minimumTimer = Timer(widget.minimumDuration, () { if (!minimum.isCompleted) minimum.complete(); });
    }
    try {
      await Future.wait<void>([
        minimum.future,
        widget.prepareAssets?.call(context) ?? Future.wait<void>([
          precacheImage(const AssetImage('assets/backgrounds/sakura_valley.jpg'), context),
          precacheImage(const AssetImage('assets/backgrounds/sunlit_valley.png'), context),
        ]).then((_) {}),
      ]);
    } catch (_) {
      // Failed preloading must not trap the user on the startup screen.
      await minimum.future;
    }
    if(mounted) widget.onReady();
  }
  @override Widget build(BuildContext context)=>Scaffold(body:Stack(fit:StackFit.expand,children:[
    ParallaxBackground(asset:'assets/backgrounds/sakura_valley.jpg',enabled:widget.backgroundMotion),
    const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0x55170b2c),Colors.transparent,Color(0xbb160c2a)]))),
    if(widget.particles) ...[const SparkleField(count:11),const SparkleField(count:10,night:true)],
    SafeArea(child:Center(child:SingleChildScrollView(child:Padding(padding:const EdgeInsets.symmetric(horizontal:24,vertical:12),child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Text('Детектор внимания',textAlign:TextAlign.center,style:TextStyle(fontSize:34,fontWeight:FontWeight.w800,color:Color(0xfffff1d1),shadows:[Shadow(color:Color(0xff29143f),blurRadius:12,offset:Offset(0,3))])),
      const SizedBox(height:10),const Text('Пробуждаем волшебный мир...',textAlign:TextAlign.center,style:TextStyle(color:Colors.white,shadows:[Shadow(color:Colors.black,blurRadius:8)])),
      const SizedBox(height:14),SizedBox(width:180,child:ClipRRect(borderRadius:BorderRadius.circular(8),child:const LinearProgressIndicator(minHeight:5,color:Color(0xffffda8c),backgroundColor:Color(0x99331b4d)))),
    ]))))),
  ]));
}
