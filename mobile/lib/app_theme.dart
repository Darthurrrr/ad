import 'package:flutter/material.dart';
import 'background_motion_scope.dart';
import 'parallax_background.dart';

abstract final class ValleyColors {
  static const panel = Color(0xff241a3e);
  static const panelTop = Color(0xff382753);
  static const border = Color(0xffa68acf);
  static const gold = Color(0xffe8c76b);
  static const text = Color(0xfff2eaf8);
  static const muted = Color(0xffd2c5e0);
}

ThemeData valleyTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  return base.copyWith(
    scaffoldBackgroundColor: const Color(0xff160e2c),
    colorScheme: const ColorScheme.dark(primary: ValleyColors.gold, secondary: Color(0xffb5e7de), surface: ValleyColors.panel),
    textTheme: base.textTheme.apply(bodyColor: ValleyColors.text, displayColor: ValleyColors.text),
    // Shared surfaces and controls give the different sections one visual
    // language without changing their layout, artwork or interaction rules.
    cardTheme: CardThemeData(color: const Color(0xff382752), elevation:0,
      shape: RoundedRectangleBorder(borderRadius:BorderRadius.circular(14),
        side:const BorderSide(color:Color(0x99b59aca)))),
    chipTheme: ChipThemeData(
      backgroundColor:const Color(0xff342348), selectedColor:const Color(0xff6d527f),
      disabledColor:const Color(0xff393044),
      labelStyle:const TextStyle(color:ValleyColors.text,fontWeight:FontWeight.w600),
      secondaryLabelStyle:const TextStyle(color:ValleyColors.text),
      side:const BorderSide(color:Color(0xffa68acf)),
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),
    outlinedButtonTheme:OutlinedButtonThemeData(style:OutlinedButton.styleFrom(
      foregroundColor:ValleyColors.text,backgroundColor:const Color(0xff382752),
      side:const BorderSide(color:ValleyColors.border),minimumSize:const Size(48,44),
      shape:rounded,textStyle:const TextStyle(fontWeight:FontWeight.w700))),
    dividerTheme:const DividerThemeData(color:Color(0x779f83c1),thickness:1),
    progressIndicatorTheme:const ProgressIndicatorThemeData(
      color:ValleyColors.gold,linearTrackColor:Color(0xff4c3b62),
      circularTrackColor:Color(0xff4c3b62)),
    switchTheme:SwitchThemeData(
      thumbColor:WidgetStateProperty.resolveWith((states)=>states.contains(WidgetState.disabled)
        ? const Color(0xffa79aad) : states.contains(WidgetState.selected) ? ValleyColors.gold : const Color(0xffd2c5e0)),
      trackColor:WidgetStateProperty.resolveWith((states)=>states.contains(WidgetState.selected)
        ? const Color(0xff715382) : const Color(0xff3c2b50)),
      trackOutlineColor:WidgetStateProperty.all(const Color(0xffa68acf))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      foregroundColor: const Color(0xff2e1b4a), backgroundColor: ValleyColors.gold,
      disabledBackgroundColor: const Color(0xff625472), disabledForegroundColor: const Color(0xffd0c6d6),
      minimumSize: const Size(48, 44), shape: rounded, textStyle: const TextStyle(fontWeight: FontWeight.w700),
    )),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: ValleyColors.gold, minimumSize: const Size(44,44))),
    inputDecorationTheme: InputDecorationTheme(
      filled:true, fillColor:const Color(0xff1c1532), labelStyle:const TextStyle(color:ValleyColors.muted),
      border:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:const BorderSide(color:ValleyColors.border)),
      focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:const BorderSide(color:ValleyColors.gold,width:2)),
    ),
  );
}

/// Clip only the content; paint the complete rounded outline on top.
class RoundedGameFrame extends StatelessWidget {
  const RoundedGameFrame({super.key,required this.child,this.radius=16,this.color=ValleyColors.border,this.borderWidth=2,this.borderKey,this.shadows=const []});
  final Widget child;final double radius,borderWidth;final Color color;final Key? borderKey;final List<BoxShadow> shadows;
  @override Widget build(BuildContext context){
    final corners=BorderRadius.circular(radius);
    return DecoratedBox(decoration:BoxDecoration(borderRadius:corners,boxShadow:shadows),child:Stack(children:[
      ClipRRect(borderRadius:corners,child:child),
      Positioned.fill(child:IgnorePointer(child:DecoratedBox(key:borderKey,decoration:BoxDecoration(borderRadius:corners,border:Border.all(color:color,width:borderWidth))))),
    ]));
  }
}

class ValleyPanel extends StatelessWidget {
  const ValleyPanel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.art, this.backgroundMotion});
  final Widget child;
  final EdgeInsets padding;
  final String? art;
  /// Explicit state for screens that are also embedded outside ValleyApp.
  final bool? backgroundMotion;
  @override Widget build(BuildContext context) {
    final border=Border.all(color:ValleyColors.border.withValues(alpha:.7));
    final corners=BorderRadius.circular(20);
    const gradient=LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[ValleyColors.panelTop,ValleyColors.panel]);
    const shadows=[BoxShadow(color:Color(0x990b0618),blurRadius:24,offset:Offset(0,8))];
    if(art==null) return Container(padding:padding,decoration:BoxDecoration(
      gradient:gradient,borderRadius:corners,border:border,boxShadow:shadows),child:child);
    final enabled=backgroundMotion ?? BackgroundMotionScope.enabledOf(context);
    // The background alone is clipped. The complete rounded border is painted
    // above it, while controls retain the same constraints and hit testing.
    return DecoratedBox(decoration:BoxDecoration(gradient:gradient,borderRadius:corners,boxShadow:shadows),child:Stack(children:[
      Positioned.fill(child:ClipRRect(borderRadius:corners,child:IgnorePointer(child:ColorFiltered(
        colorFilter:const ColorFilter.mode(Color(0xbb160c2b),BlendMode.darken),
        child:ParallaxBackground(key:const ValueKey('panel-background-art'),asset:art!,enabled:enabled),
      )))),
      Container(key:const ValueKey('panel-art-border'),padding:padding,decoration:BoxDecoration(borderRadius:corners,border:border),child:child),
    ]));
  }
}

class ValleyDialog extends StatelessWidget {
  const ValleyDialog({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override Widget build(BuildContext context) => Dialog(
    backgroundColor:Colors.transparent, elevation:0,
    insetPadding:const EdgeInsets.symmetric(horizontal:24,vertical:12),
    child:LayoutBuilder(builder:(context, constraints) => ConstrainedBox(
      constraints:BoxConstraints(maxWidth:850,maxHeight:constraints.maxHeight),
      child:ValleyPanel(art:_artForDialog(title),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[Expanded(child:Text(title,style:const TextStyle(fontSize:22,fontWeight:FontWeight.w800,color:ValleyColors.gold))),IconButton(tooltip:'Закрыть',onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close))]),
        Container(height:1,color:ValleyColors.border.withValues(alpha:.45)),
        const SizedBox(height:10),
        Flexible(child:SingleChildScrollView(child:child)),
      ])),
    )),
  );
}

String? _artForDialog(String title) {
  if({'Магазин','Донат','Админ'}.contains(title)) return 'assets/backgrounds/shop_art.jpg';
  if({'Коллекция','Эволюция','Профиль','Достижения'}.contains(title)) return 'assets/backgrounds/collection_art.jpg';
  if({'Игры','Задания','Аналитика'}.contains(title)) return 'assets/backgrounds/training_art.jpg';
  if({'Инвентарь','Почта','Календарь','Настройки','Удалить прогресс?','Как пробудить яйцо','Сундук путешественника'}.contains(title)) return 'assets/backgrounds/inventory_art.jpg';
  return null;
}

class ResourceCapsule extends StatelessWidget {
  const ResourceCapsule({super.key,required this.icon,required this.value,required this.onTap});
  final String icon; final int value; final VoidCallback onTap;
  @override Widget build(BuildContext context)=>Semantics(button:true,label:'$value',child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(20),child:Container(
    padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),
    decoration:BoxDecoration(color:const Color(0xdd322048),borderRadius:BorderRadius.circular(20),border:Border.all(color:ValleyColors.border)),
    child:Row(mainAxisSize:MainAxisSize.min,children:[Image.asset('assets/ui/$icon',width:23,height:23,fit:BoxFit.contain),const SizedBox(width:4),Text('$value',style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(width:4),const Text('+',style:TextStyle(color:ValleyColors.gold))]),
  )));
}

/// Consistent, short transition for in-game pages, keeping route observers.
class ValleyPageRoute<T> extends MaterialPageRoute<T> {
  ValleyPageRoute({required super.builder,super.settings});
  @override Duration get transitionDuration=>const Duration(milliseconds:200);
  @override Duration get reverseTransitionDuration=>const Duration(milliseconds:200);
  @override Widget buildTransitions(BuildContext context,Animation<double> animation,Animation<double> secondaryAnimation,Widget child) {
    final curved=CurvedAnimation(parent:animation,curve:Curves.easeOutCubic,reverseCurve:Curves.easeInCubic);
    return FadeTransition(opacity:curved,child:SlideTransition(position:Tween<Offset>(begin:const Offset(.025,0),end:Offset.zero).animate(curved),child:child));
  }
}
